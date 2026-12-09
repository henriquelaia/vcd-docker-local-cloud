#!/usr/bin/env python3
"""
parse_resultados.py — converte as pastas criadas pelo bench.sh em CSV.

    python3 parse_resultados.py resultados_hyperv_* resultados_vmware_* \
                                resultados_rede_hyperv_* resultados_rede_vmware_* \
                                resultados_rede_udp_hyperv_* resultados_rede_udp_vmware_*

  Com a referência sem virtualização (a primeira pasta é a referência):
    python3 parse_resultados.py resultados_nativo_semturbo_* resultados_hyperv_2* resultados_vmware_2*
    python3 parse_resultados.py resultados_anfitriao_* resultados_hyperv_2* resultados_vmware_2*
    python3 parse_resultados.py resultados_rede_anfitriao_* resultados_rede_hyperv_* resultados_rede_vmware_*

  Escolher a pasta dos CSV (por omissão, a pasta atual):
    python3 parse_resultados.py -o resultados/csv/cpu_mem resultados/brutos/resultados_nativo_live_* ...

  Escolher a referência pela etiqueta (em vez da primeira pasta), por exemplo para
  comparar os ambientes virtualizados entre si nos testes que a referência não tem:
    python3 parse_resultados.py -r hyperv -o resultados/csv/rede_portatil_virt ...

Gera:
  corridas.csv     — um valor por corrida
  resumo.csv       — média, desvio-padrão amostral, IC95% (t de Student), CV%,
                     mediana, mínimo e máximo
  comparacao.csv   — Δ% de cada etiqueta face à referência, com o IC95% do Δ%
                     (método delta sobre a razão das médias), o valor-p do teste t
                     de Welch (bilateral) e se a diferença é significativa (p < 0,05)

Como ler o comparacao.csv:
  - "significativo = nao" quer dizer que as N repetições não distinguem os dois
    ambientes: o Δ% não deve ser apresentado como perda nem como ganho.
  - As repetições são feitas numa única sessão; o IC95% mede a variação dentro
    da sessão, não entre arranques ou dias diferentes.
  - As latências máximas (lat_max_*) dependem de um único evento por corrida e
    têm CV muito elevado: não servem para conclusões.
Só usa a biblioteca padrão do Python.
"""
import argparse, csv, json, math, os, re, statistics as st, sys
from pathlib import Path

# ------------------------------------------------------------- estatística ---
def _betacf(a, b, x):
    """Fração contínua da função beta incompleta (método de Lentz)."""
    tiny = 1e-300
    qab, qap, qam = a + b, a + 1.0, a - 1.0
    c, d = 1.0, 1.0 - qab * x / qap
    d = 1.0 / (d if abs(d) > tiny else tiny)
    h = d
    for m in range(1, 400):
        m2 = 2 * m
        for aa in (m * (b - m) * x / ((qam + m2) * (a + m2)),
                   -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2))):
            d = 1.0 + aa * d
            d = 1.0 / (d if abs(d) > tiny else tiny)
            c = 1.0 + aa / c
            c = c if abs(c) > tiny else tiny
            delta = d * c
            h *= delta
        if abs(delta - 1.0) < 1e-14:
            break
    return h

def _betai(a, b, x):
    """Função beta incompleta regularizada I_x(a, b)."""
    if x <= 0.0:
        return 0.0
    if x >= 1.0:
        return 1.0
    ln = math.lgamma(a + b) - math.lgamma(a) - math.lgamma(b) + a * math.log(x) + b * math.log(1.0 - x)
    if x < (a + 1.0) / (a + b + 2.0):
        return math.exp(ln) * _betacf(a, b, x) / a
    return 1.0 - math.exp(ln) * _betacf(b, a, 1.0 - x) / b

def p_bilateral(t, df):
    """Valor-p bilateral da distribuição t de Student com df graus de liberdade."""
    return _betai(df / 2.0, 0.5, df / (df + t * t))

def t975(df):
    """Quantil 0,975 da t de Student (df pode não ser inteiro: Welch)."""
    lo, hi = 0.0, 1000.0
    for _ in range(200):
        mid = (lo + hi) / 2.0
        if p_bilateral(mid, df) > 0.05:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2.0

