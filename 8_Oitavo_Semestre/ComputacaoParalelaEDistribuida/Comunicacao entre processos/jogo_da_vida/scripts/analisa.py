#!/usr/bin/env python3
"""Lê resultados/bruto.csv e gera a tabela de speedup (CSV) para a planilha.

Só usa a biblioteca padrão do Python.
uso: python3 scripts/analisa.py resultados/bruto.csv resultados
"""
import csv
import statistics
import sys
from collections import defaultdict
from pathlib import Path


def main():
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    rows = list(csv.DictReader(raw.open()))

    serial = [r for r in rows if r["versao"] == "serial"]
    mpi = defaultdict(list)
    for r in rows:
        if r["versao"] == "mpi":
            mpi[int(r["processos"])].append(r)

    hashes = {r["hash"] for r in rows}
    if len(hashes) != 1:
        print(f"ATENÇÃO: hashes diferentes entre execuções: {hashes}")
    else:
        print(f"Todas as {len(rows)} execuções produziram a mesma grade (hash {hashes.pop()}).")

    med = lambda rs, k: statistics.median(float(r[k]) for r in rs)
    t_serial = med(serial, "tempo_total")

    tabela = []
    for p in sorted(mpi):
        t = med(mpi[p], "tempo_total")
        laco = med(mpi[p], "tempo_laco")
        halo = med(mpi[p], "tempo_halo")
        s = t_serial / t
        tabela.append({
            "Núcleos": p,
            "Tempo de Execução (s)": round(t, 4),
            "Speed-Up": round(s, 3),
            "Speed-Up Ideal": p,
            "Eficiência": round(s / p, 3),
            "Tempo do laço (s)": round(laco, 4),
            "Tempo troca de bordas (s)": round(halo, 4),
            "% comunicação": round(100 * halo / laco, 1) if laco else 0,
        })

    csv_path = out / "speedup.csv"
    with csv_path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(tabela[0].keys()))
        w.writeheader()
        w.writerows(tabela)

    n, g = serial[0]["n"], serial[0]["geracoes"]
    print(f"\nSerial: {t_serial:.4f} s   (N={n}, {g} gerações, mediana de {len(serial)})\n")
    print(f"{'proc':>4} {'tempo(s)':>9} {'speedup':>8} {'efic.':>6} {'%comun.':>8}")
    for r in tabela:
        print(f"{r['Núcleos']:>4} {r['Tempo de Execução (s)']:>9.4f} {r['Speed-Up']:>8.3f} "
              f"{r['Eficiência']:>6.3f} {r['% comunicação']:>7.1f}%")
    print(f"\nTabela: {csv_path}")


if __name__ == "__main__":
    main()
