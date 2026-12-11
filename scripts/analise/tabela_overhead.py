#!/usr/bin/env python3
"""
tabela_overhead.py — junta vários comparacao.csv numa só tabela de overhead.

De cada teste fica só a métrica principal (eventos/s no processador, MiB/s na
memória, IOPS ou MiB/s no disco, Mbit/s na rede, RTT médio no ping) e as
diferenças não significativas aparecem como "n. s." em vez de uma percentagem.

    python3 tabela_overhead.py -o resultados/csv/overhead \
        resultados/csv/cpu_mem_portatil resultados/csv/cpu_mem_live \
        resultados/csv/disco_portatil resultados/csv/disco_config

Cada argumento é uma pasta criada pelo parse_resultados.py (com comparacao.csv).
Gera, na pasta indicada em -o:
  overhead.csv   — uma linha por (análise, teste, alvo)
  overhead.md    — a mesma tabela em Markdown, uma secção por análise
Só usa a biblioteca padrão do Python.
"""
import argparse, csv, sys
from pathlib import Path

# métrica principal de cada teste: (prefixo do teste, métrica, unidade)
PRINCIPAL = [
    ("cpu_",                 "eventos_s",    "eventos/s"),
    ("mem_",                 "mib_s",        "MiB/s"),
    ("fio_randread",         "read_iops",    "IOPS"),
    ("fio_randwrite",        "write_iops",   "IOPS"),
    ("fio_randrw",           "total_iops",   "IOPS"),
    ("fio_seqread",          "read_mib_s",   "MiB/s"),
    ("fio_seqwrite",         "write_mib_s",  "MiB/s"),
    ("net_tcp",              "mbit_s",       "Mbit/s"),
    ("net_udp",              "mbit_s",       "Mbit/s"),
    ("net_ping",             "rtt_media_ms", "ms"),
]

def principal(teste):
    for prefixo, metrica, unidade in PRINCIPAL:
        if teste.startswith(prefixo):
            return metrica, unidade
    return None, None

def pt(x, casas=1):
    """Número com vírgula decimal e sinal explícito."""
    return f"{x:+.{casas}f}".replace(".", ",")

def ler(pasta):
    f = Path(pasta) / "comparacao.csv"
    if not f.is_file():
        print(f"!! ignorado: {f} não existe", file=sys.stderr)
        return []
    linhas = []
    for r in csv.DictReader(f.open(encoding="utf-8")):
        metrica, unidade = principal(r["teste"])
        if r["metrica"] != metrica or r["delta_pct"] == "":
            continue
        delta = float(r["delta_pct"])
        ic = float(r["ic95_delta_pct"]) if r["ic95_delta_pct"] else None
        sig = r["significativo"]
        if sig == "sim":
            casas = 2 if abs(delta) < 1 else 1          # diferenças pequenas precisam de mais uma casa
            texto = pt(delta, casas) + " %" + (f" ± {ic:.{casas}f}".replace(".", ",") if ic is not None else "")
        elif sig == "nao":
            texto = "n. s."
        else:
            texto = pt(delta) + " % (sem teste)"
        linhas.append(dict(analise=Path(pasta).name, teste=r["teste"], metrica=metrica, unidade=unidade,
                           referencia=r["referencia"], media_ref=r["media_ref"],
                           alvo=r["alvo"], media_alvo=r["media_alvo"],
                           delta_pct=r["delta_pct"], ic95_delta_pct=r["ic95_delta_pct"],
                           p_welch=r["p_welch"], significativo=sig, texto=texto))
    return linhas

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-o", "--saida", default=".", help="pasta onde ficam overhead.csv e overhead.md")
    ap.add_argument("pastas", nargs="+", help="pastas com comparacao.csv")
    a = ap.parse_args()

    linhas = [l for p in a.pastas for l in ler(p)]
    if not linhas:
        sys.exit("!! não foi lida nenhuma comparação")
    saida = Path(a.saida)
    saida.mkdir(parents=True, exist_ok=True)

    with (saida / "overhead.csv").open("w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=linhas[0].keys())
        w.writeheader(); w.writerows(linhas)

    with (saida / "overhead.md").open("w", encoding="utf-8", newline="\n") as fh:
        fh.write("# Overhead face à referência de cada análise\n\n")
        fh.write("Δ% da média face à referência, com o IC95 do Δ%. "
                 "\"n. s.\" = diferença não significativa (teste t de Welch, p ≥ 0,05).\n")
        for analise in dict.fromkeys(l["analise"] for l in linhas):
            grupo = [l for l in linhas if l["analise"] == analise]
            alvos = list(dict.fromkeys(l["alvo"] for l in grupo))
            testes = list(dict.fromkeys(l["teste"] for l in grupo))
            ref = grupo[0]["referencia"]
            fh.write(f"\n## {analise} (referência: `{ref}`)\n\n")
            fh.write("| Teste | Unidade | " + ref + " | " + " | ".join(alvos) + " |\n")
            fh.write("|---|---|---:|" + "---:|" * len(alvos) + "\n")
            for t in testes:
                celulas = {l["alvo"]: l for l in grupo if l["teste"] == t}
                primeira = next(iter(celulas.values()))
                fh.write(f"| `{t}` | {primeira['unidade']} | {primeira['media_ref']} | "
                         + " | ".join(celulas[x]["texto"] if x in celulas else "—" for x in alvos) + " |\n")
    print(f"{len(linhas)} comparações -> {saida / 'overhead.csv'}, {saida / 'overhead.md'}")

if __name__ == "__main__":
    main()