def welch(xa, xr):
    """Compara as amostras xa (alvo) e xr (referência).
    Devolve (meia-largura do IC95% do Δ%, valor-p), ou (None, None) se não for calculável."""
    na, nr = len(xa), len(xr)
    if na < 2 or nr < 2:
        return None, None
    ma, mr = st.mean(xa), st.mean(xr)
    va, vr = st.variance(xa) / na, st.variance(xr) / nr
    if va + vr == 0 or mr == 0:
        return None, None
    df = (va + vr) ** 2 / ((va ** 2 / (na - 1) if va else 0.0) + (vr ** 2 / (nr - 1) if vr else 0.0))
    p = p_bilateral((ma - mr) / math.sqrt(va + vr), df)
    ic = None
    if ma != 0:
        razao = ma / mr
        ic = 100.0 * t975(df) * abs(razao) * math.sqrt(va / ma ** 2 + vr / mr ** 2)
    return ic, p

def parse_sysbench(txt):
    m = {}
    g = lambda p: (re.search(p, txt) or [None, None])[1]
    if (v := g(r"events per second:\s+([\d.]+)")):        m["eventos_s"] = float(v)
    if (v := g(r"\(([\d.]+) MiB/sec\)")):                  m["mib_s"] = float(v)
    if (v := g(r"Total operations:\s+\d+\s+\(([\d.]+) per second\)")): m["ops_s"] = float(v)
    if (v := g(r"avg:\s+([\d.]+)")):                       m["lat_media_ms"] = float(v)
    if (v := g(r"95th percentile:\s+([\d.]+)")):           m["lat_p95_ms"] = float(v)
    if (v := g(r"max:\s+([\d.]+)")):                       m["lat_max_ms"] = float(v)
    return m

def parse_iperf(data):
    end = data["end"]
    proto = data.get("start", {}).get("test_start", {}).get("protocol", "TCP")
    if proto == "UDP":                                       # UDP: lado recetor
        u = end.get("sum_received") or end["sum"]
        m = {"mbit_s": u["bits_per_second"] / 1e6,
             "jitter_ms": u.get("jitter_ms", 0.0),
             "perda_pct": u.get("lost_percent", 0.0)}
        cpu = end.get("cpu_utilization_percent", {})
        if "remote_total" in cpu:
            m["cpu_anfitriao_pct"] = cpu["remote_total"]
        return m
    m = {"mbit_s": end["sum_received"]["bits_per_second"] / 1e6}
    if "retransmits" in end.get("sum_sent", {}):
        m["retransmissoes"] = end["sum_sent"]["retransmits"]
    cpu = end.get("cpu_utilization_percent", {})
    if "host_total" in cpu:
        m["cpu_convidado_pct"] = cpu["host_total"]
    if "remote_total" in cpu:
        m["cpu_anfitriao_pct"] = cpu["remote_total"]
    return m

def parse_ping(txt):
    m = {}
    if (x := re.search(r"= ([\d.]+)/([\d.]+)/([\d.]+)/([\d.]+) ms", txt)):
        m.update(rtt_min_ms=float(x[1]), rtt_media_ms=float(x[2]),
                 rtt_max_ms=float(x[3]), rtt_mdev_ms=float(x[4]))
    if (x := re.search(r"([\d.]+)% packet loss", txt)):
        m["perda_pct"] = float(x[1])
    return m

def parse_json(path):
    data = json.loads(Path(path).read_text())
    return parse_iperf(data) if "end" in data and "jobs" not in data else parse_fio(data)

def parse_fio(data):
    job = data["jobs"][0]
    m = {}
    for d in ("read", "write"):
        x = job[d]
        if x["io_bytes"] == 0:
            continue
        m[f"{d}_iops"] = x["iops"]
        m[f"{d}_mib_s"] = x["bw"] / 1024
        m[f"{d}_lat_media_us"] = x["lat_ns"]["mean"] / 1000
        pct = x["clat_ns"].get("percentile", {})
        if "99.000000" in pct:
            m[f"{d}_lat_p99_us"] = pct["99.000000"] / 1000
    if "read_iops" in m and "write_iops" in m:
        m["total_iops"] = m["read_iops"] + m["write_iops"]
        m["total_mib_s"] = m["read_mib_s"] + m["write_mib_s"]
    return m

