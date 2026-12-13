#!/usr/bin/env python3
"""
linux_forwarder.py - Agente de encaminhamento de logs para Cliente Linux.
Monitora arquivos em /var/log/cliente01/ (como app.log e auth.log),
formata-os no padrao Syslog (RFC 3164) com hostname 'cliente-linux-01'
e transmite para o Rsyslog Server via TCP (50514) ou UDP (514).
"""

import argparse
import datetime
import os
import socket
import sys
import time


def format_syslog(hostname: str, tag: str, message: str, pri: int = 14) -> str:
    timestamp = datetime.datetime.now().strftime("%b %d %H:%M:%S")
    return f"<{pri}>{timestamp} {hostname} {tag}: {message.strip()}\n"


def send_tcp(host: str, port: int, payload: str):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.settimeout(3.0)
        s.connect((host, port))
        s.sendall(payload.encode("utf-8"))


def send_udp(host: str, port: int, payload: str):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.settimeout(3.0)
        s.sendto(payload.encode("utf-8"), (host, port))


def forward_once(filepath: str, tag: str, host: str, port: int, proto: str, hostname: str):
    if not os.path.exists(filepath):
        return 0
    with open(filepath, "r", encoding="utf-8", errors="replace") as f:
        lines = [l.strip() for l in f if l.strip()]
    count = 0
    for line in lines:
        payload = format_syslog(hostname, tag, line)
        if proto.lower() == "tcp":
            send_tcp(host, port, payload)
        else:
            send_udp(host, port, payload)
        count += 1
    return count


def follow_files(watch_list: list, host: str, port: int, proto: str, hostname: str):
    # watch_list = [(path, tag), ...]
    positions = {}
    for path, _ in watch_list:
        if os.path.exists(path):
            positions[path] = os.path.getsize(path)
        else:
            positions[path] = 0

    print(f"[*] Monitorando {len(watch_list)} arquivos em tempo real para envio...")
    try:
        while True:
            for path, tag in watch_list:
                if not os.path.exists(path):
                    continue
                cur_size = os.path.getsize(path)
                if cur_size > positions[path]:
                    with open(path, "r", encoding="utf-8", errors="replace") as f:
                        f.seek(positions[path])
                        new_data = f.read()
                        positions[path] = f.tell()
                    for line in new_data.splitlines():
                        if line.strip():
                            payload = format_syslog(hostname, tag, line)
                            if proto.lower() == "tcp":
                                send_tcp(host, port, payload)
                            else:
                                send_udp(host, port, payload)
                            print(f"[+] Enviado ({tag}): {line.strip()[:60]}")
            time.sleep(0.5)
    except KeyboardInterrupt:
        print("\n[*] Finalizando monitoramento.")


def main():
    parser = argparse.ArgumentParser(description="Forwarder de logs para maquina Linux.")
    parser.add_argument("--host", default="127.0.0.1", help="Endereco do servidor (padrao: 127.0.0.1)")
    parser.add_argument("--port", type=int, default=50514, help="Porta de envio (padrao: 50514)")
    parser.add_argument("--proto", choices=["tcp", "udp"], default="tcp", help="Protocolo de envio")
    parser.add_argument("--hostname", default="cliente-linux-01", help="Hostname do cliente")
    parser.add_argument("--daemon", action="store_true", help="Executa continuamente monitorando arquivos")
    parser.add_argument("--send-test", action="store_true", help="Gera eventos de teste nos arquivos e transmite")

    args = parser.parse_args()

    app_log = "/var/log/cliente01/app.log"
    auth_log = "/var/log/cliente01/auth.log"
    os.makedirs(os.path.dirname(app_log), exist_ok=True)

    if args.send_test:
        ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        with open(app_log, "a", encoding="utf-8") as f:
            f.write(f"[{ts}] INFO  [WebServer] Transacao financeira aprovada id=78491\n")
            f.write(f"[{ts}] WARN  [Database] Latencia de query acima do esperado (120ms)\n")
        with open(auth_log, "a", encoding="utf-8") as f:
            f.write(f"[{ts}] sshd[2480]: Falha na autenticacao por senha para usuario admin a partir de 192.168.1.100\n")
            f.write(f"[{ts}] sudo: usuario 'operador' executou comando '/bin/systemctl restart nginx'\n")

        c1 = forward_once(app_log, "app-servico", args.host, args.port, args.proto, args.hostname)
        c2 = forward_once(auth_log, "auth-audit", args.host, args.port, args.proto, args.hostname)
        print(f"[+] Enviados {c1} eventos de app.log e {c2} eventos de auth.log para {args.host}:{args.port}/{args.proto.upper()}")
        return

    if args.daemon:
        watch_list = [
            (app_log, "app-servico"),
            (auth_log, "auth-audit"),
        ]
        follow_files(watch_list, args.host, args.port, args.proto, args.hostname)
    else:
        c1 = forward_once(app_log, "app-servico", args.host, args.port, args.proto, args.hostname)
        c2 = forward_once(auth_log, "auth-audit", args.host, args.port, args.proto, args.hostname)
        print(f"[+] Leituras concluidas. Enviados {c1 + c2} registros.")


if __name__ == "__main__":
    main()
