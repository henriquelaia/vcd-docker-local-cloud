#!/usr/bin/env python3
"""
regenerar_csv.py — refaz todos os CSV de resultados/csv/ a partir dos dados brutos.

Serve para verificar os resultados sem repetir as medições: os CSV e a tabela de
overhead do repositório têm de sair iguais dos ficheiros originais do sysbench,
do fio, do iperf3 e do ping.

    python3 scripts/analise/regenerar_csv.py --verificar   # refaz numa pasta temporária e compara
    python3 scripts/analise/regenerar_csv.py               # refaz em resultados/csv/
    python3 scripts/analise/regenerar_csv.py --listar      # mostra as análises e as pastas de cada uma

Cada análise é uma lista de cenários (etiquetas); o primeiro é a referência, salvo
indicação em contrário. As pastas são procuradas pelo nome exato da etiqueta
(resultados_[rede_|rede_udp_]<etiqueta>_<AAAAMMDD>_<HHMM>), por isso "docker_desktop"
não apanha "docker_desktop_2cpu". Uma análise sem dados da referência é ignorada
(cenário ainda por medir).
Só usa a biblioteca padrão do Python (3.8 ou superior).
"""
import argparse, filecmp, re, subprocess, sys, tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
ORIGEM = {
    "P1": REPO / "resultados" / "projeto1" / "dados_brutos",   # 1.º projeto (VMs e referências nativas)
    "B":  REPO / "resultados" / "brutos",                      # este projeto
}
CSV = REPO / "resultados" / "csv"
AQUI = Path(__file__).resolve().parent

BENCH, REDE, UDP = "", "rede_", "rede_udp_"

# (análise, referência por etiqueta ou None = primeira pasta, [(origem, tipo, etiqueta[, data])])
ANALISES = [
    ("cpu_mem_portatil", None, [
        ("P1", BENCH, "nativo_semturbo"), ("B", BENCH, "docker_desktop"),
        ("P1", BENCH, "hyperv"), ("P1", BENCH, "vmware")]),
    ("cpu_mem_live", None, [
        ("B", BENCH, "nativo_live", "20261201"), ("B", BENCH, "docker_live", "20261201")]),
    ("disco_portatil", None, [
        ("P1", BENCH, "anfitriao"), ("B", BENCH, "docker_desktop"),
        ("P1", BENCH, "hyperv"), ("P1", BENCH, "vmware")]),
    ("rede_portatil", None, [
        ("P1", REDE, "anfitriao"), ("B", REDE, "docker_desktop"), ("B", UDP, "docker_desktop"),
        ("P1", REDE, "hyperv"), ("P1", REDE, "vmware"), ("P1", UDP, "hyperv"), ("P1", UDP, "vmware")]),
    ("bench_portatil_virt", "hyperv", [
        ("B", BENCH, "docker_desktop"), ("P1", BENCH, "hyperv"), ("P1", BENCH, "vmware")]),
    ("rede_portatil_virt", "hyperv", [
        ("B", REDE, "docker_desktop"), ("B", UDP, "docker_desktop"),
        ("P1", REDE, "hyperv"), ("P1", REDE, "vmware"), ("P1", UDP, "hyperv"), ("P1", UDP, "vmware")]),
    # ---- medidas a 11 e 12/12/2026 (COMANDOS.md, secções 3.4, 4 e 5); a cloud (6 e 7) está por medir ----
    ("disco_config", None, [
        ("B", BENCH, "cfg_volume"), ("B", BENCH, "cfg_camada"),
        ("B", BENCH, "cfg_bind"), ("B", BENCH, "cfg_volume2")]),
    ("rede_config", None, [
        ("B", REDE, "cfg_bridge"), ("B", REDE, "cfg_host"), ("B", REDE, "cfg_anfitriao"), ("B", REDE, "cfg_lan"),
        ("B", UDP, "cfg_bridge"), ("B", UDP, "cfg_host"), ("B", UDP, "cfg_anfitriao"), ("B", UDP, "cfg_lan")]),
    ("rede_live", None, [
        ("B", REDE, "nativo_live"), ("B", REDE, "docker_live_bridge"), ("B", REDE, "docker_live_host"),
        ("B", UDP, "nativo_live"), ("B", UDP, "docker_live_bridge"), ("B", UDP, "docker_live_host")]),
    ("controlo_anfitriao", None, [
        ("P1", BENCH, "anfitriao"), ("B", BENCH, "anfitriao_dez"),
        ("P1", REDE, "anfitriao"), ("B", REDE, "anfitriao_dez")]),
    ("controlo_2cpu", "hyperv", [
        ("B", BENCH, "docker_desktop_2cpu"), ("B", BENCH, "docker_desktop"), ("P1", BENCH, "hyperv"),
        ("B", REDE, "docker_desktop_2cpu"), ("B", REDE, "docker_desktop"), ("P1", REDE, "hyperv"),
        ("B", UDP, "docker_desktop_2cpu"), ("B", UDP, "docker_desktop"), ("P1", UDP, "hyperv")]),
    ("cloud", None, [
        ("B", BENCH, "vm_nativo"), ("B", BENCH, "vm_nativo2"), ("B", BENCH, "vm_docker"), ("B", BENCH, "aci"),
        ("B", REDE, "vm_nativo"), ("B", REDE, "vm_docker"), ("B", REDE, "aci"),
        ("B", UDP, "vm_nativo"), ("B", UDP, "vm_docker"), ("B", UDP, "aci")]),
]
# análises que entram na tabela única de overhead, pela ordem em que aparecem
OVERHEAD = ["cpu_mem_portatil", "cpu_mem_live", "disco_portatil", "bench_portatil_virt",
            "rede_portatil_virt", "disco_config", "rede_config", "rede_live", "cloud"]


