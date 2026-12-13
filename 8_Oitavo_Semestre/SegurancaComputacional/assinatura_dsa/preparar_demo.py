#Pedro Mariano dos Santos, RA:2562790
#
# Prepara os arquivos usados na demonstracao em video:
#   - recado.txt                 : mensagem que sera assinada
#   - saida/outra_pessoa_pub.pem : chave publica DSA de "outra pessoa", para
#                                  mostrar uma verificacao falhando
# Nao mexe no seu par de chaves em chaves/.

from pathlib import Path

from Crypto.PublicKey import DSA

PASTA = Path(__file__).resolve().parent

recado = PASTA / "recado.txt"
recado.write_text("Ola! Este recado foi assinado com DSA e cifrado com AES.\n", encoding="utf-8")

(PASTA / "saida").mkdir(exist_ok=True)
outra = PASTA / "saida" / "outra_pessoa_pub.pem"
outra.write_bytes(DSA.generate(2048).public_key().export_key())

print(f"Criado: {recado.name}")
print(f"Criado: saida/{outra.name}")
if not (PASTA / "chaves" / "dsa_pub.pem").exists():
    print("Atencao: voce ainda nao tem par de chaves. Rode: python emissor.py gerar-chaves")