def tag_of(d):
    mm = re.match(r"resultados_(?:rede_udp_|rede_)?(.+?)_\d{8}_\d{4}$", Path(d).name)
    return mm[1] if mm else Path(d).name.split("_")[1]

def main(dirs, ref=None):
    rows = []
    dirs = [d for d in dirs if Path(d).is_dir()]
    if not dirs:
        sys.exit("!! nenhuma das pastas indicadas existe")
    for d in map(Path, dirs):
        tag = tag_of(d)
        for f in sorted(d.iterdir()):
            mm = re.match(r"(.+)_(\d{1,2})\.(txt|json)$", f.name)
            if not mm:
                continue
            test, run = mm[1], int(mm[2])
            try:
                if f.suffix == ".json":
                    vals = parse_json(f)
                elif test.startswith("net_ping"):
                    vals = parse_ping(f.read_text())
                else:
                    vals = parse_sysbench(f.read_text())
            except (ValueError, KeyError) as e:      # corrida incompleta ou ficheiro vazio
                print(f"!! ignorado {d.name}/{f.name}: {type(e).__name__}: {e}", file=sys.stderr)
                continue
            for k, v in vals.items():
                rows.append(dict(tag=tag, teste=test, metrica=k, corrida=run, valor=v))
    if not rows:
        sys.exit("!! não foi lido nenhum valor")

    with open("corridas.csv", "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=rows[0].keys()); w.writeheader(); w.writerows(rows)

    groups = {}
    for r in rows:
        groups.setdefault((r["tag"], r["teste"], r["metrica"]), []).append(r["valor"])
    resumo = []
    for (tag, teste, met), xs in groups.items():
        n = len(xs); mu = st.mean(xs); sd = st.stdev(xs) if n > 1 else 0.0
        ic = t975(n - 1) * sd / n ** 0.5 if n > 1 else 0.0
        resumo.append(dict(tag=tag, teste=teste, metrica=met, n=n, media=round(mu, 4),
                           desvio=round(sd, 4), ic95=round(ic, 4),
                           cv_pct=round(100 * sd / mu, 2) if mu else 0,
                           mediana=round(st.median(xs), 4),
                           minimo=round(min(xs), 4), maximo=round(max(xs), 4)))
    with open("resumo.csv", "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=resumo[0].keys()); w.writeheader(); w.writerows(resumo)

    ref = ref or tag_of(dirs[0])
    if not any(tag == ref for tag, _, _ in groups):
        sys.exit(f"!! a referência '{ref}' não está nas pastas indicadas")
    idx = {(r["tag"], r["teste"], r["metrica"]): r for r in resumo}
    comp = []
    for (tag, teste, met), r in idx.items():
        if tag == ref or (ref, teste, met) not in idx:
            continue
        b = idx[(ref, teste, met)]
        ic, p = welch(groups[(tag, teste, met)], groups[(ref, teste, met)])
        comp.append(dict(teste=teste, metrica=met, referencia=ref, media_ref=b["media"],
                         alvo=tag, media_alvo=r["media"],
                         delta_pct=(round(100 * (r["media"] - b["media"]) / b["media"], 2)
                                    if b["media"] else ""),
                         ic95_delta_pct="" if ic is None or not b["media"] else round(ic, 2),
                         p_welch="" if p is None else float(f"{p:.3g}"),
                         significativo="" if p is None else ("sim" if p < 0.05 else "nao")))
    if comp:
        with open("comparacao.csv", "w", newline="") as fh:
            w = csv.DictWriter(fh, fieldnames=comp[0].keys()); w.writeheader(); w.writerows(comp)
    print(f"{len(rows)} valores -> corridas.csv, resumo.csv" + (f", comparacao.csv (referência: {ref})" if comp else ""))

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-o", "--saida", help="pasta onde ficam os CSV (por omissão, a pasta atual)")
    ap.add_argument("-r", "--referencia", help="etiqueta de referência (por omissão, a da primeira pasta)")
    ap.add_argument("pastas", nargs="+", help="pastas resultados_<etiqueta>_<data>")
    a = ap.parse_args()
    pastas = [str(Path(x).resolve()) for x in a.pastas]
    if a.saida:
        Path(a.saida).mkdir(parents=True, exist_ok=True)
        os.chdir(a.saida)
    main(pastas, a.referencia)
