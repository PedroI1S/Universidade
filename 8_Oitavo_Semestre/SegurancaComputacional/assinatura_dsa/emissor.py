#Pedro Mariano dos Santos, RA:2562790
#
# Lado do EMISSOR: gera o par de chaves DSA, assina uma mensagem/arquivo,
# opcionalmente cifra mensagem + assinatura com AES e envia por email.
#
# Reaproveita AES/cripto_AES.py (atividade anterior) para a cifra, em modo GCM.
# O destinatario usa verificador.py, que nao depende deste arquivo.
#
# Formato do anexo (JSON), sem cifra:
#   {"formato": "dsa-email-v1", "cifrado": false, "algoritmo": ...,
#    "nome_arquivo": ..., "mensagem_b64": ..., "assinatura_b64": ...}
# Com cifra (assina primeiro, depois cifra mensagem + assinatura juntas):
#   {"formato": "dsa-email-v1", "cifrado": true, "cifra": "AES-256-GCM",
#    "dados": criptografar_bytes(<JSON acima sem formato/cifrado>, K, "GCM")}
#
# Uso rapido (sem argumentos abre o menu interativo):
#   python emissor.py gerar-chaves
#   python emissor.py assinar arquivo.pdf --cifrar --para colega@exemplo.com
#   python emissor.py assinar --texto "oi" --para colega@exemplo.com --simular

import argparse
import base64
import getpass
import json
import os
import smtplib
import ssl
import sys
from email.message import EmailMessage
from pathlib import Path

from Crypto.Hash import SHA256
from Crypto.PublicKey import DSA
from Crypto.Signature import DSS

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "AES"))
from cripto_AES import criptografar_bytes, gerar_chave  # noqa: E402

PASTA = Path(__file__).resolve().parent
DIR_CHAVES = PASTA / "chaves"
DIR_SAIDA = PASTA / "saida"
PRIV_PATH = DIR_CHAVES / "dsa_priv.pem"
PUB_PATH = DIR_CHAVES / "dsa_pub.pem"

FORMATO = "dsa-email-v1"
ALGORITMO = "DSA / SHA-256 / DSS FIPS 186-3 (assinatura DER)"
NOME_ANEXO = "mensagem_assinada.json"
NOME_CHAVE_AES = "chave_aes.txt"

SERVIDORES_SMTP = {
    "gmail": ("smtp.gmail.com", 587),
    "icloud": ("smtp.mail.me.com", 587),
}
# dominio do remetente -> servidor, para nao precisar informar --smtp
SMTP_POR_DOMINIO = {
    "gmail.com": "gmail",
    "icloud.com": "icloud", "me.com": "icloud", "mac.com": "icloud",
}


# ------------------------------------------------------------------ chaves

def gerar_chaves(bits: int = 2048, sobrescrever: bool = False) -> None:
    if PRIV_PATH.exists() and not sobrescrever:
        raise FileExistsError(
            f"Ja existe um par em {DIR_CHAVES}. Use --sobrescrever para gerar outro "
            "(o colega vai precisar da nova chave publica)."
        )
    DIR_CHAVES.mkdir(exist_ok=True)
    chave = DSA.generate(bits)
    PRIV_PATH.write_bytes(chave.export_key(format="PEM", pkcs8=True))
    os.chmod(PRIV_PATH, 0o600)  # chave privada so legivel pelo dono
    PUB_PATH.write_bytes(chave.public_key().export_key(format="PEM"))


def carregar_chave_privada() -> DSA.DsaKey:
    if not PRIV_PATH.exists():
        raise FileNotFoundError("Chave privada nao encontrada: rode 'gerar-chaves' primeiro.")
    return DSA.import_key(PRIV_PATH.read_bytes())


def impressao_digital(chave_publica: DSA.DsaKey) -> str:
    """SHA-256 da chave publica (DER), para conferir por telefone/pessoalmente."""
    h = SHA256.new(chave_publica.export_key(format="DER")).hexdigest().upper()
    return ":".join(h[i:i + 4] for i in range(0, len(h), 4))


# --------------------------------------------------------- assinar / cifrar

def assinar(mensagem: bytes, chave_privada: DSA.DsaKey) -> bytes:
    return DSS.new(chave_privada, "fips-186-3", encoding="der").sign(SHA256.new(mensagem))


def montar_pacote(mensagem: bytes, nome_arquivo: str, chave_privada: DSA.DsaKey,
                  chave_aes: str = None) -> bytes:
    """Assina M e devolve o anexo JSON; se chave_aes vier, cifra M + assinatura."""
    conteudo = {
        "algoritmo": ALGORITMO,
        "nome_arquivo": nome_arquivo,
        "mensagem_b64": base64.b64encode(mensagem).decode("ascii"),
        "assinatura_b64": base64.b64encode(assinar(mensagem, chave_privada)).decode("ascii"),
    }
    if chave_aes is None:
        pacote = {"formato": FORMATO, "cifrado": False, **conteudo}
    else:
        interno = json.dumps(conteudo).encode("utf-8")
        pacote = {
            "formato": FORMATO,
            "cifrado": True,
            "cifra": "AES-256-GCM",
            "dados": criptografar_bytes(interno, chave_aes, "GCM").decode("ascii"),
        }
    return json.dumps(pacote, indent=2).encode("utf-8")


