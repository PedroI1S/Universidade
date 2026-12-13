/*
 * Etapa 1 — ADC acquisition and PWM generation on the Black Pill
 * (STM32F411CE / STM32F401CC)
 *
 * TIM1 channel 1 drives PA8 with a 20 kHz center-aligned (UPDOWN) PWM,
 * 0–3.3 V. TIM1's internal channel 4, one clock after the valley of every
 * period, starts an ADC1 conversion of PA1; the end-of-conversion interrupt reads the 12-bit
 * result into Vin and writes the next duty cycle (Atividade 2). In the
 * Atividade 3 modes the duty cycle comes from a reference generated here.
 *
 *   PA1   ADC1_IN1   R1/R2 divider tap, 0–2 V (0–3.3 V max)
 *   PA8   TIM1_CH1   PWM output
 *   PB0   debug      high while the interrupt runs (ISR timing on the scope)
 *   PC13  LED        blinks at 1 Hz while the interrupt is running
 *
 * PA0 is not used for the ADC because the board's KEY button is on it.
 *
 * Register-level code with CMSIS headers only, one routine per
 * configuration step.
 */
#include <math.h>
#include <stdint.h>
#include "stm32f4xx.h"

/* ---- Settings ---------------------------------------------------------- */
/* Same numbering as the "modo" input of the MATLAB model */
#define PWM_FIXED      0        /* constant duty cycle, DUTY_FIXED */
#define PWM_ADC        1        /* Atividade 2: duty cycle follows the ADC sample */
#define PWM_SINE       2        /* Atividade 3: sine generated in the MCU */
#define PWM_TRAPEZOID  3        /* Atividade 3: trapezoid generated in the MCU */

#ifndef PWM_MODE
#define PWM_MODE       PWM_ADC
#endif
#define DUTY_FIXED     50u      /* [%] */
#define F_PWM          20000u   /* [Hz] */

/* Atividade 3 reference, same values as the MATLAB model (stm32_adc1_isr.m) */
#define N_REF          400u     /* samples per cycle: 20 kHz / 400 = 50 Hz */
#define VREF_MIN       620u     /* 0.5 V in 12-bit codes */
#define VREF_MAX       3102u    /* 2.5 V in 12-bit codes */

/* ---- Clock tree: 25 MHz crystal -> PLL -> SYSCLK ------------------------ */
#if defined(STM32F411xE)
#define SYSCLK_HZ  100000000u                       /* 25 / 25 * 200 / 2 */
#define PLL_N      200u
#define PLL_P      2u
#define PLL_Q      4u
#define FLASH_WS   FLASH_ACR_LATENCY_3WS
#define PWR_VOS    (PWR_CR_VOS_1 | PWR_CR_VOS_0)    /* scale 1: up to 100 MHz */
#elif defined(STM32F401xC)
#define SYSCLK_HZ  84000000u                        /* 25 / 25 * 336 / 4 */
#define PLL_N      336u
#define PLL_P      4u
#define PLL_Q      7u
#define FLASH_WS   FLASH_ACR_LATENCY_2WS
#define PWR_VOS    PWR_CR_VOS_1                     /* scale 2: up to 84 MHz */
#else
#error "Build for blackpill_f411ce or blackpill_f401cc"
#endif
#define PLL_M      25u

/* Up-down counting: one PWM period = 2 * ARR timer clocks */
#define TIM1_ARR   (SYSCLK_HZ / (2u * F_PWM))       /* 2500 (F411), 2100 (F401) */

volatile uint16_t Vin;                              /* last ADC sample, 12 bits */

/* ---- Clock: HSE + PLL, APB2 (TIM1, ADC1) at SYSCLK ---------------------- */
static void clock_init(void)
{
    RCC->CR |= RCC_CR_HSEON;
    while (!(RCC->CR & RCC_CR_HSERDY)) {}           /* hangs here if the crystal is missing */

    RCC->APB1ENR |= RCC_APB1ENR_PWREN;
    PWR->CR = (PWR->CR & ~PWR_CR_VOS) | PWR_VOS;
    FLASH->ACR = FLASH_ACR_ICEN | FLASH_ACR_DCEN | FLASH_ACR_PRFTEN | FLASH_WS;

    RCC->PLLCFGR = (PLL_M << RCC_PLLCFGR_PLLM_Pos)
                 | (PLL_N << RCC_PLLCFGR_PLLN_Pos)
                 | ((PLL_P / 2u - 1u) << RCC_PLLCFGR_PLLP_Pos)
                 | (PLL_Q << RCC_PLLCFGR_PLLQ_Pos)
                 | RCC_PLLCFGR_PLLSRC_HSE;
    RCC->CR |= RCC_CR_PLLON;
    while (!(RCC->CR & RCC_CR_PLLRDY)) {}

    /* AHB = SYSCLK, APB1 = SYSCLK/2 (its limit is 50/42 MHz), APB2 = SYSCLK */
    RCC->CFGR = RCC_CFGR_HPRE_DIV1 | RCC_CFGR_PPRE1_DIV2 | RCC_CFGR_PPRE2_DIV1 | RCC_CFGR_SW_PLL;
    while ((RCC->CFGR & RCC_CFGR_SWS) != RCC_CFGR_SWS_PLL) {}

    SystemCoreClockUpdate();
}

