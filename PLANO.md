# Plano do 2.º Projeto Laboratorial — Containers Docker em local e na cloud

**Virtualização e Centros de Dados** · Departamento de Informática · Universidade da Beira Interior

**Autores:** Henrique Laia (M16491) · Alexandre Santos (M16740) · Daniel Basílio (E11929)

**Tema:** instalação, configuração, utilização e análise de desempenho de containers Docker em ambiente local e na cloud, com comparação com as máquinas virtuais do 1.º projeto ([vcd-hyperv-vs-vmware](https://github.com/henriquelaia/vcd-hyperv-vs-vmware)).

---

## 0. Ponto de situação (11/12/2026)

**Feito**

- Repositório, imagem `henriquelaia/vcd-bench:1.0` publicada no Docker Hub (pública, *digest* na Fase 2) e usada por omissão em todos os scripts.
- Portátil do 1.º projeto: `docker_desktop` (CPU, memória, disco, rede TCP e UDP, 25/11) e `nativo_live` + `docker_live` na *live* USB (CPU e memória, 1/12).
- Ryzen, Docker Desktop (10–11/12): disco (`ryzen_volume`, `ryzen_camada`, `ryzen_bind` e o controlo `ryzen_volume2`) e rede (`ryzen_bridge`, `ryzen_host`, `ryzen_anfitriao`, `ryzen_lan`, TCP e UDP), N = 10, todas as corridas completas. Antes das medições atualizou-se o WSL (2.4.13 → 3.0.5, kernel 6.18.58) e o Docker Desktop (4.99.0 → 4.102.0, Engine 29.10.1), para cumprir a "última versão" do enunciado.
- Análise: `parse_resultados.py` com mediana, IC95 do Δ% e teste t de Welch; `tabela_overhead.py` junta as comparações numa só tabela (`resultados/csv/overhead/`); CSV do portátil e das configurações Docker em `resultados/csv/`.
- Relatório: Configuração Experimental e Resultados — Configurações Docker redigidos em `relatorio/relatorio_vcd2.tex` (compila; o resto é esqueleto).
- Scripts revistos a 9/12: rede face ao nativo no `docker_nativo.sh`, controlo A-B-A do disco no `azure_vm.sh`, registo do turbo e do estado do anfitrião. **Ainda não foram corridos** numa máquina Linux real nem na Azure: a primeira corrida de cada um serve também de teste.

**Por fazer, por pessoa**

| Quem | O quê | Onde | Comandos |
|---|---|---|---|
| Henrique | `nativo_ryzen`, `docker_ryzen`, `docker_ryzen_bridge`, `docker_ryzen_host` | Ryzen, *live* USB | `COMANDOS.md` §5.3 |
| Alexandre | **atualizar primeiro o Docker Desktop e o WSL** (`wsl --update`); depois `anfitriao_dez` e `docker_desktop_2cpu`; opcionalmente a rede na *live* USB | portátil i5-9300H | `COMANDOS.md` §3.4 e §4 |
| Daniel | conta Azure for Students; `aci`; `vm_nativo` → `vm_docker` → `vm_nativo2`; custos; apagar o grupo de recursos | Azure | `COMANDOS.md` §6–8 |
| Todos | secções do relatório de cada um (Secção 3.3), CSV dos cenários que faltam e gráficos | — | `COMANDOS.md` §9 |

Por confirmar: prazo de entrega e se há apresentação ou demonstração ao vivo (Fase 0).

**O que os dados já mostram** (portátil, N = 10; "n. s." = diferença não significativa a 5 %)

| Comparação | Resultado | CSV |
|---|---|---|
| Docker CE face ao nativo, em Linux (`docker_live` / `nativo_live`) | CPU e memória iguais ao nativo: todas as diferenças abaixo de 1,2 % ou n. s. | `cpu_mem_live` |
| Docker Desktop face ao Hyper-V, CPU | 1 *thread* −3,3 %; 2 *threads* −3,5 % n. s. | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, memória | sequencial 1 KiB e leitura 1 MiB n. s.; escrita 1 MiB −13 %; leitura aleatória 256 MiB −38 % | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, disco | aleatório 4 KiB QD1 −15 % a −26 %; misto QD32 −64 %; escrita sequencial −31 %; leitura sequencial **+26 %** | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, rede até ao anfitrião | TCP −88 % a −98 % (129–423 Mbit/s contra 3,5–6,2 Gbit/s); ping 1,32 ms contra 0,46 ms; UDP a 1 Gbit/s com 39 % de perdas | `rede_portatil_virt` |
| Ryzen: camada de escrita face ao volume | sem diferença mensurável: as variações (−19 % a +17 %) ficam dentro das do controlo `ryzen_volume2` (até 20 % em dois testes) | `disco_config` |
| Ryzen: *bind mount* NTFS (9P) face ao volume | −31 % (leitura aleatória QD1) a −95 % (misto QD32); o 9P não escala com a fila (2 794 → 4 290 IOPS de QD1 para QD32, contra 7 371 → 80 093 no volume) | `disco_config` |
| Ryzen: rede `host` face à *bridge*, entre containers | TCP +2 % a +6 %; ping 0,047 ms contra 0,072 ms; UDP a 1 Gbit/s: a *bridge* só envia 496 Mbit/s | `rede_config` |
| Ryzen: container → Windows (`host.docker.internal` e IP da rede local) | 1,07 Gbit/s no envio e 0,19 Gbit/s na receção, contra 17 Gbit/s entre containers; ping 0,74 ms e 1,10 ms; os dois percursos dão o mesmo débito | `rede_config` |

Leitura a confirmar com as corridas em falta:

- O container em si não custa nada mensurável em CPU e memória. O que se perde no Docker Desktop vem da VM do WSL2 e não do container; o `docker_desktop_2cpu` verifica se a diferença de recursos dessa VM (8 vCPU / 7,7 GB contra 2 vCPU / 4 GB das VMs) explica parte do resultado.
- A rede para `host.docker.internal` passa pela ligação em espaço de utilizador do Docker Desktop e não mede a rede de containers. **Confirmado no Ryzen**: entre containers o TCP é 16 a 90 vezes mais rápido do que até ao Windows, e a assimetria envio/receção repete-se nas duas máquinas. Falta o `docker_ryzen_*` para ter a rede de containers face ao nativo.
- As corridas do Ryzen são de uma só sessão e o controlo do volume varia até 20 % entre o início e o fim: no disco só se tiram conclusões de diferenças acima disso (o *bind* passa, a camada não).
- As VMs foram medidas a 22–24/10 e o Docker a 25/11, com versões diferentes do Windows. O `anfitriao_dez` diz se a referência de outubro ainda é válida.
- `mem_1k_seq_w` tem CV de 19 % no nativo: não tirar conclusões desse teste.

---

## 1. O que o enunciado pede (e onde é cumprido)

| # | Requisito do enunciado | Como é cumprido | Fase |
|---|---|---|---|
| R1 | Instalar e configurar a última versão do Docker | Docker Desktop (WSL2) no portátil; Docker CE no Ubuntu nativo; Docker Engine numa VM Azure | 1, 3, 5 |
| R2 | Desempenho de um container **local** (CPU, memória, disco, rede) | `bench.sh`, `rede.sh` e `rede_udp.sh` na imagem `vcd-bench` | 3, 4 |
| R3 | Desempenho de um container **remoto na cloud** | Azure Container Instances (ACI) e VM Azure com Docker Engine | 5 |
| R4 | Imagem do Docker Hub ou imagem própria publicada | imagem própria `vcd-bench` (`docker/Dockerfile`), publicada no Docker Hub | 2 |
| R5 | Identificar os custos de cada configuração | `scripts/cloud/custos_azure.py` (preços oficiais da API Azure Retail Prices) + Cost Management | 5 |
| R6 | Comparar com o 1.º projeto (containers vs. VMs) | mesmos testes, mesmas versões, mesmos recursos; *overhead* face ao nativo | 6 |
| R7 | Comparar configurações Docker entre si | disco (volume / camada / *bind mount*), rede (anfitrião / *bridge* / *host*), local vs. cloud | 4, 6 |
| R8 | Relatório IEEE conferência, ~8 páginas | `relatorio/` | 7 |

---

## 2. Princípio metodológico

1. **Os mesmos testes do 1.º projeto**, sem mudar parâmetros: sysbench (CPU e memória), fio (6 perfis de disco), iperf3 TCP/UDP e ping; aquecimento descartado e **N = 10** repetições; média, desvio, IC95 e CV.
2. **As mesmas versões das ferramentas**: a imagem usa `ubuntu:26.04` (Ubuntu 26.04.1), tal como os convidados das VMs: sysbench 1.0.20, fio 3.41, iperf3 3.20 (verificado).
3. **Os mesmos recursos**: o container é limitado a **2 CPUs em núcleos físicos diferentes** (`--cpuset-cpus`) e **4 GB sem swap** (`--memory=4g --memory-swap=4g`), como as VMs (2 vCPU sem SMT, 4096 MB).
4. **Comparar *overhead* (%), não valores absolutos, entre máquinas diferentes.** Cada ambiente é comparado com o sistema **nativo da mesma máquina**. Assim, "VM perde X% face ao nativo" (1.º projeto) compara-se com "container perde Y% face ao nativo" (este projeto), mesmo que o hardware mude.

---

## 3. O que TEM de ser feito no portátil do 1.º projeto e o que pode ser feito noutro PC

O 1.º projeto correu num **portátil Intel Core i5-9300H (4C/8T), 16 GB DDR4-2666, NVMe Samsung PM981, Windows 11 Home 25H2**. É aí que estão as VMs e a referência nativa.

### 3.1 No portátil i5-9300H (obrigatório para a comparação direta com as VMs)

Só nesta máquina os números do Docker ficam **lado a lado, em valor absoluto**, com os do Hyper-V, do VMware e do nativo.

| Cenário (etiqueta) | O quê | Porquê tem de ser lá | Duração |
|---|---|---|---|
| `docker_desktop` | `bench.sh` (CPU, memória, disco) no Docker Desktop (WSL2), disco num volume | compara diretamente com `hyperv` e `vmware`; o WSL2 corre sobre o mesmo hipervisor do modo Hyper-V | ~40 min |
| `docker_desktop` (rede) | `rede.sh` e `rede_udp.sh` do container para o `iperf3 -s` no Windows | o mesmo percurso convidado → anfitrião das VMs | ~16 min |
| `nativo_live` + `docker_live` | Ubuntu 26.04.1 em *live* USB, turbo desligado (2,4 GHz): CPU e memória **nativo e em Docker CE na mesma sessão** | é o número mais limpo do trabalho: custo do container face ao nativo, no mesmo hardware e à mesma frequência que a referência do 1.º projeto | ~50 min |
| configuração | `info_host.ps1`, `docker version`, `docker info`, `wsl --version` | documentar o ambiente da Secção "Configuração Experimental" | 5 min |

**Condições a repetir exatamente como no 1.º projeto:** plano "Elevado desempenho", ligado à corrente, 10 minutos de espera após o arranque, aplicações fechadas, OneDrive e Windows Update em pausa, pasta do WSL excluída do Defender e **hipervisor ligado** (`bcdedit /set hypervisorlaunchtype auto`; o WSL2 precisa dele). Desligar as atualizações automáticas do Docker Desktop durante os testes.

**Total no portátil:** uma tarde (≈ 3–4 h, incluindo preparação).

### 3.2 Em qualquer PC (por exemplo, o Ryzen 7 3800X / 32 GB)

| Tarefa | Notas |
|---|---|
| Repositório, `Dockerfile`, construção e teste rápido da imagem | já feito e testado no Ryzen |
| Publicar a imagem no Docker Hub (R4) | feito a 9/12/2026: `henriquelaia/vcd-bench:1.0` |
| **Toda a parte de cloud** (R3, R5) | o PC é só a consola; também dá pelo Azure Cloud Shell no browser |
| Comparação entre configurações Docker (R7): disco em volume vs. camada do container vs. *bind mount* do Windows; rede para o anfitrião vs. *bridge* entre containers vs. `--network host` | são comparações **relativas, dentro da mesma máquina**; etiquetas com o prefixo `ryzen_` |
| Custo do container face ao nativo no Ryzen, com *live* USB e turbo desligado (`nativo_ryzen`, `docker_ryzen`, `docker_ryzen_bridge`, `docker_ryzen_host`) | única medição que isola o container em **rede** (e em disco, com um disco real); segunda máquina para CPU e memória (só em %) |
| Tratamento estatístico, gráficos, custos e relatório | `parse_resultados.py` |

**Regra de ouro:** nunca pôr no mesmo gráfico valores absolutos do Ryzen e do portátil. Do Ryzen só entram comparações internas (Δ%) ou o *overhead* face ao nativo do próprio Ryzen.

### 3.3 Divisão do trabalho no grupo

| | Henrique Laia | Alexandre Santos | Daniel Basílio |
|---|---|---|---|
| **Máquina** | Ryzen 7 3800X | portátil i5-9300H (1.º projeto) | qualquer PC (consola da Azure) |
| **Experiências** | Docker Hub (publicar a imagem e registar o *digest*); configurações Docker `ryzen_*` (disco: volume, camada, *bind*; rede: anfitrião, *bridge*, *host*) — `COMANDOS.md` §5 | `docker_desktop` (CPU, memória, disco, rede) e `nativo_live` + `docker_live` na *live* USB — `COMANDOS.md` §3–4 | conta Azure for Students; ACI (`aci`) e VM com Docker (`vm_nativo`, `vm_docker`); custos — `COMANDOS.md` §6–8 |
| **Análise** | estatística de todos os cenários (`parse_resultados.py`), gráficos e tabelas finais | comparação containers vs. VMs do 1.º projeto (`resultados/projeto1/`) | comparação local vs. cloud; custo por hora e por corrida |
| **Relatório** | Configuração Experimental; Resultados — Configurações Docker; integração final do LaTeX | Arquitetura dos Ambientes; Resultados — CPU, memória, disco e rede locais; Containers vs. VMs | Background e Trabalho Relacionado; Resultados — Local vs. cloud e custos; Limitações |
| **Em conjunto** | Abstract, Introdução e Conclusões; revisão cruzada (cada um revê as secções de outro) | | |

Entregas intermédias: cada membro põe os resultados brutos em `resultados/brutos/` e a configuração em `resultados/configuracao/` (commit ou zip) logo que termina as experiências, para a análise não ficar à espera.

---

## 4. Matriz de cenários

| Etiqueta | Máquina | Ambiente | CPU/Mem | Disco | Rede | Referência |
|---|---|---|---|---|---|---|
| `hyperv`, `vmware`, `nativo_semturbo`, `anfitriao` | portátil | 1.º projeto (já medidos) | ✔ | ✔ | ✔ | — |
| `docker_desktop` | portátil | Docker Desktop / WSL2 | ✔ | ✔ volume | ✔ → Windows | `nativo_semturbo`, `anfitriao` |
| `docker_desktop_2cpu` | portátil | Docker Desktop com a VM do WSL2 limitada a 2 CPUs / 4 GB | ✔ | ✔ volume | ✔ → Windows | `hyperv` |
| `anfitriao_dez` | portátil | Windows atual (controlo da referência de outubro) | — | ✔ | ✔ *loopback* | `anfitriao` |
| `nativo_live`, `docker_live` | portátil | Ubuntu *live* USB / Docker CE | ✔ | — | (opcional) | `nativo_live` |
| `ryzen_volume`, `ryzen_camada`, `ryzen_bind`, `ryzen_volume2` (controlo) | Ryzen | Docker Desktop | — | ✔ | — | `ryzen_volume` |
| `ryzen_bridge`, `ryzen_host`, `ryzen_anfitriao`, `ryzen_lan` | Ryzen | Docker Desktop | — | — | ✔ | `ryzen_bridge` |
| `nativo_ryzen`, `docker_ryzen`, `docker_ryzen_bridge`, `docker_ryzen_host` | Ryzen | Ubuntu *live* USB / Docker CE | ✔ | (com disco real) | ✔ *loopback*, *bridge*, *host* | `nativo_ryzen` |
| `aci` | Azure | Container Instances, 2 vCPU / 4 GB | ✔ | ✔ camada | ✔ ACI → ACI (VNet) | — (produto diferente) |
| `vm_nativo`, `vm_docker`, `vm_nativo2` | Azure | VM D2s_v5 (2 vCPU, não *burstable*) com Docker Engine; `vm_nativo2` é o controlo do disco | ✔ | ✔ | ✔ → servidor ACI | `vm_nativo` |

**O que cada grupo de cenários responde** (revisão de 9/12/2026):
- *Quanto custa um container?* → `docker_live` e `docker_ryzen*` face ao nativo, em Linux, na mesma sessão. É a única comparação que isola o container.
- *Docker no Windows face a uma VM?* → `docker_desktop` (e `docker_desktop_2cpu`) face a `hyperv` e `vmware`. O Docker Desktop é um container **dentro de uma VM** (WSL2 sobre Hyper-V): mede-se a pilha toda.
- *Que configuração Docker escolher?* → `ryzen_*`, só em Δ% dentro do Ryzen.
- *E na cloud?* → `vm_docker` face a `vm_nativo`; `aci` descrito em valor absoluto e em custo.

As regras para ler os CSV e escrever os resultados estão no `COMANDOS.md`, §9.1.

---

## 5. Fases e lista de verificação

**Fase 0 — Organização**
- [x] Criar repositório no GitHub e partilhar
- [ ] Confirmar o prazo de entrega
- [ ] Ativar **Azure for Students** (conta UBI) e confirmar as regiões permitidas
- [x] Criar conta no Docker Hub
- [ ] Confirmar com o professor se há apresentação ou demonstração ao vivo e em que máquina (o Ryzen é um *desktop* e não vai à apresentação)

**Fase 1 — Instalação (R1)**
- [x] Ryzen: WSL 3.0.5 e Docker Desktop 4.102.0 (Engine 29.10.1), atualizados a 10/12/2026
- [ ] Atualizar o Docker Desktop para a versão mais recente no portátil antes das corridas que faltam; registar a versão (as corridas de 25/11 usaram a 4.100.1)
- [ ] `docker run hello-world`; documentar o WSL2 (`wsl --version`)

**Fase 2 — Imagem (R4)**
- [x] `docker/Dockerfile` e scripts em `scripts/container/`
- [x] Teste rápido local (N=1)
- [x] A construção falha se as versões das ferramentas não forem as do 1.º projeto (9/12/2026)
- [x] Imagem publicada no Docker Hub: `henriquelaia/vcd-bench:1.0`, *digest* `sha256:45bd72a6bfcb97fce8f5adff252957fee30daedc2c70478c28a044cb5413d28f` (9/12/2026). As corridas de 25/11 e 1/12 usaram imagens construídas em cada máquina a partir do mesmo `Dockerfile` (versões das ferramentas iguais, *digests* diferentes): dizê-lo no relatório. A partir daqui, todos usam a imagem publicada.

**Fase 3 — Portátil (Secção 3.1)**
- [x] `docker_desktop`: bench + rede + UDP (25/11/2026)
- [x] `nativo_live` + `docker_live` no *live* USB, turbo desligado (1/12/2026; dados do Docker em `tmpfs`, ver `COMANDOS.md` §4)
- [x] Copiar resultados para `resultados/brutos/` (CSV em `resultados/csv/cpu_mem_portatil`, `disco_portatil`, `rede_portatil`, `cpu_mem_live`)

- [ ] Controlo: `anfitriao_dez` (fio e *loopback* no Windows atual) e `info_host.ps1` como Administrador (`COMANDOS.md` §3.4)
- [ ] `docker_desktop_2cpu`: VM do WSL2 limitada a 2 CPUs / 4 GB (`COMANDOS.md` §3.4)
- [ ] (opcional) rede no *live* USB: `SEM_BENCH=1` (`COMANDOS.md` §4)

**Fase 4 — Configurações Docker e custo do container no Ryzen (Secção 3.2)**
- [x] `info_host.ps1` como Administrador; plano "Elevado desempenho" (10/12/2026)
- [x] disco: volume / camada / *bind* e controlo `ryzen_volume2` (10/12/2026; o *bind* aceita O_DIRECT, por isso o par com cache não foi preciso)
- [x] rede: *bridge* / *host* / anfitrião / IP da rede local, TCP e UDP (11/12/2026)
- [ ] *live* USB: `nativo_ryzen`, `docker_ryzen`, `docker_ryzen_bridge`, `docker_ryzen_host` (`COMANDOS.md` §5.3)

**Fase 5 — Cloud (R3, R5)**
- [ ] ACI: `bench` e rede (servidor + cliente na mesma VNet)
- [ ] VM D2s_v5: nativo, Docker Engine e controlo do disco (`vm_nativo2`); rede até ao servidor ACI
- [ ] Anotar a hora de criação e de eliminação da VM e do servidor ACI; custo de lista e custo real (*Cost Management*)
- [ ] **Apagar o grupo de recursos no fim** (`az group delete`)

**Fase 6 — Análise (R6, R7)**
- [x] `parse_resultados.py` com mediana, IC95 do Δ%, teste t de Welch e coluna `significativo` (9/12/2026)
- [x] CSV do portátil regenerados; ambientes virtualizados entre si em `*_portatil_virt` (9/12/2026)
- [x] CSV das configurações Docker: `disco_config` e `rede_config` (11/12/2026)
- [ ] CSV do nativo no Ryzen e da cloud
- [x] Tabela de *overhead* (`tabela_overhead.py` → `resultados/csv/overhead/`), só com diferenças significativas; falta juntar-lhe o Docker CE no Ryzen e a VM na cloud
- [ ] Gráficos (valores absolutos com IC95 na rede; Δ% com IC95 no resto)

**Fase 7 — Relatório (R8)**: ver Secção 7.

---

## 6. Riscos e cuidados

| Risco | Cuidado |
|---|---|
| A subscrição de estudante só permite algumas regiões ou famílias de VM | testar `az vm list-skus -l <região>` antes; escolher região europeia permitida |
| VMs da série B são *burstable* (créditos de CPU) e falseiam os testes | usar D2s_v5 (ou D2as_v5) |
| ACI não permite limpar a cache nem escolher o processador | `direct=1` no fio; registar `lscpu`; repetir em horas diferentes |
| ICMP pode estar bloqueado na cloud | `rede.sh` continua só com TCP e regista o facto |
| Limites de *pull* anónimo do Docker Hub na cloud | passar credenciais do Docker Hub ao ACI se necessário |
| Custos esquecidos a correr | apagar o grupo de recursos no fim de cada sessão; alertas de orçamento |
| Docker Desktop atualiza a meio dos testes | desligar atualizações automáticas; registar a versão em cada pasta |
| Fins de linha CRLF partem os scripts *bash* | `.gitattributes` força LF nos `.sh` |
| As máquinas de teste (Ryzen *desktop*, portátil) não estão disponíveis na apresentação nem depois | resultados brutos e configuração no Git logo após cada sessão (`COMANDOS.md` §5.4); se houver demonstração, `docker pull` da imagem publicada e teste rápido (`COMANDOS.md` §2) num portátil qualquer ou na Azure |

---

## 7. Estrutura do relatório (IEEE conferência, ~8 páginas)

| Secção | Conteúdo | Páginas |
|---|---|---|
| Título e autores | < 8 palavras, ex.: "Containers vs. Máquinas Virtuais: Local e Cloud" | — |
| Abstract | objetivo, resultados principais, contribuição (50–100 palavras) | — |
| I. Introdução | motivação, objetivos, contribuições | 1 |
| II. Background e trabalho relacionado | containers (namespaces, cgroups, overlayfs), Docker Desktop/WSL2, ACI, Louro (2018) e outros estudos | 1–2 |
| III. Arquitetura | diagrama das pilhas: VM Tipo 1/Tipo 2, Docker Desktop (WSL2 sobre Hyper-V), Docker CE nativo, ACI, VM cloud | 1 |
| IV. Configuração experimental | máquinas, versões, limites de recursos, imagem, benchmarks, procedimento, custos | 1–2 |
| V. Resultados | CPU, memória, disco, rede; *overhead* vs. nativo; comparação com o 1.º projeto; configurações Docker; custo/desempenho | 1–2 |
| VI. Conclusões e referências | conclusões, limitações, trabalho futuro | última |

---

## 8. Estrutura do repositório

| Caminho | Conteúdo |
|---|---|
| `PLANO.md` | este documento |
| `docker/Dockerfile` | imagem `vcd-bench` |
| `scripts/container/` | `bench.sh`, `rede.sh`, `rede_udp.sh`, `ajuda.sh` (dentro da imagem) |
| `scripts/windows/` | execução local no Docker Desktop e servidor de rede |
| `scripts/linux/` | Docker CE e referência nativa em *live* USB |
| `scripts/cloud/` | Azure Container Instances, VM com Docker Engine, custos |
| `scripts/analise/` | `parse_resultados.py`, `tabela_overhead.py` |
| `COMANDOS.md` | todos os comandos, passo a passo |
| `resultados/` | `brutos/`, `csv/`, `configuracao/`, `projeto1/` |
| `relatorio/` | fonte e PDF do relatório |