# ------------------------------------------------------------------ email

def montar_email(pacote: bytes, remetente: str, destinatario: str, assunto: str,
                 cifrado: bool, digital: str) -> EmailMessage:
    msg = EmailMessage()
    msg["From"] = remetente
    msg["To"] = destinatario
    msg["Subject"] = assunto
    msg.set_content(
        "Ola!\n\n"
        f"Segue em anexo ({NOME_ANEXO}) uma mensagem assinada com DSA.\n"
        f"Mensagem e assinatura {'CIFRADAS com AES-256-GCM' if cifrado else 'em claro (sem cifra)'}.\n\n"
        "Para verificar, use o verificador.py e a minha chave publica, que te\n"
        "mandei por outro canal (nao por este email)"
        + (", junto com a chave AES" if cifrado else "") + ":\n\n"
        f"    python verificador.py {NOME_ANEXO} --chave-publica dsa_pub.pem"
        + (" --chave-aes chave_aes.txt" if cifrado else "") + "\n\n"
        f"Impressao digital da minha chave publica:\n    {digital}\n"
    )
    msg.add_attachment(pacote, maintype="application", subtype="json", filename=NOME_ANEXO)
    return msg


def enviar_email(msg: EmailMessage, servidor: str, porta: int, usuario: str, senha: str) -> None:
    contexto = ssl.create_default_context()
    if porta == 465:
        with smtplib.SMTP_SSL(servidor, porta, context=contexto, timeout=30) as smtp:
            smtp.login(usuario, senha)
            smtp.send_message(msg)
    else:
        with smtplib.SMTP(servidor, porta, timeout=30) as smtp:
            smtp.starttls(context=contexto)
            smtp.login(usuario, senha)
            smtp.send_message(msg)


def _resolver_smtp(nome_ou_host: str, remetente: str, porta: int = None):
    if not nome_ou_host:
        dominio = remetente.rsplit("@", 1)[-1].lower()
        nome_ou_host = SMTP_POR_DOMINIO.get(dominio)
        if not nome_ou_host:
            raise ValueError(f"Nao sei o servidor SMTP de '{dominio}': informe --smtp host.do.servidor")
    if nome_ou_host in SERVIDORES_SMTP:
        host, porta_padrao = SERVIDORES_SMTP[nome_ou_host]
        return host, porta or porta_padrao
    return nome_ou_host, porta or 587


# ------------------------------------------------------------------ fluxo

def assinar_e_enviar(arquivo: str = None, texto: str = None, cifrar: bool = False,
                     chave_aes: str = None, para: str = None, de: str = None,
                     assunto: str = "Mensagem assinada (DSA)", smtp: str = None,
                     porta: int = None, simular: bool = False) -> None:
    if (arquivo is None) == (texto is None):
        raise ValueError("Informe um arquivo OU um texto para assinar.")
    if arquivo is not None:
        mensagem, nome = Path(arquivo).read_bytes(), Path(arquivo).name
    else:
        mensagem, nome = texto.encode("utf-8"), "mensagem.txt"

    chave_privada = carregar_chave_privada()
    digital = impressao_digital(chave_privada.public_key())
    if cifrar and not chave_aes:
        chave_aes = gerar_chave(256)

    pacote = montar_pacote(mensagem, nome, chave_privada, chave_aes if cifrar else None)
    DIR_SAIDA.mkdir(exist_ok=True)
    (DIR_SAIDA / NOME_ANEXO).write_bytes(pacote)

    print(f"\nArquivo assinado     : {nome} ({len(mensagem)} bytes)")
    print(f"Cifrado com AES      : {'sim (AES-256-GCM)' if cifrar else 'nao'}")
    print(f"Anexo gerado         : {DIR_SAIDA / NOME_ANEXO}")
    print(f"Impressao digital PU : {digital}")
    if cifrar:
        (DIR_SAIDA / NOME_CHAVE_AES).write_text(chave_aes + "\n", encoding="ascii")
        print(f"Chave AES            : {chave_aes}")
        print(f"  (tambem salva em saida/{NOME_CHAVE_AES})")
        print("  -> mande essa chave ao colega por OUTRO canal (nao no mesmo email).")

    if not para:
        print("\nSem destinatario (--para): anexo so salvo localmente.")
        return

    remetente = de or input("Seu email (remetente): ").strip()
    msg = montar_email(pacote, remetente, para, assunto, cifrar, digital)

    if simular:
        eml = DIR_SAIDA / "email_simulado.eml"
        eml.write_bytes(bytes(msg))
        print(f"\n--simular: email NAO enviado, salvo em {eml}")
        return

    host, porta = _resolver_smtp(smtp, remetente, porta)
    senha = getpass.getpass(
        f"Senha de app do email ({host}) - nao aparece na tela: "
    )
    enviar_email(msg, host, porta, remetente, senha)
    print(f"\nEmail enviado para {para} via {host}:{porta}.")


