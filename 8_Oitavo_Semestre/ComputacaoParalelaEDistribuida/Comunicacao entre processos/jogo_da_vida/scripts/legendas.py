#!/usr/bin/env python3
"""Desenha as legendas da animação (só biblioteca padrão, fonte bitmap 5x7).

uso: python3 scripts/legendas.py pasta_dos_quadros N NP Z E

Gera, dentro da pasta:
  sobreposicao.png   título dos painéis, "RANK n" em cada faixa, marcação do
                     zoom na grade inteira e linha da fronteira no zoom
  rotulo_XXXXX.png   contador "GERAÇÃO x / total", um por quadro
O layout (largura, altura, posições) é o mesmo usado em animacao.sh.
"""
import struct
import sys
import zlib
from pathlib import Path

PASTA, N, NP, Z, E = Path(sys.argv[1]), *map(int, sys.argv[2:6])

PAINEL, ESP, TOPO, RODAPE = 512, 16, 60, 40
LARG, ALT = 2 * PAINEL + ESP, TOPO + PAINEL + RODAPE
ZX = PAINEL + ESP                  # x do painel de zoom
S = 2                              # escala da fonte
MX = 8                             # margem horizontal dos textos
TEXTO = (232, 235, 242, 255)
APAGADO = (139, 147, 167, 255)
FUNDO_ROTULO = (11, 13, 18, 200)
PAL = [(0x4c, 0xc9, 0xf0), (0xf7, 0x25, 0x85), (0x80, 0xed, 0x99), (0xff, 0xb7, 0x03),
       (0xb5, 0x17, 0x9e), (0x43, 0x61, 0xee), (0xfb, 0x56, 0x07), (0x06, 0xd6, 0xa0)]

# ------------------------------------------------------------------ fonte 5x7
F = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "3": ["#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."],
    "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
    "-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
    "|": ["..#..", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "/": ["....#", "....#", "...#.", "..#..", ".#...", "#....", "#...."],
    ",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
    ":": [".....", "..#..", ".....", ".....", ".....", "..#..", "....."],
    " ": ["....."] * 7,
}
# acentos: 2 linhas acima da letra; cedilha: 2 linhas abaixo
ACIMA = {"Ã": ("A", [".##.#", "#.##."]), "É": ("E", ["...#.", "..#.."]),
         "Õ": ("O", [".##.#", "#.##."])}
ABAIXO = {"Ç": ("C", ["..#..", ".#..."])}
LINHA = 12 * S                     # 3 linhas de acento + 7 do corpo + 2 abaixo


class Imagem:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = bytearray(w * h * 4)

    def ponto(self, x, y, cor):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(y * self.w + x) * 4:(y * self.w + x) * 4 + 4] = bytes(cor)

    def ret(self, x, y, w, h, cor):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.ponto(xx, yy, cor)

    def contorno(self, x, y, w, h, cor, t=2):
        self.ret(x, y, w, t, cor); self.ret(x, y + h - t, w, t, cor)
        self.ret(x, y, t, h, cor); self.ret(x + w - t, y, t, h, cor)

    def texto(self, x, y, txt, cor):
        """y = topo da linha de texto (inclui espaço dos acentos)."""
        for ch in txt.upper():
            linhas = []
            if ch in ACIMA:
                base, ac = ACIMA[ch]
                linhas = [(r - 3, l) for r, l in enumerate(ac)]
                ch = base
            elif ch in ABAIXO:
                base, ab = ABAIXO[ch]
                linhas = [(7 + r, l) for r, l in enumerate(ab)]
                ch = base
            linhas += list(enumerate(F.get(ch, F[" "])))
            for r, l in linhas:
                for c, b in enumerate(l):
                    if b == "#":
                        self.ret(x + c * S, y + (3 + r) * S, S, S, cor)
            x += 6 * S
        return x

    def png(self, caminho):
        raw = b"".join(b"\x00" + bytes(self.px[y * self.w * 4:(y + 1) * self.w * 4]) for y in range(self.h))
        def chunk(tipo, dados):
            return struct.pack(">I", len(dados)) + tipo + dados + struct.pack(">I", zlib.crc32(tipo + dados))
        Path(caminho).write_bytes(b"\x89PNG\r\n\x1a\n" +
                                  chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)) +
                                  chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def largura(txt):
    return len(txt) * 6 * S - S


def start_of(r):
    b, m = N // NP, N % NP
    return r * b + (r if r < m else m)


# ------------------------------------------------------------------ sobreposição fixa
img = Imagem(LARG, ALT)
img.texto(MX, 6, f"GRADE INTEIRA, {NP} PROCESSOS", TEXTO)
img.texto(MX, 6 + LINHA + 2, f"{N} X {N} CÉLULAS", APAGADO)

h = NP // 2
if NP > 1:
    img.texto(ZX + MX, 6, f"ZOOM NA FRONTEIRA RANK {h - 1} | RANK {h}", TEXTO)
    fr = start_of(h)
else:
    img.texto(ZX + MX, 6, "ZOOM NO CENTRO DA GRADE", TEXTO)
    fr = N // 2
img.texto(ZX + MX, 6 + LINHA + 2, f"{Z} X {Z} CÉLULAS EM TAMANHO REAL", APAGADO)

# "RANK n" no começo de cada faixa da grade inteira
for r in range(NP):
    y = TOPO + start_of(r) * PAINEL // N
    rot = f"RANK {r}"
    img.ret(4, y + 4, largura(rot) + 8, 7 * S + 8, FUNDO_ROTULO)
    img.texto(8, y + 8 - 3 * S, rot, PAL[r % 8] + (255,))

# onde fica o zoom na grade inteira (mesma conta de write_frame)
i0 = min(max(fr - Z // 2, 0), N - Z)
j0 = N // 2 - Z // 2
bx, by = j0 * PAINEL // N, TOPO + i0 * PAINEL // N
lado = max(Z * PAINEL // N, 2)
img.contorno(bx - 6, by - 6, lado + 12, lado + 12, (255, 255, 255, 255))

# linha tracejada da fronteira dentro do zoom
if NP > 1:
    yf = TOPO + (fr - i0) * PAINEL // Z
    for x in range(ZX, ZX + PAINEL, 12):
        img.ret(x, yf - 1, 6, 2, (255, 255, 255, 220))
    for lbl, yy, cor in ((f"RANK {h - 1}", yf - 7 * S - 10, PAL[(h - 1) % 8]), (f"RANK {h}", yf + 8, PAL[h % 8])):
        xr = ZX + PAINEL - largura(lbl) - 12
        img.ret(xr - 4, yy - 4, largura(lbl) + 8, 7 * S + 8, FUNDO_ROTULO)
        img.texto(xr, yy - 3 * S, lbl, cor + (255,))

rod = f"1 QUADRO A CADA {E} GERAÇÕES"
img.texto(LARG - largura(rod) - MX, TOPO + PAINEL + 8, rod, APAGADO)

img.png(PASTA / "sobreposicao.png")

# ------------------------------------------------------------------ contador por quadro
gens = sorted(int(p.stem.split("_")[1]) for p in PASTA.glob("frame_*.ppm"))
total = gens[-1]
for g in gens:
    c = Imagem(420, LINHA)
    c.texto(MX, 0, f"GERAÇÃO {g} / {total}", TEXTO)
    c.png(PASTA / f"rotulo_{g:05d}.png")
print(f"legendas: {len(gens)} quadros")
