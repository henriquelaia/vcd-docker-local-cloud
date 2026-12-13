# Plano do 2.º Projeto Laboratorial — Containers Docker em local e na cloud

**Virtualização e Centros de Dados** · Departamento de Informática · Universidade da Beira Interior

**Autores:** Henrique Laia (M16491) · Alexandre Santos (M16740) · Daniel Basílio (E11929)

**Tema:** instalação, configuração, utilização e análise de desempenho de containers Docker em ambiente local e na cloud, com comparação com as máquinas virtuais do 1.º projeto ([vcd-hyperv-vs-vmware](https://github.com/henriquelaia/vcd-hyperv-vs-vmware)).

---

## 0. Ponto de situação (11/12/2026)

**Feito**

- Repositório, imagem `henriquelaia/vcd-bench:1.0` publicada no Docker Hub (pública, *digest* na Fase 2) e usada por omissão em todos os scripts.
- Portátil do 1.º projeto: `docker_desktop` (CPU, memória, disco, rede TCP e UDP, 25/11) e `nativo_live` + `docker_live` na *live* USB (CPU e memória, 1/12).
- Análise: `parse_resultados.py` com mediana, IC95 do Δ% e teste t de Welch; `tabela_overhead.py` junta as comparações numa só tabela (`resultados/csv/overhead/`); CSV do portátil em `resultados/csv/`.
- Relatório: Configuração Experimental redigida em `relatorio/relatorio_vcd2.tex` (compila; o resto é esqueleto). A subsecção Resultados — Configurações Docker espera pelos dados do portátil.
- Scripts revistos a 9/12: rede face ao nativo no `docker_nativo.sh`, controlo A-B-A do disco no `azure_vm.sh`, registo do turbo e do estado do anfitrião. A parte de rede do `docker_nativo.sh` e os scripts da Azure **ainda não foram corridos** numa máquina Linux real nem na Azure: a primeira corrida de cada um serve também de teste.

**Alteração de 11/12/2026: todas as medições com Docker passam para o portátil do 1.º projeto.** Por indicação do docente, o que é medido em local tem de ser medido na máquina usada no 1.º projeto. As configurações Docker (disco e rede) tinham sido medidas a 10–11/12 noutro PC (Ryzen 7 3800X, etiquetas `ryzen_*`): esses resultados, os CSV e o texto do relatório que os usava foram retirados (ficam no histórico do Git, até ao commit `a4952e5`) e as corridas repetem-se no portátil com as etiquetas `cfg_*`. As corridas previstas para a *live* USB do Ryzen deixam de existir: a rede de containers face ao nativo mede-se na *live* USB do portátil.

**Sessão `cfg_*` no portátil (11/12/2026, Alexandre): desvios ao procedimento**

- Docker Desktop 4.102.0 (Engine 29.10.1), WSL 3.0.5, *Enable host networking* ligado, atualizações automáticas desligadas, sem `.wslconfig`; `info_host.ps1` como Administrador (`info_host_RUIVO_20261211_1536.txt`).
- **`cfg_host` UDP pelo IP da VM do WSL2 (`192.168.65.3`) em vez de `127.0.0.1`.** Com o *host networking* do Docker Desktop, o UDP para `127.0.0.1` não arranca em nenhuma porta (`iperf3: error - unable to read from stream socket: Resource temporarily unavailable`); o TCP para `127.0.0.1` funciona. A primeira corrida (17:42) falhou na verificação de ligação, sem dados, e foi apagada. Para o IP da própria VM o tráfego continua local (no Linux, um IP local é entregue pelo *loopback*), por isso o percurso é o mesmo do TCP. O `cfg_host` TCP foi medido para `127.0.0.1`, como no `COMANDOS.md`.
- Durante as corridas, um script fechou as aplicações que se abriam (Discord, Steam, Spotify, Teams, OneDrive, EA, Chrome, Xbox); o NVIDIA Share e o WidgetService são relançados pelo Windows e ficaram abertos.

**Controlos da §3.4 no portátil (12/12/2026, Alexandre)**

- `docker_desktop_2cpu` (11:55–12:52): `.wslconfig` com `processors=2` e `memory=4GB`, reinício, `docker info` com 2 CPUs e 4 109 369 344 bytes; bench, rede e rede UDP com `-Memoria 3g` (o script usa os CPUs 0,1 e avisa que não são núcleos diferentes, como previsto); servidor `iperf3 -s` do Windows arrancado sem Administrador (as regras `VCD-*` da firewall já existiam de 11/12). `info_host_RUIVO_20261212_1151.txt` como Administrador, com o `.wslconfig`. No fim o `.wslconfig` foi apagado.
- `anfitriao_dez` (14:37–15:10): **hipervisor desligado** (`bcdedit /set hypervisorlaunchtype off` e reinício; `hipervisor presente: False`), como a referência `anfitriao` de outubro, que foi medida no modo VMware; `7_fio_anfitriao.ps1` e `9_rede_loopback.ps1` do 1.º projeto (`C:\vcd\vcd-hyperv-vs-vmware\scripts\windows`) com `-Tag anfitriao_dez` e os parâmetros de origem (fio 3.41, iperf3 3.22). Primeira leitura: leitura aleatória 4k −14 %, leitura sequencial 1M +15 %, TCP em *loopback* −8 % a −14 % face a outubro, ou seja, a referência mudou.
- Durante as corridas foram fechadas as aplicações em segundo plano (Discord, Steam, Spotify, EA, OneDrive, SuperTux, OMEN Light Studio); o NVIDIA Share e o WidgetService são relançados pelo Windows e ficaram abertos, e dois processos da HP OMEN com privilégios de sistema não puderam ser fechados.

**Rede na *live* USB do portátil (12/12/2026, Alexandre)**

- Só a rede (`SEM_BENCH=1`), com início às 16:53: `nativo_live`, `docker_live_bridge` e `docker_live_host`, em TCP, ping e UDP. Ubuntu 26.04.1, kernel 7.0.0-30, Docker CE 29.1.3, turbo desligado (`info_nativo_live_20261212_1652.txt`). O disco não foi medido nesta sessão. Confirmado pelo Alexandre: testes presos aos processadores 0 e 1 (núcleos físicos 0 e 1), `MAXMHZ` 2400, perfil de energia `performance`, *storage driver* `overlayfs` com os dados do Docker em `tmpfs` (§4), e as 6 pastas completas (41 ficheiros TCP e 31 UDP cada).

**Repetição de 12/12/2026 (Alexandre): disco `cfg_*` e `docker_desktop_2cpu`, por interferência do Windows Update**

- Motivo: o registo do sistema mostra o Windows Update a descarregar e instalar atualizações durante o `cfg_volume` de 11/12 (15:46–16:04) e durante o bench do `docker_desktop_2cpu` de 12/12 (11:55–12:07). No `docker_desktop_2cpu` duas repetições de CPU caíram para 294 e 349 eventos/s contra ~540 nas outras (CV 19 %); no disco o `cfg_volume` ficou ~30 % abaixo do controlo `cfg_volume2` (CV até 23 %). As pastas antigas (`resultados_cfg_{volume,camada,bind,volume2}_20261211_*` e `resultados_docker_desktop_2cpu_20261212_1155`) foram apagadas e substituídas; a rede `docker_desktop_2cpu` de 12/12 não coincidiu com as atualizações e mantém-se.
- Nova sessão a 12/12, 22:03–00:30, com o **Windows Update em pausa** (até 19/12), as 4 corridas de disco seguidas e depois o `docker_desktop_2cpu`. Uma primeira tentativa (18:07) foi interrompida pela suspensão do portátil (tampa fechada às 18:42) e apagada. A sessão das 22:03 começou depois de o portátil sair da suspensão, e não de um arranque limpo; o script impediu a suspensão automática durante as corridas. Para o `docker_desktop_2cpu`, a VM do WSL2 foi reiniciada com `wsl --shutdown` e o Docker Desktop (como no `COMANDOS.md` §3.4), com 10 min de espera antes do bench.
- Resultado: no disco o volume no início e no fim da sessão difere agora no máximo ~11 % (CV abaixo de 5 % na maioria dos testes).

**Estado a 13/12/2026:** tudo o que é medido no portátil está feito (o disco `cfg_*` e o bench `docker_desktop_2cpu` na repetição de 12/12 à noite) e os CSV (`disco_config`, `rede_config`, `rede_live`, `controlo_anfitriao`, `controlo_2cpu`), a tabela de *overhead* e as figuras estão gerados. A cloud também está medida (ACI a 11/12 e VM `Standard_D2s_v4` a 13/12, as duas em `spaincentral`), com o CSV `cloud` e a figura feitos. O que resta é a escrita do relatório.

**Cloud (Daniel, 13/12/2026): sessões, custos e limpeza**

- Sessões (UTC): 11/12, cerca das 18:30 às 20:31 (ACI); 12/12 às 23:46 até 13/12 às 02:50 (servidor ACI e VM). O grupo de recursos `vcd2-rg` foi apagado a 13/12 às 02:50:53 UTC; o `az group list` só mostra o `NetworkWatcherRG`, criado automaticamente e sem custo.
- Preços de lista em `spaincentral`: ACI (2 vCPU, 4 GB) 0,1038 €/h; VM `Standard_D2s_v4` com disco P6 0,1115 €/h. Estimado com 5,0 h de ACI e 3,0 h de VM: 0,52 € + 0,33 € = 0,85 €. Só os testes: 0,12 € (ACI) e 0,25 € (VM).
- Custo real (*Cost Management*, 13/12): 0,85 € no total (Container Instances 0,52 €, Virtual Machines 0,31 €, rede virtual 0,02 €). Os 0,23 € registados antes eram só da sessão de 11/12.
- *Digest* da imagem confirmado na VM (`sha256:45bd72a6…`); o ACI foi criado pela *tag* e não regista o *digest*.
- No disco da VM, a escrita aleatória e a mistura de 4 KiB com Q=1 têm coeficientes de variação de 57 % a 69 % e o controlo `vm_nativo2` cai 47 % na mistura; a leitura aleatória de 4 KiB com Q=1 é estável (cerca de 1 %).


**Por fazer, por pessoa**

| Quem | O quê | Onde | Comandos |
|---|---|---|---|
| Alexandre | medições do portátil concluídas a 12/12 (`cfg_*`, `anfitriao_dez`, `docker_desktop_2cpu`, rede na *live* USB) | portátil i5-9300H | `COMANDOS.md` §5, §3.4 e §4 |
| Henrique | secções dele escritas (Configuração Experimental, Configurações Docker, a parte dele das Limitações); CSV e figuras feitos; texto do Alexandre e do Daniel integrado a 13/12; bibliografia pela ordem de citação; falta a integração final quando chegar o texto abaixo | qualquer PC | `COMANDOS.md` §9 |
| Daniel | medições da cloud concluídas a 13/12; custos de lista e reais entregues e grupo de recursos apagado (nota acima) | Azure | `COMANDOS.md` §6–8 |
| Alexandre | feito a 13/12: Introdução; limitações da comparação com as máquinas virtuais; secções dele encurtadas (o relatório fica com ~7,2 páginas com a Introdução); caixas da instalação confirmadas e marcadas; secções do Daniel revistas. Falta: perguntar ao docente o prazo e se há apresentação | — | Secção 3.3 |
| Daniel | Background e Trabalho Relacionado, Local vs. cloud e custos e a parte dele das Limitações entregues e integrados a 13/12; falta: confirmar o parágrafo e as linhas da cloud na Configuração Experimental; Abstract e Conclusões; encurtar o Background em cerca de meia página (repete parte da Arquitetura dos Ambientes); citar Louro (2018) no Trabalho relacionado ou retirar a referência; rever as secções do Alexandre | — | Secção 3.3 |
| Todos | leitura final do PDF antes da entrega | — | Secção 3.3 |

**O repositório tem de permitir verificar e replicar tudo** (pedido do docente): quem mede segue as regras de [`resultados/README.md`](resultados/README.md) (scripts e etiquetas do `COMANDOS.md`, pasta da corrida inteira e sem alterações, configuração incluída, desvios ao procedimento registados aqui) e, depois de enviar dados novos, corre `python scripts/analise/regenerar_csv.py` e atualiza as tabelas de estado do `README.md` e do `resultados/README.md`.

Por confirmar: prazo de entrega e se há apresentação ou demonstração ao vivo (Fase 0).

**O que os dados já mostram** (portátil, N = 10; "n. s." = diferença não significativa a 5 %)

| Comparação | Resultado | CSV |
|---|---|---|
| Docker CE face ao nativo, em Linux (`docker_live` / `nativo_live`) | CPU e memória iguais ao nativo: todas as diferenças abaixo de 1,2 % ou n. s. | `cpu_mem_live` |
| Docker Desktop face ao Hyper-V, CPU | 1 *thread* −3,3 %; 2 *threads* −3,5 % n. s. | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, memória | sequencial 1 KiB e leitura 1 MiB n. s.; escrita 1 MiB −13 %; leitura aleatória 256 MiB −38 % | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, disco | aleatório 4 KiB QD1 −15 % a −26 %; misto QD32 −64 %; escrita sequencial −31 %; leitura sequencial **+26 %** | `bench_portatil_virt` |
| Docker Desktop face ao Hyper-V, rede até ao anfitrião | TCP −88 % a −98 % (129–423 Mbit/s contra 3,5–6,2 Gbit/s); ping 1,32 ms contra 0,46 ms; UDP a 1 Gbit/s com 39 % de perdas | `rede_portatil_virt` |
| Disco no Docker Desktop: camada do container face ao volume | n. s. em cinco testes; escrita aleatória 4 KiB −5,7 % (dentro da variação do controlo) | `disco_config` |
| Disco no Docker Desktop: *bind mount* do Windows (9P) face ao volume | −58 % a −92 % em cinco testes; leitura aleatória 4 KiB −15 %; QD1 → QD32 escala 1,6× (volume: 6,8×) | `disco_config` |
| Disco: controlo `cfg_volume2` face a `cfg_volume` | n. s. em quatro testes; leitura aleatória 4 KiB +6 % e misto QD32 +12 % (na sessão de 11/12, com o Windows Update a correr, eram +18 % a +41 %) | `disco_config` |
| Rede no Docker Desktop: entre containers | *bridge* 12,7 Gbit/s; *host* 15,5 Gbit/s (+22 % a +30 %); ping 0,082 e 0,052 ms | `rede_config` |
| Rede no Docker Desktop: container até ao Windows (nome e IP local) | TCP 268–290 Mbit/s no envio e 74–84 na receção (−98 % a −99 % face à *bridge*); ping 1,5–1,9 ms; UDP a 1 Gbit/s com 36–37 % de perdas | `rede_config` |
| Rede de containers face ao nativo, em Linux (*live* USB) | *bridge*: TCP −8 % a −10 % (4 ligações −19 %), ping +41 %; *host*: n. s. com uma ligação, −11 % com 4 ligações; UDP sem perdas | `rede_live` |
| Windows atual face à referência de outubro (`anfitriao_dez` / `anfitriao`) | disco 4 KiB −14 % a −25 %; escrita sequencial −20 %; leitura sequencial +15 %; TCP em *loopback* −8 % a −14 % | `controlo_anfitriao` |
| WSL2 limitado a 2 CPUs e 4 GB face ao Hyper-V (`docker_desktop_2cpu`) | CPU e memória como sem limite: 2 *threads* −3,3 % (−3,5 %), leitura aleatória 256 MiB −35 % (−38 %); disco: misto QD32 −60 % (−64 %), aleatório 4 KiB QD1 −7 % a −13 % (−15 % a −26 %, com outra versão do Docker Desktop) | `controlo_2cpu` |
| Docker Engine face ao nativo na mesma VM Azure (`vm_docker`) | CPU com 1 *thread* n. s., com 2 *threads* −9,3 %; memória n. s. em dois testes, −2,4 % e −8,0 % nos outros; disco n. s. nos seis testes; TCP no envio −61 % (−34 % com 4 ligações); receção, ping e UDP n. s. | `cloud` |
| Disco da VM Azure: controlo `vm_nativo2` face a `vm_nativo` | 4 KiB com QD1 muito irregular (CV de 57 % a 69 % nas três corridas; mistura −47 % ± 32); sequencial em 122 MiB/s em todas as corridas | `cloud` |
| ACI face à VM | não comparável: processador diferente (Xeon 8370C contra 8272CL; CPU com 1 *thread* +147 %); só em valor absoluto e em custo | `cloud` |

Leitura depois das corridas de 11 e 12/12:

- A hipótese da rede confirma-se: entre containers a rede é rápida, e o que é lento é o percurso do container até ao Windows.
- O UDP do `cfg_host` usou datagramas de 32 768 bytes (os outros percursos, 1448): os valores de UDP do *host* não se comparam com os da *bridge*.
- A variação do controlo do disco (até 12 %) é o limiar: só o *bind mount* o ultrapassa.
- A referência `anfitriao` de outubro já não descreve o Windows atual; o *overhead* de disco do `docker_desktop` face a ela está sobrestimado.

Leitura feita antes dessas corridas:

- O container em si não custa nada mensurável em CPU e memória. O que se perde no Docker Desktop vem da VM do WSL2 e não do container; o `docker_desktop_2cpu` verifica se a diferença de recursos dessa VM (8 vCPU / 7,7 GB contra 2 vCPU / 4 GB das VMs) explica parte do resultado.
- A rede para `host.docker.internal` deu 129–423 Mbit/s e deve passar pela ligação em espaço de utilizador do Docker Desktop, sem medir a rede de containers. As corridas `cfg_bridge` e `cfg_host` (entre containers) e `cfg_anfitriao` e `cfg_lan` (até ao Windows) confirmam ou não esta hipótese; a rede na *live* USB dá a rede de containers face ao nativo.
- No disco, o controlo `cfg_volume2` (o volume medido outra vez no fim da sessão) dá o ruído entre corridas: só se tiram conclusões de diferenças acima dele.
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
| R7 | Comparar configurações Docker entre si | disco (volume / camada / *bind mount*), rede (anfitrião / *bridge* / *host*), no portátil; local vs. cloud | 4, 6 |
| R8 | Relatório IEEE conferência, ~8 páginas | `relatorio/` | 7 |

---

## 2. Princípio metodológico

1. **Os mesmos testes do 1.º projeto**, sem mudar parâmetros: sysbench (CPU e memória), fio (6 perfis de disco), iperf3 TCP/UDP e ping; aquecimento descartado e **N = 10** repetições; média, desvio, IC95 e CV.
2. **As mesmas versões das ferramentas**: a imagem usa `ubuntu:26.04` (Ubuntu 26.04.1), tal como os convidados das VMs: sysbench 1.0.20, fio 3.41, iperf3 3.20 (verificado).
3. **Os mesmos recursos**: o container é limitado a **2 CPUs em núcleos físicos diferentes** (`--cpuset-cpus`) e **4 GB sem swap** (`--memory=4g --memory-swap=4g`), como as VMs (2 vCPU sem SMT, 4096 MB).
4. **Todas as medições locais na máquina do 1.º projeto.** Cada ambiente é comparado com o sistema **nativo dessa máquina**; na cloud, onde o hardware é outro, só se comparam *overheads* (%) dentro do mesmo recurso, nunca valores absolutos com os do portátil.

---

## 3. O que TEM de ser feito no portátil do 1.º projeto e o que pode ser feito noutro PC

O 1.º projeto correu num **portátil Intel Core i5-9300H (4C/8T), 16 GB DDR4-2666, NVMe Samsung PM981, Windows 11 Home 25H2**. É aí que estão as VMs e a referência nativa.

### 3.1 No portátil i5-9300H (todas as medições locais)

Só nesta máquina os números do Docker ficam **lado a lado, em valor absoluto**, com os do Hyper-V, do VMware e do nativo. Desde 11/12/2026, por indicação do docente, é também aqui que se comparam as configurações Docker entre si.

| Cenário (etiqueta) | O quê | Porquê tem de ser lá | Duração |
|---|---|---|---|
| `docker_desktop` | `bench.sh` (CPU, memória, disco) no Docker Desktop (WSL2), disco num volume | compara diretamente com `hyperv` e `vmware`; o WSL2 corre sobre o mesmo hipervisor do modo Hyper-V | ~40 min |
| `docker_desktop` (rede) | `rede.sh` e `rede_udp.sh` do container para o `iperf3 -s` no Windows | o mesmo percurso convidado → anfitrião das VMs | ~16 min |
| `nativo_live` + `docker_live` | Ubuntu 26.04.1 em *live* USB, turbo desligado (2,4 GHz): CPU e memória **nativo e em Docker CE na mesma sessão** | é o número mais limpo do trabalho: custo do container face ao nativo, no mesmo hardware e à mesma frequência que a referência do 1.º projeto | ~50 min |
| configurações Docker `cfg_*` | disco em volume, na camada do container e em *bind mount* do Windows (com o volume repetido no fim, como controlo); rede entre containers (*bridge* e `--network host`) e até ao Windows (`host.docker.internal` e IP da rede local) | requisito R7, medido na máquina das restantes medições locais | ~3 h |
| rede (e disco) na *live* USB | `docker_nativo.sh live` com `SEM_BENCH=1`: nativo em *loopback*, *bridge* e `--network host`; com um disco real, também o disco | única medição que isola o container em **rede** (e em disco) | ~50 min (+1 h com disco) |
| controlos | `anfitriao_dez` e `docker_desktop_2cpu` | validar a referência de outubro e igualar os recursos da VM do WSL2 aos das VMs | ~1 h 30 |
| configuração | `info_host.ps1`, `docker version`, `docker info`, `wsl --version` | documentar o ambiente da Secção "Configuração Experimental" | 5 min |

**Condições a repetir exatamente como no 1.º projeto:** plano "Elevado desempenho", ligado à corrente, 10 minutos de espera após o arranque, aplicações fechadas, OneDrive e Windows Update em pausa, pasta do WSL excluída do Defender e **hipervisor ligado** (`bcdedit /set hypervisorlaunchtype auto`; o WSL2 precisa dele). Desligar as atualizações automáticas do Docker Desktop durante os testes.

**Total no portátil:** todas as corridas estão feitas (25/11, 1/12, 11/12 e 12/12).

### 3.2 Em qualquer PC

| Tarefa | Notas |
|---|---|
| Repositório, `Dockerfile`, construção e teste rápido da imagem | feito |
| Publicar a imagem no Docker Hub (R4) | feito a 9/12/2026: `henriquelaia/vcd-bench:1.0` |
| **Toda a parte de cloud** (R3, R5) | o PC é só a consola; também dá pelo Azure Cloud Shell no browser |
| Tratamento estatístico, gráficos, custos e relatório | `parse_resultados.py` |

Noutro PC não se fazem medições: só desenvolvimento, testes rápidos dos scripts (`-N 1`), análise e escrita.

### 3.3 Divisão do trabalho no grupo

| | Henrique Laia | Alexandre Santos | Daniel Basílio |
|---|---|---|---|
| **Máquina** | qualquer PC (sem medições) | portátil i5-9300H (1.º projeto) | qualquer PC (consola da Azure) |
| **Experiências** | Docker Hub (publicar a imagem e registar o *digest*); scripts e comandos das configurações Docker | `docker_desktop` (CPU, memória, disco, rede), `nativo_live` + `docker_live` na *live* USB, configurações Docker `cfg_*` (disco: volume, camada, *bind*; rede: anfitrião, *bridge*, *host*) e controlos — `COMANDOS.md` §3–5 | conta Azure for Students; ACI (`aci`) e VM com Docker (`vm_nativo`, `vm_docker`); custos — `COMANDOS.md` §6–8 |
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
| `nativo_live`, `docker_live`, `docker_live_bridge`, `docker_live_host` | portátil | Ubuntu *live* USB / Docker CE | ✔ | (com disco real) | ✔ *loopback*, *bridge*, *host* | `nativo_live` |
| `cfg_volume`, `cfg_camada`, `cfg_bind`, `cfg_volume2` (controlo) | portátil | Docker Desktop | — | ✔ | — | `cfg_volume` |
| `cfg_bridge`, `cfg_host`, `cfg_anfitriao`, `cfg_lan` | portátil | Docker Desktop | — | — | ✔ | `cfg_bridge` |
| `aci` | Azure | Container Instances, 2 vCPU / 4 GB | ✔ | ✔ camada | ✔ ACI → ACI (VNet) | — (produto diferente) |
| `vm_nativo`, `vm_docker`, `vm_nativo2` | Azure | VM D2s_v4 (2 vCPU, não *burstable*; a D2s_v5 prevista não tinha quota) com Docker Engine; `vm_nativo2` é o controlo do disco | ✔ | ✔ | ✔ → servidor ACI | `vm_nativo` |

**O que cada grupo de cenários responde** (revisão de 9/12/2026):
- *Quanto custa um container?* → `docker_live*` face ao `nativo_live`, em Linux, na mesma sessão. É a única comparação que isola o container.
- *Docker no Windows face a uma VM?* → `docker_desktop` (e `docker_desktop_2cpu`) face a `hyperv` e `vmware`. O Docker Desktop é um container **dentro de uma VM** (WSL2 sobre Hyper-V): mede-se a pilha toda.
- *Que configuração Docker escolher?* → `cfg_*`, comparadas entre si na mesma sessão.
- *E na cloud?* → `vm_docker` face a `vm_nativo`; `aci` descrito em valor absoluto e em custo.

As regras para ler os CSV e escrever os resultados estão no `COMANDOS.md`, §9.1.

---

## 5. Fases e lista de verificação

**Fase 0 — Organização**
- [x] Criar repositório no GitHub e partilhar
- [ ] Confirmar o prazo de entrega
- [x] Ativar **Azure for Students** (conta UBI) e confirmar as regiões permitidas
- [x] Criar conta no Docker Hub
- [ ] Confirmar com o professor se há apresentação ou demonstração ao vivo e em que máquina

**Fase 1 — Instalação (R1)**
- [x] Atualizar o Docker Desktop e o WSL para a versão mais recente no portátil antes das corridas que faltam; registar a versão (as corridas de 25/11 usaram a 4.100.1; a 11/12 o portátil foi atualizado para a 4.102.0, Engine 29.10.1, e `wsl --update` confirmou o WSL 3.0.5 como a versão mais recente)
- [x] `docker run hello-world` ("Hello from Docker!", 13/12/2026); WSL2 documentado com `wsl --version`: WSL 3.0.5.0, kernel 6.18.58.1-1, WSLg 1.0.79, Windows 10.0.26300.10251

**Fase 2 — Imagem (R4)**
- [x] `docker/Dockerfile` e scripts em `scripts/container/`
- [x] Teste rápido local (N=1)
- [x] A construção falha se as versões das ferramentas não forem as do 1.º projeto (9/12/2026)
- [x] Imagem publicada no Docker Hub: `henriquelaia/vcd-bench:1.0`, *digest* `sha256:45bd72a6bfcb97fce8f5adff252957fee30daedc2c70478c28a044cb5413d28f` (9/12/2026). As corridas de 25/11 e 1/12 usaram imagens construídas em cada máquina a partir do mesmo `Dockerfile` (versões das ferramentas iguais, *digests* diferentes): dizê-lo no relatório. A partir daqui, todos usam a imagem publicada.

**Fase 3 — Portátil (Secção 3.1)**
- [x] `docker_desktop`: bench + rede + UDP (25/11/2026)
- [x] `nativo_live` + `docker_live` no *live* USB, turbo desligado (1/12/2026; dados do Docker em `tmpfs`, ver `COMANDOS.md` §4)
- [x] Copiar resultados para `resultados/brutos/` (CSV em `resultados/csv/cpu_mem_portatil`, `disco_portatil`, `rede_portatil`, `cpu_mem_live`)

- [x] Controlo: `anfitriao_dez` (fio e *loopback* no Windows atual) e `info_host.ps1` como Administrador (`COMANDOS.md` §3.4)
- [x] `docker_desktop_2cpu`: VM do WSL2 limitada a 2 CPUs / 4 GB (`COMANDOS.md` §3.4)
- [x] rede no *live* USB: `SEM_BENCH=1` (`COMANDOS.md` §4); com um disco real, também o disco (`DISCO=`)

**Fase 4 — Configurações Docker no portátil (Secção 3.1)**
- [x] `info_host.ps1` como Administrador (`info_host_RUIVO_20261211_1536.txt` e `info_host_RUIVO_20261212_1151.txt`); condições da `COMANDOS.md` §3.1
- [x] disco: `cfg_volume` / `cfg_camada` / `cfg_bind` e controlo `cfg_volume2` (`COMANDOS.md` §5.1)
- [x] rede: `cfg_bridge` / `cfg_host` / `cfg_anfitriao` / `cfg_lan`, TCP e UDP (`COMANDOS.md` §5.2)
- [x] resultados brutos e configuração no Git (`COMANDOS.md` §5.3)

**Fase 5 — Cloud (R3, R5)**
- [x] ACI: `bench` e rede (servidor + cliente na mesma VNet)
- [x] VM D2s_v4 (a D2s_v5 prevista não tinha quota): nativo, Docker Engine e controlo do disco (`vm_nativo2`); rede até ao servidor ACI
- [x] Anotar a hora de criação e de eliminação da VM e do servidor ACI; custo de lista e custo real (*Cost Management*): ver a nota da cloud na Secção 0
- [x] **Apagar o grupo de recursos no fim** (`az group delete`): `vcd2-rg` apagado a 13/12/2026, 02:50 UTC

**Fase 6 — Análise (R6, R7)**
- [x] `parse_resultados.py` com mediana, IC95 do Δ%, teste t de Welch e coluna `significativo` (9/12/2026)
- [x] CSV do portátil regenerados; ambientes virtualizados entre si em `*_portatil_virt` (9/12/2026)
- [x] `regenerar_csv.py`: refaz todas as análises a partir dos dados brutos e, com `--verificar`, confirma que os CSV do repositório coincidem com eles (11/12/2026)
- [x] Documentação para verificação e replicação: `README.md` (como verificar, caminho de um número até ao ficheiro original, como replicar) e `resultados/README.md` (inventário das corridas e regras para acrescentar resultados)
- [x] CSV das configurações Docker (`disco_config`, `rede_config`), da rede na *live* USB (`rede_live`), dos controlos e da cloud
- [x] Tabela de *overhead* (`tabela_overhead.py` → `resultados/csv/overhead/`), só com diferenças significativas; já inclui as configurações Docker, a rede na *live* USB e a cloud
- [x] Gráficos (valores absolutos com IC95 na rede; Δ% com IC95 no resto)

**Fase 7 — Relatório (R8)**: ver Secção 7.

---

## 6. Riscos e cuidados

| Risco | Cuidado |
|---|---|
| A subscrição de estudante só permite algumas regiões ou famílias de VM | testar `az vm list-skus -l <região>` antes; escolher região europeia permitida |
| VMs da série B são *burstable* (créditos de CPU) e falseiam os testes | usar uma série D não *burstable* (medido com a D2s_v4; a D2s_v5 não tinha quota) |
| ACI não permite limpar a cache nem escolher o processador | `direct=1` no fio; registar `lscpu`; repetir em horas diferentes |
| ICMP pode estar bloqueado na cloud | `rede.sh` continua só com TCP e regista o facto |
| Limites de *pull* anónimo do Docker Hub na cloud | passar credenciais do Docker Hub ao ACI se necessário |
| Custos esquecidos a correr | apagar o grupo de recursos no fim de cada sessão; alertas de orçamento |
| Docker Desktop atualiza a meio dos testes | desligar atualizações automáticas; registar a versão em cada pasta |
| Fins de linha CRLF partem os scripts *bash* | `.gitattributes` força LF nos `.sh` |
| Todas as medições locais dependem de um só portátil | resultados brutos e configuração no Git logo após cada sessão (`COMANDOS.md` §5.3); se houver demonstração e o portátil não estiver disponível, `docker pull` da imagem publicada e teste rápido (`COMANDOS.md` §2) num portátil qualquer ou na Azure |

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
| `scripts/analise/` | `parse_resultados.py`, `tabela_overhead.py`, `regenerar_csv.py` |
| `COMANDOS.md` | todos os comandos, passo a passo |
| `resultados/` | `brutos/`, `csv/`, `configuracao/`, `projeto1/` |
| `relatorio/` | fonte e PDF do relatório |