# ------------------------------------------------------------------ CLI / menu

def _menu() -> None:
    while True:
        print("\n=== Emissor: assinatura DSA + envio por email ===")
        print("1 - Gerar par de chaves DSA")
        print("2 - Assinar arquivo e enviar")
        print("3 - Assinar texto digitado e enviar")
        print("0 - Sair")
        escolha = input("Escolha uma opcao: ").strip()
        try:
            if escolha == "1":
                bits = int(input("Tamanho da chave (2048/3072) [2048]: ").strip() or "2048")
                sobrescrever = PRIV_PATH.exists() and input(
                    "Ja existe um par. Sobrescrever? (s/N): ").strip().lower() == "s"
                gerar_chaves(bits, sobrescrever)
                print(f"Chaves salvas em {DIR_CHAVES}")
                print(f"Impressao digital PU : {impressao_digital(DSA.import_key(PUB_PATH.read_bytes()))}")
                print(f"Mande {PUB_PATH.name} ao colega por um canal confiavel.")
            elif escolha in ("2", "3"):
                arquivo = input("Arquivo a assinar: ").strip() if escolha == "2" else None
                texto = input("Mensagem: ") if escolha == "3" else None
                cifrar = input("Cifrar mensagem/assinatura com AES? (s/N): ").strip().lower() == "s"
                para = input("Email do destinatario (vazio = so salvar o anexo): ").strip() or None
                kwargs = {}
                if para:
                    kwargs["simular"] = input("Simular (salvar .eml sem enviar)? (s/N): ").strip().lower() == "s"
                assinar_e_enviar(arquivo=arquivo, texto=texto, cifrar=cifrar, para=para, **kwargs)
            elif escolha == "0":
                break
            else:
                print("Opcao invalida.")
        except (OSError, ValueError, smtplib.SMTPException) as erro:
            print(f"Erro: {erro}")


def main() -> None:
    if len(sys.argv) == 1:
        _menu()
        return

    parser = argparse.ArgumentParser(description="Assina com DSA e envia por email.")
    sub = parser.add_subparsers(dest="comando", required=True)

    g = sub.add_parser("gerar-chaves", help="gera o par DSA em chaves/")
    g.add_argument("--bits", type=int, default=2048, choices=(2048, 3072))
    g.add_argument("--sobrescrever", action="store_true")

    a = sub.add_parser("assinar", help="assina, (opcionalmente) cifra e envia")
    a.add_argument("arquivo", nargs="?", help="arquivo a assinar")
    a.add_argument("--texto", help="assina este texto em vez de um arquivo")
    a.add_argument("--cifrar", action="store_true", help="cifra mensagem + assinatura com AES-256-GCM")
    a.add_argument("--chave-aes", help="usa esta chave AES (Base64) em vez de gerar uma nova")
    a.add_argument("--para", help="email do destinatario (sem ele, so salva o anexo)")
    a.add_argument("--de", help="email do remetente (se faltar, e perguntado)")
    a.add_argument("--assunto", default="Mensagem assinada (DSA)")
    a.add_argument("--smtp", help=f"{'/'.join(SERVIDORES_SMTP)} ou host SMTP (padrao: pelo dominio do remetente)")
    a.add_argument("--porta", type=int, help="587 (STARTTLS, padrao) ou 465 (SSL)")
    a.add_argument("--simular", action="store_true", help="salva o email como .eml em vez de enviar")

    args = parser.parse_args()
    try:
        if args.comando == "gerar-chaves":
            gerar_chaves(args.bits, args.sobrescrever)
            print(f"Chaves salvas em {DIR_CHAVES}")
            print(f"Impressao digital PU : {impressao_digital(DSA.import_key(PUB_PATH.read_bytes()))}")
        else:
            assinar_e_enviar(
                arquivo=args.arquivo, texto=args.texto, cifrar=args.cifrar or bool(args.chave_aes),
                chave_aes=args.chave_aes, para=args.para, de=args.de, assunto=args.assunto,
                smtp=args.smtp, porta=args.porta, simular=args.simular,
            )
    except (OSError, ValueError, smtplib.SMTPException) as erro:
        print(f"Erro: {erro}")
        sys.exit(1)


if __name__ == "__main__":
    main()
