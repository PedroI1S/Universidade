#!/usr/bin/env python3
"""
macos_forwarder.py - Encaminhador de logs do macOS para o Log Server Central.
Le arquivos reais em /var/log/ (como /var/log/install.log) e eventos locais,
formatando-os como syslog RFC 3164/5424 e enviando via TCP (50514) ou UDP (5140).
"""

import argparse
import datetime
import os
import socket
import sys
import time

FACILITY_LOCAL0 = 16
SEVERITY_INFO = 6
DEFAULT_PRI = (FACILITY_LOCAL0 * 8) + SEVERITY_INFO


def format_syslog_line(hostname: str, tag: str, message: str, pri: int = DEFAULT_PRI) -> str:
    # Formato RFC 3164: <PRI>Mmm dd hh:mm:ss HOSTNAME TAG: MESSAGE
    agora = datetime.datetime.now()
    timestamp = agora.strftime("%b %d %H:%M:%S")
    return f"<{pri}>{timestamp} {hostname} {tag}: {message.strip()}\n"


def send_tcp(host: str, port: int, payload: str):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.settimeout(5.0)
        s.connect((host, port))
        s.sendall(payload.encode("utf-8"))


def send_udp(host: str, port: int, payload: str):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.settimeout(5.0)
        s.sendto(payload.encode("utf-8"), (host, port))


def forward_log_file(filepath: str, host: str, port: int, proto: str, hostname: str, tag: str, max_lines: int = 15):
    if not os.path.exists(filepath):
        print(f"[!] Arquivo nao encontrado: {filepath}", file=sys.stderr)
        return 0

    print(f"[*] Lendo registros a partir do arquivo macOS: {filepath}")
    lines_to_send = []
    try:
        with open(filepath, "r", encoding="utf-8", errors="replace") as f:
            all_lines = [line.strip() for line in f if line.strip()]
            lines_to_send = all_lines[-max_lines:] if max_lines > 0 else all_lines
    except PermissionError:
        print(f"[!] Permissao negada ao ler {filepath}. Execute com privilegios adequados.", file=sys.stderr)
        return 0

    sent_count = 0
    for line in lines_to_send:
        # Extrai ou limpa a linha e monta o pacote syslog
        msg = format_syslog_line(hostname, tag, line)
        if proto.lower() == "tcp":
            send_tcp(host, port, msg)
        else:
            send_udp(host, port, msg)
        sent_count += 1
        time.sleep(0.01)

    print(f"[+] Enviados {sent_count} registros de '{filepath}' para {host}:{port}/{proto.upper()}")
    return sent_count


def main():
    parser = argparse.ArgumentParser(description="Encaminhador de logs macOS para o Rsyslog Server.")
    parser.add_argument("--host", default="127.0.0.1", help="Endereco do servidor (padrao: 127.0.0.1)")
    parser.add_argument("--port", type=int, default=50514, help="Porta de envio (padrao: 50514 TCP)")
    parser.add_argument("--proto", choices=["tcp", "udp"], default="tcp", help="Protocolo (tcp ou udp)")
    parser.add_argument("--hostname", default=socket.gethostname().split(".")[0], help="Nome da maquina macOS")
    parser.add_argument("--file", default="/var/log/install.log", help="Caminho do arquivo em /var/log/")
    parser.add_argument("--tag", default="macos-install", help="Identificador (tag) da aplicacao")
    parser.add_argument("--lines", type=int, default=10, help="Quantidade de ultimas linhas do arquivo")
    parser.add_argument("--message", default=None, help="Mensagem avulsa de teste para envio")

    args = parser.parse_args()

    print(f"============================================================")
    print(f" MacOS Syslog Forwarder -> Servidor Central ({args.proto.upper()})")
    print(f" Origem: {args.hostname} | Destino: {args.host}:{args.port}")
    print(f"============================================================")

    if args.message:
        msg = format_syslog_line(args.hostname, args.tag, args.message)
        if args.proto.lower() == "tcp":
            send_tcp(args.host, args.port, msg)
        else:
            send_udp(args.host, args.port, msg)
        print(f"[+] Mensagem avulsa transmitida com sucesso via {args.proto.upper()}:")
        print(f"    {args.message}")
    else:
        forward_log_file(args.file, args.host, args.port, args.proto, args.hostname, args.tag, args.lines)


if __name__ == "__main__":
    main()
