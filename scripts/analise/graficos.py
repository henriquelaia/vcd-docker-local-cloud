#!/usr/bin/env python3
"""
graficos.py — gera as figuras do relatório (pgfplots) a partir dos CSV de resultados/csv/.

    python3 scripts/analise/graficos.py            # escreve relatorio/figuras/*.tex
    python3 scripts/analise/graficos.py -o pasta   # noutra pasta

Cada ficheiro é um ambiente tikzpicture completo, para incluir no relatório com
\\input{figuras/<nome>}. Os valores vêm de overhead.csv (Δ% e IC95 da métrica principal
de cada teste) e dos resumo.csv (médias e IC95): nenhum número é escrito à mão.
Uma figura cuja análise ainda não existe é ignorada.
Só usa a biblioteca padrão do Python (3.8 ou superior).
"""
import argparse, csv
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CSV = REPO / "resultados" / "csv"

# cor fixa por ambiente, igual em todas as figuras
CORES = {"docker_desktop": "257DE0", "hyperv": "F47230", "vmware": "00B894", "vm_docker": "6A4CE2", "neutro": "8A8A8A"}
NOMES = {"docker_desktop": "Docker Desktop", "hyperv": "Hyper-V", "vmware": "VMware",
         "vm_docker": "Docker Engine na VM", "vm_nativo2": "Nativo repetido (controlo do disco)"}
COR_DE = {"vm_nativo2": "neutro"}  # ambientes de controlo usam o cinzento

CABECALHO = "% Gerado por scripts/analise/graficos.py a partir de resultados/csv/ -- não editar à mão.\n"
DEFCORES = "".join("\\definecolor{vcd%s}{HTML}{%s}\n" % (k.replace("_", ""), v) for k, v in CORES.items())


