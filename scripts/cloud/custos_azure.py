#!/usr/bin/env python3
"""
custos_azure.py — custo de cada configuração cloud, com os preços oficiais da
Azure Retail Prices API (https://prices.azure.com/api/retail/prices, pública).

  Preços por hora e custo de uma duração indicada:
    python3 custos_azure.py --regiao spaincentral --moeda EUR --aci-horas 1.5 --vm-horas 3

  Durações lidas das pastas de resultados (campo duracao_s do ambiente*.txt):
    python3 custos_azure.py --regiao spaincentral --moeda EUR --de-resultados resultados/brutos

Configurações (as do PLANO.md):
  ACI : --aci-vcpu 2 --aci-mem 4          (Linux, Standard)
  VM  : --vm Standard_D2s_v4 --disco P6   (Linux, pagamento por utilização; disco Premium SSD 64 GB)

Notas:
  - Os preços são de lista (sem descontos) e o crédito Azure for Students é gasto à mesma taxa.
  - A VM é cobrada desde que é criada até ser apagada; as durações dos testes são um mínimo.
  - Durante os testes de rede no ACI correm DOIS container groups (cliente e servidor).
Só usa a biblioteca padrão do Python.
"""
import argparse
import json
import re
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://prices.azure.com/api/retail/prices"
HORAS_MES = 730


def precos(filtro, moeda):
    url = f"{API}?currencyCode='{moeda}'&$filter={urllib.parse.quote(filtro)}"
    itens = []
    while url:
        with urllib.request.urlopen(url, timeout=30) as r:
            dados = json.load(r)
        itens += dados["Items"]
        url = dados.get("NextPageLink")
    return itens


def um(itens, descricao):
    if not itens:
        raise SystemExit(f"!! Preço não encontrado: {descricao}")
    return itens[0]


def preco_aci(regiao, moeda):
    it = precos(f"serviceName eq 'Container Instances' and armRegionName eq '{regiao}' "
                f"and priceType eq 'Consumption'", moeda)
    base = [i for i in it if i["productName"] == "Container Instances"]
    vcpu = um([i for i in base if i["meterName"] == "Standard vCPU Duration"], "ACI vCPU")
    mem = um([i for i in base if i["meterName"] == "Standard Memory Duration"], "ACI memória")
    for x in (vcpu, mem):
        assert "Hour" in x["unitOfMeasure"], x["unitOfMeasure"]
    return vcpu["retailPrice"], mem["retailPrice"]


def preco_vm(regiao, sku, moeda):
    it = precos(f"serviceName eq 'Virtual Machines' and armRegionName eq '{regiao}' "
                f"and armSkuName eq '{sku}' and priceType eq 'Consumption'", moeda)
    linux = [i for i in it if "Windows" not in i["productName"]
             and "Spot" not in i["meterName"] and "Low Priority" not in i["meterName"]]
    x = um(linux, f"VM {sku}")
    return x["retailPrice"], x["productName"]


def preco_disco(regiao, nome, moeda):
    it = precos(f"serviceName eq 'Storage' and armRegionName eq '{regiao}' "
                f"and meterName eq '{nome} LRS Disk' and priceType eq 'Consumption'", moeda)
    x = um(it, f"disco {nome}")
    return x["retailPrice"] / HORAS_MES  # preço mensal -> por hora


def horas_de_resultados(pasta):
    """Soma duracao_s por cenário: ACI (etiquetas aci*) e VM (etiquetas vm_*)."""
    aci = aci_rede = vm = 0.0
    for amb in Path(pasta).glob("resultados_*/ambiente*.txt"):
        txt = amb.read_text(encoding="utf-8", errors="replace")
        m = re.search(r"duracao_s:\s*(\d+)", txt)
        e = re.search(r"etiqueta:\s*(\S+)", txt)
        if not (m and e):
            continue
        h, tag = int(m[1]) / 3600, e[1]
        if tag.startswith("aci"):
            aci += h
            if "rede" in amb.parent.name:
                aci_rede += h          # o servidor também está a correr
        elif tag.startswith("vm_"):
            vm += h
    return aci + aci_rede, vm


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--regiao", default="spaincentral")
    ap.add_argument("--moeda", default="EUR")
    ap.add_argument("--aci-vcpu", type=float, default=2)
    ap.add_argument("--aci-mem", type=float, default=4)
    ap.add_argument("--aci-horas", type=float, default=1)
    ap.add_argument("--vm", default="Standard_D2s_v4")
    ap.add_argument("--disco", default="P6")
    ap.add_argument("--vm-horas", type=float, default=1)
    ap.add_argument("--de-resultados", help="pasta com resultados_* (lê as durações)")
    a = ap.parse_args()

    if a.de_resultados:
        a.aci_horas, a.vm_horas = horas_de_resultados(a.de_resultados)

    p_vcpu, p_mem = preco_aci(a.regiao, a.moeda)
    aci_h = a.aci_vcpu * p_vcpu + a.aci_mem * p_mem
    p_vm, nome_vm = preco_vm(a.regiao, a.vm, a.moeda)
    p_disco = preco_disco(a.regiao, a.disco, a.moeda)
    vm_h = p_vm + p_disco

    m = a.moeda
    print(f"Região: {a.regiao}   moeda: {m}   (Azure Retail Prices API, preços de lista)\n")
    print(f"ACI  {a.aci_vcpu:g} vCPU x {p_vcpu:.6f} + {a.aci_mem:g} GB x {p_mem:.6f}  = {aci_h:.4f} {m}/h")
    print(f"     {a.aci_horas:.2f} h  ->  {aci_h * a.aci_horas:.4f} {m}")
    print(f"VM   {a.vm} ({nome_vm}) {p_vm:.4f} + disco {a.disco} {p_disco:.4f} = {vm_h:.4f} {m}/h")
    print(f"     {a.vm_horas:.2f} h  ->  {vm_h * a.vm_horas:.4f} {m}")
    print(f"\nTotal estimado: {aci_h * a.aci_horas + vm_h * a.vm_horas:.4f} {m}")
    print(f"Por mês (24x7): ACI {aci_h * HORAS_MES:.2f} {m}   VM {vm_h * HORAS_MES:.2f} {m}")


if __name__ == "__main__":
    main()
