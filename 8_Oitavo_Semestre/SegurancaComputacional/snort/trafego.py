#!/usr/bin/python3
"""Gera seis casos controlados ou os injeta em uma interface isolada."""
import argparse
from pathlib import Path

from scapy.all import Ether, ICMP, IP, Raw, TCP, UDP, rdpcap, sendp, wrpcap


def gerar(destino):
    ethernet = Ether(src="02:00:00:00:00:30", dst="02:00:00:00:00:10")
    origem = "192.0.2.30"
    casos = [
        ("IP monitorado: alerta 1000001", IP(src=origem, dst="192.0.2.10") / UDP(sport=40000, dport=9999) / Raw(b"teste IP")),
        ("Outro IP: nenhum alerta", IP(src=origem, dst="192.0.2.11") / UDP(sport=40001, dport=9999) / Raw(b"controle IP")),
        ("TCP SYN porta 23: alerta 1000002", IP(src=origem, dst="192.0.2.20") / TCP(sport=40002, dport=23, flags="S", seq=1)),
        ("TCP SYN porta 22: nenhum alerta", IP(src=origem, dst="192.0.2.20") / TCP(sport=40003, dport=22, flags="S", seq=1)),
        ("ICMP tipo 8: alerta 1000003", IP(src=origem, dst="192.0.2.20") / ICMP(type=8, code=0, id=123, seq=1) / Raw(b"ping")),
        ("ICMP tipo 0: nenhum alerta", IP(src="192.0.2.20", dst=origem) / ICMP(type=0, code=0, id=123, seq=1) / Raw(b"ping")),
    ]
    pacotes = []
    for indice, (descricao, pacote) in enumerate(casos, 1):
        frame = ethernet / pacote
        # Horarios fixos deixam o PCAP reproduzivel. Checksums sao calculados pelo Scapy.
        frame.time = 1_700_000_000 + indice
        pacotes.append(frame)
        print(f"{indice}. {descricao}")
    Path(destino).parent.mkdir(parents=True, exist_ok=True)
    wrpcap(destino, pacotes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pcap")
    parser.add_argument("--enviar", metavar="INTERFACE")
    args = parser.parse_args()
    if args.enviar:
        sendp(rdpcap(args.pcap), iface=args.enviar, inter=0.1, verbose=False)
        print(f"Seis frames enviados pela interface isolada {args.enviar}.")
    else:
        gerar(args.pcap)