def ler(caminho):
    with open(caminho, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def num(x, casas=2):
    return ("%.*f" % (casas, float(x)))


def barras_delta(analise, testes, alvos, ylabel, ymin, ymax):
    """Barras agrupadas: Δ% de cada alvo face à referência da análise, com IC95."""
    linhas = [r for r in ler(CSV / "overhead" / "overhead.csv") if r["analise"] == analise]
    if not linhas:
        return None
    ref = linhas[0]["referencia"]
    rotulos = ",".join("{%s}" % t[1] for t in testes)
    s = CABECALHO + DEFCORES
    s += "\\begin{tikzpicture}\n\\begin{axis}[\n"
    s += "  ybar, bar width=4.2pt, width=\\columnwidth, height=4.6cm,\n"
    s += "  ymin=%s, ymax=%s, ylabel={%s},\n" % (ymin, ymax, ylabel)
    s += "  xtick={1,...,%d}, xticklabels={%s},\n" % (len(testes), rotulos)
    s += "  x tick label style={font=\\scriptsize, rotate=30, anchor=east},\n"
    s += "  y tick label style={font=\\scriptsize, /pgf/number format/use comma}, ylabel style={font=\\scriptsize},\n"
    s += "  ymajorgrids, grid style={black!12}, axis line style={black!50}, tick style={black!50},\n"
    s += "  xtick pos=bottom, ytick pos=left, enlarge x limits=0.1,\n"
    s += "  extra y ticks={0}, extra y tick labels={}, extra y tick style={grid style={black!60}},\n"
    s += "  legend style={font=\\scriptsize, draw=none, fill=none, at={(0.5,1.03)}, anchor=south, legend columns=-1, /tikz/every even column/.style={column sep=6pt}},\n"
    s += "  legend image code/.code={\\draw[#1,draw=none] (0cm,-0.08cm) rectangle (0.22cm,0.12cm);},\n"
    s += "  error bars/y dir=both, error bars/y explicit, error bars/error bar style={black!70, line width=0.4pt}, error bars/error mark options={black!70, rotate=90, mark size=1.3pt},\n"
    s += "]\n"
    for alvo in alvos:
        pontos = []
        for i, (teste, _) in enumerate(testes, 1):
            r = [x for x in linhas if x["teste"] == teste and x["alvo"] == alvo]
            if r:
                pontos.append("(%d,%s) +- (0,%s)" % (i, num(r[0]["delta_pct"]), num(r[0]["ic95_delta_pct"])))
        s += "\\addplot[fill=vcd%s, draw=none] coordinates {%s};\n" % (alvo.replace("_", ""), " ".join(pontos))
        s += "\\addlegendentry{%s}\n" % NOMES[alvo]
    s += "\\end{axis}\n\\end{tikzpicture}\n"
    s += "%% referência: %s\n" % ref
    return s


def barras_delta_h(analise, testes, alvos, xlabel, xmin, xmax):
    """Barras horizontais: Δ% de cada alvo face à referência da análise, com IC95 (um teste por linha)."""
    f = CSV / "overhead" / "overhead.csv"
    linhas = [r for r in ler(f) if r["analise"] == analise] if f.exists() else []
    if not linhas:
        return None
    n = len(testes)
    s = CABECALHO + DEFCORES
    s += "\\begin{tikzpicture}\n\\begin{axis}[\n"
    s += "  xbar, bar width=2.6pt, width=0.74\\columnwidth, height=7.6cm,\n"
    s += "  xmin=%s, xmax=%s, xlabel={%s},\n" % (xmin, xmax, xlabel)
    s += "  ytick={1,...,%d}, yticklabels={%s},\n" % (n, ",".join("{%s}" % t[1] for t in reversed(testes)))
    s += "  y tick label style={font=\\scriptsize}, x tick label style={font=\\scriptsize, /pgf/number format/use comma}, xlabel style={font=\\scriptsize},\n"
    s += "  xmajorgrids, grid style={black!12}, axis line style={black!50}, tick style={black!50},\n"
    s += "  xtick pos=bottom, ytick pos=left, ytick style={draw=none}, enlarge y limits=0.05,\n"
    s += "  extra x ticks={0}, extra x tick labels={}, extra x tick style={grid style={black!60}},\n"
    s += "  legend style={font=\\scriptsize, draw=none, fill=none, at={(0.5,1.02)}, anchor=south, legend columns=1, cells={anchor=west}},\n"
    s += "  legend image code/.code={\\draw[#1,draw=none] (0cm,-0.08cm) rectangle (0.22cm,0.12cm);},\n"
    s += "  error bars/x dir=both, error bars/x explicit, error bars/error bar style={black!70, line width=0.4pt}, error bars/error mark options={black!70, mark size=1.1pt},\n"
    s += "]\n"
    for alvo in alvos:
        pontos = []
        for i, (teste, _) in enumerate(testes):
            r = [x for x in linhas if x["teste"] == teste and x["alvo"] == alvo]
            if r:
                pontos.append("(%s,%d) +- (%s,0)" % (num(r[0]["delta_pct"]), n - i, num(r[0]["ic95_delta_pct"])))
        s += "\\addplot[fill=vcd%s, draw=none] coordinates {%s};\n" % (COR_DE.get(alvo, alvo).replace("_", ""), " ".join(pontos))
        s += "\\addlegendentry{%s}\n" % NOMES[alvo]
    s += "\\end{axis}\n\\end{tikzpicture}\n"
    s += "%% referência: %s\n" % linhas[0]["referencia"]
    return s


def valor(analise, tag, teste, metrica):
    for r in ler(CSV / analise / "resumo.csv"):
        if r["tag"] == tag and r["teste"] == teste and r["metrica"] == metrica:
            return float(r["media"]), float(r["ic95"])
    raise KeyError((analise, tag, teste, metrica))


def texto_debito(mbit):
    if mbit >= 1000:
        return ("%.1f Gbit/s" % (mbit / 1000)).replace(".", "{,}")
    return "%.0f Mbit/s" % mbit


def barras_rede():
    """Débito TCP (envio) de cada percurso, em escala logarítmica."""
    percursos = [  # (rótulo, análise, etiqueta), de cima para baixo
        ("Nativo, \\textit{loopback}", "rede_live", "nativo_live"),
        ("Docker CE, \\textit{host}", "rede_live", "docker_live_host"),
        ("Docker CE, \\textit{bridge}", "rede_live", "docker_live_bridge"),
        ("Docker Desktop, \\textit{host}", "rede_config", "cfg_host"),
        ("Docker Desktop, \\textit{bridge}", "rede_config", "cfg_bridge"),
        ("Hyper-V $\\rightarrow$ anfitrião", "rede_portatil_virt", "hyperv"),
        ("VMware $\\rightarrow$ anfitrião", "rede_portatil_virt", "vmware"),
        ("Docker Desktop $\\rightarrow$ Windows (IP)", "rede_config", "cfg_lan"),
        ("Docker Desktop $\\rightarrow$ Windows (nome)", "rede_config", "cfg_anfitriao"),
    ]
    if not all((CSV / a / "resumo.csv").exists() for _, a, _ in percursos):
        return None
    n = len(percursos)
    pontos, rotulos = [], []
    for i, (rotulo, analise, tag) in enumerate(percursos):
        m, ic = valor(analise, tag, "net_tcp_up", "mbit_s")
        pontos.append("(%s,%d) +- (%s,0) [%s]" % (num(m, 1), n - i, num(ic, 1), texto_debito(m)))
        rotulos.append("{%s}" % rotulo)
    s = CABECALHO + DEFCORES
    s += "\\begin{tikzpicture}\n\\begin{axis}[\n"
    s += "  xbar, bar width=5pt, width=0.62\\columnwidth, height=5.4cm,\n"
    s += "  xmode=log, xmin=100, xmax=3000000, xtick={100,1000,10000,100000}, xlabel={Débito TCP, envio (Mbit/s)},\n"
    s += "  ytick={%s}, yticklabels={%s},\n" % (",".join(str(n - i) for i in range(n)), ",".join(rotulos))
    s += "  y tick label style={font=\\scriptsize}, x tick label style={font=\\scriptsize}, xlabel style={font=\\scriptsize},\n"
    s += "  xmajorgrids, grid style={black!12}, axis line style={black!50}, tick style={black!50},\n"
    s += "  xtick pos=bottom, ytick pos=left, ytick style={draw=none}, enlarge y limits=0.08,\n"
    s += "  nodes near coords, point meta=explicit symbolic,\n"
    s += "  every node near coord/.append style={font=\\scriptsize, anchor=west, xshift=3pt, text=black},\n"
    s += "  error bars/x dir=both, error bars/x explicit, error bars/error bar style={black!70, line width=0.4pt}, error bars/error mark options={black!70, mark size=1.3pt},\n"
    s += "]\n"
    s += "\\addplot[fill=vcdneutro, draw=none] coordinates {%s};\n" % " ".join(pontos)
    s += "\\end{axis}\n\\end{tikzpicture}\n"
    return s


CPU_MEM = [("cpu_t1", "CPU, 1 \\textit{thread}"), ("cpu_t2", "CPU, 2 \\textit{threads}"),
           ("mem_1k_seq_w", "Escr. 1 KiB"), ("mem_1m_seq_w", "Escr. 1 MiB"),
           ("mem_1m_seq_r", "Leit. 1 MiB"), ("mem_256m_rnd_r", "Leit. aleat. 256 MiB")]
DISCO = [("fio_randread_4k_qd1", "Leit. 4k, $Q$=1"), ("fio_randwrite_4k_qd1", "Escr. 4k, $Q$=1"),
         ("fio_randrw_4k_qd1", "Mista 4k, $Q$=1"), ("fio_randrw_4k_qd32", "Mista 4k, $Q$=32"),
         ("fio_seqread_1m_qd16", "Leit. seq. 1M"), ("fio_seqwrite_1m_qd16", "Escr. seq. 1M")]
ALVOS = ["docker_desktop", "hyperv", "vmware"]
REDE_TCP = [("net_tcp_up", "TCP, envio"), ("net_tcp_down", "TCP, receção"), ("net_tcp_up_p4", "TCP, 4 ligações")]

FIGURAS = [
    ("fig_cpu_mem", lambda: barras_delta("cpu_mem_portatil", CPU_MEM, ALVOS, "$\\Delta\\%$ face ao nativo", -65, 30)),
    ("fig_disco", lambda: barras_delta("disco_portatil", DISCO, ALVOS, "$\\Delta\\%$ face ao anfitrião", -100, 60)),
    ("fig_rede_tcp", barras_rede),
    ("fig_cloud", lambda: barras_delta_h("cloud", CPU_MEM + DISCO + REDE_TCP, ["vm_docker", "vm_nativo2"],
                                         "$\\Delta\\%$ face ao nativo na mesma VM", -100, 60)),
]


def main():
    ap = argparse.ArgumentParser(description="Gera as figuras do relatório a partir dos CSV.")
    ap.add_argument("-o", "--saida", type=Path, default=REPO / "relatorio" / "figuras")
    a = ap.parse_args()
    a.saida.mkdir(parents=True, exist_ok=True)
    for nome, gerar in FIGURAS:
        tex = gerar()
        if tex is None:
            print("  (sem dados)  %s" % nome)
            continue
        (a.saida / (nome + ".tex")).write_text(tex, encoding="utf-8", newline="\n")
        print("  feita        %s" % (a.saida / (nome + ".tex")).relative_to(REPO).as_posix())


if __name__ == "__main__":
    main()