/* ---- GPIO --------------------------------------------------------------- */
enum { MODE_INPUT, MODE_OUTPUT, MODE_AF, MODE_ANALOG };

static void gpio_mode(GPIO_TypeDef *port, uint32_t pin, uint32_t mode)
{
    port->MODER = (port->MODER & ~(3u << (2u * pin))) | (mode << (2u * pin));
}

static void gpio_af(GPIO_TypeDef *port, uint32_t pin, uint32_t af)
{
    uint32_t shift = 4u * (pin % 8u);
    port->AFR[pin / 8u] = (port->AFR[pin / 8u] & ~(0xFu << shift)) | (af << shift);
    port->OSPEEDR |= 3u << (2u * pin);              /* very high speed: sharp PWM edges */
    gpio_mode(port, pin, MODE_AF);
}

static void gpio_init(void)
{
    RCC->AHB1ENR |= RCC_AHB1ENR_GPIOAEN | RCC_AHB1ENR_GPIOBEN | RCC_AHB1ENR_GPIOCEN;
    (void)RCC->AHB1ENR;                             /* wait for the clocks before touching GPIO */

    gpio_mode(GPIOA, 1u, MODE_ANALOG);              /* PA1 = ADC1_IN1 */
    gpio_af(GPIOA, 8u, 1u);                         /* PA8 = AF1 = TIM1_CH1 */
    gpio_mode(GPIOB, 0u, MODE_OUTPUT);              /* PB0 = ISR timing */
    GPIOC->BSRR = 1u << 13;                         /* LED off (active low) */
    gpio_mode(GPIOC, 13u, MODE_OUTPUT);
}

/* ---- ADC1: one conversion of PA1 per PWM period, started by TIM1 --------- */
/* On the F4, TIM1 TRGO can only trigger the injected group, so the single
 * conversion uses it: with JL = 0 the channel goes in JSQ4 and the result
 * lands in JDR1. */
static void adc1_init(void)
{
    RCC->APB2ENR |= RCC_APB2ENR_ADC1EN;
    (void)RCC->APB2ENR;

    ADC->CCR    = ADC_CCR_ADCPRE_0;                 /* ADC clock = PCLK2/4 = 25 MHz (max 36) */
    ADC1->SMPR2 = 4u << ADC_SMPR2_SMP1_Pos;         /* 84-cycle sampling: 3.4 µs */
    ADC1->JSQR  = 1u << ADC_JSQR_JSQ4_Pos;          /* JL = 0: one conversion, channel 1 */
    ADC1->CR1   = ADC_CR1_JEOCIE;                   /* 12 bits, no scan, interrupt at the end */
    ADC1->CR2   = (1u << ADC_CR2_JEXTEN_Pos)        /* start on the rising edge of ... */
                | (1u << ADC_CR2_JEXTSEL_Pos)       /* ... TIM1 TRGO */
                | ADC_CR2_ADON;

    for (volatile uint32_t i = 0; i < 1000u; i++) {} /* tSTAB: wait >= 3 µs before the first trigger */

    ADC1->SR = 0u;
    NVIC_SetPriority(ADC_IRQn, 0u);
    NVIC_EnableIRQ(ADC_IRQn);
}

/* ---- TIM1: 20 kHz center-aligned PWM, TRGO at the valley ----------------- */
/* TRGO comes from OC4REF instead of the update event: with an odd RCR the
 * update lands on the peak or on the valley depending on when RCR was
 * written, while OC4REF rises at a fixed point of the count. */