def pastas(origem, tipo, etiqueta, data=None):
    """Pastas resultados_<tipo><etiqueta>_<data>_<hora> (só pastas, nome exato da etiqueta)."""
    padrao = re.compile(r"resultados_%s%s_(\d{8})_\d{4}$" % (tipo, re.escape(etiqueta)))
    achadas = []
    for p in sorted(ORIGEM[origem].iterdir()):
        m = padrao.match(p.name)
        if p.is_dir() and m and (data is None or m.group(1) == data):
            achadas.append(p)
    return achadas


def resolver(cenarios):
    """Lista de pastas da análise, ou None se faltam os dados da referência (primeiro
    cenário) ou se não há nenhum outro cenário para comparar com ela."""
    todas, etiquetas = [], set()
    for i, c in enumerate(cenarios):
        ps = pastas(*c)
        if i == 0 and not ps:
            return None
        if ps:
            etiquetas.add(c[2])
        todas += ps
    return todas if len(etiquetas) > 1 else None


def correr(script, argumentos):
    r = subprocess.run([sys.executable, str(AQUI / script)] + [str(a) for a in argumentos],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        print(r.stdout, r.stderr, sep="\n")
        sys.exit("!! %s falhou" % script)


def gerar(destino):
    """Refaz as análises com dados em <destino>; devolve os nomes das que foram feitas."""
    feitas = []
    for nome, ref, cenarios in ANALISES:
        ps = resolver(cenarios)
        if ps is None:
            print("  (sem dados)  %s" % nome)
            continue
        correr("parse_resultados.py", (["-r", ref] if ref else []) + ["-o", destino / nome] + ps)
        feitas.append(nome)
        print("  feita        %s  (%d pastas)" % (nome, len(ps)))
    correr("tabela_overhead.py", ["-o", destino / "overhead"] + [destino / n for n in OVERHEAD if n in feitas])
    print("  feita        overhead")
    return feitas + ["overhead"]


def iguais(a, b):
    """Compara dois ficheiros de texto sem olhar aos fins de linha (LF ou CRLF)."""
    if filecmp.cmp(a, b, shallow=False):
        return True
    return a.read_bytes().replace(b"\r\n", b"\n") == b.read_bytes().replace(b"\r\n", b"\n")


def main():
    ap = argparse.ArgumentParser(description="Refaz os CSV de resultados/csv/ a partir dos dados brutos.")
    ap.add_argument("--verificar", action="store_true",
                    help="refaz numa pasta temporária e compara com os CSV do repositório, sem os alterar")
    ap.add_argument("--listar", action="store_true", help="mostra as análises e as pastas que cada uma usa")
    a = ap.parse_args()

    if a.listar:
        for nome, ref, cenarios in ANALISES:
            ps = resolver(cenarios)
            print("%s  (referência: %s)" % (nome, ref or cenarios[0][2]))
            for p in ps or []:
                print("    %s" % p.relative_to(REPO).as_posix())
            if ps is None:
                print("    (sem dados: por medir)")
        return

    if not a.verificar:
        gerar(CSV)
        return

    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        feitas = gerar(tmp)
        diferentes = 0
        print()
        for nome in feitas:
            for novo in sorted((tmp / nome).iterdir()):
                antigo = CSV / nome / novo.name
                if not antigo.exists():
                    estado = "FALTA NO REPOSITÓRIO"
                elif iguais(novo, antigo):
                    estado = "igual"
                else:
                    estado = "DIFERENTE"
                diferentes += estado != "igual"
                print("  %-22s resultados/csv/%s/%s" % (estado, nome, novo.name))
        por_gerar = sorted(p.name for p in CSV.iterdir() if p.is_dir() and p.name not in feitas)
        for nome in por_gerar:
            diferentes += 1
            print("  %-22s resultados/csv/%s/ (existe no repositório mas não foi regenerada)" % ("SEM DADOS BRUTOS", nome))
        print()
        if diferentes:
            sys.exit("!! %d ficheiro(s) não coincidem com os dados brutos" % diferentes)
        print("Todos os CSV do repositório saem iguais dos dados brutos.")


if __name__ == "__main__":
    main()