static void tim1_pwm_init(void)
{
    RCC->APB2ENR |= RCC_APB2ENR_TIM1EN;
    (void)RCC->APB2ENR;

    TIM1->PSC  = 0u;                                /* counter clock = SYSCLK */
    TIM1->ARR  = TIM1_ARR;                          /* peak of the up-down count */
    TIM1->RCR  = 1u;                                /* one update event per PWM period */
    TIM1->CCR1 = 0u;
    TIM1->CCR4 = 1u;                                /* ADC trigger point */

    /* Channel 1: PWM mode 1 (high while CNT < CCR1), CCR1 preloaded */
    TIM1->CCMR1 = (6u << TIM_CCMR1_OC1M_Pos) | TIM_CCMR1_OC1PE;
    TIM1->CCER  = TIM_CCER_CC1E;
    TIM1->BDTR  = TIM_BDTR_MOE;                     /* advanced timer: main output enable */

    /* Channel 4, internal only (no pin): PWM mode 2, OC4REF low only while
     * CNT < CCR4 = 1, so it rises once per period, one clock after the valley */
    TIM1->CCMR2 = 7u << TIM_CCMR2_OC4M_Pos;
    TIM1->CR2 = 7u << TIM_CR2_MMS_Pos;              /* TRGO = OC4REF -> starts ADC1 */

    /* Center-aligned mode 1 (UPDOWN), ARR preloaded */
    TIM1->CR1 = TIM_CR1_CMS_0 | TIM_CR1_ARPE;

    TIM1->EGR = TIM_EGR_UG;                         /* load ARR, CCR1 and RCR now */
    TIM1->SR  = 0u;
    TIM1->CR1 |= TIM_CR1_CEN;
}

/* ---- Duty cycle source --------------------------------------------------- */
#if PWM_MODE == PWM_SINE
static uint16_t sine_table[N_REF];

static void reference_init(void)
{
    const float mid = (VREF_MIN + VREF_MAX) / 2.0f;
    const float amp = (VREF_MAX - VREF_MIN) / 2.0f;
    for (uint32_t k = 0; k < N_REF; k++) {
        sine_table[k] = (uint16_t)(mid + amp * sinf(2.0f * 3.14159265f * k / N_REF) + 0.5f);
    }
}

static uint32_t reference(uint32_t k)
{
    return sine_table[k];
}
#elif PWM_MODE == PWM_TRAPEZOID
static void reference_init(void) {}

/* Four equal stages: rising ramp, high level, falling ramp, low level */
static uint32_t reference(uint32_t k)
{
    const uint32_t q = N_REF / 4u;
    if (k < q)      return VREF_MIN + (VREF_MAX - VREF_MIN) * k / q;
    if (k < 2u * q) return VREF_MAX;
    if (k < 3u * q) return VREF_MAX - (VREF_MAX - VREF_MIN) * (k - 2u * q) / q;
    return VREF_MIN;
}
#else
static void reference_init(void) {}
#endif

static uint32_t next_duty(uint32_t vin)
{
#if PWM_MODE == PWM_FIXED
    (void)vin;
    return TIM1_ARR * DUTY_FIXED / 100u;
#elif PWM_MODE == PWM_ADC
    return vin * TIM1_ARR / 4095u;                  /* K_PWM = ARR / 4095 */
#else
    (void)vin;
    static uint32_t k;                              /* sample counter, restarts at k == N */
    uint32_t vref = reference(k);
    if (++k == N_REF) {
        k = 0u;
    }
    return vref * TIM1_ARR / 4095u;                 /* K_PWM = ARR / 4095 */
#endif
}

/* ---- Interrupt: ADC1 end of conversion, once per PWM period -------------- */
void ADC_IRQHandler(void)
{
    static uint32_t ticks;

    ADC1->SR = ~ADC_SR_JEOC;                        /* clear the end-of-conversion flag */
    GPIOB->BSRR = 1u << 0;                          /* PB0 high */

    Vin = (uint16_t)ADC1->JDR1;                     /* adcresult -> Vin */
    TIM1->CCR1 = next_duty(Vin);                    /* Vin -> PWMa, applied at the next update event */

    if (++ticks >= F_PWM / 2u) {                    /* toggle the LED every 0.5 s */
        ticks = 0u;
        GPIOC->ODR ^= 1u << 13;
    }

    GPIOB->BSRR = 1u << 16;                         /* PB0 low */
}

int main(void)
{
    clock_init();
    gpio_init();
    reference_init();
    adc1_init();
    tim1_pwm_init();

    do {
    } while (1);
}
