# Containers Docker em Local e na Cloud — Comandos (Replicação)

Todos os passos e comandos do 2.º Projeto Laboratorial de **Virtualização e Centros de Dados** (UBI), pela ordem em que são executados. O porquê de cada passo e a divisão entre máquinas estão no [`PLANO.md`](PLANO.md).

Convenções: a imagem publicada é `henriquelaia/vcd-bench:1.0` (Docker Hub, pública); os comandos PowerShell correm na **raiz do repositório**; o `bash` corre no Linux, no WSL ou no Azure Cloud Shell.

---

## Índice

0. [Preparação das contas](#0-preparação-das-contas)
1. [Instalação do Docker](#1-instalação-do-docker)
2. [Imagem `vcd-bench`](#2-imagem-vcd-bench)
3. [Portátil i5-9300H: Docker Desktop](#3-portátil-i5-9300h-docker-desktop)
4. [Portátil i5-9300H: Docker CE em Ubuntu nativo (*live* USB)](#4-portátil-i5-9300h-docker-ce-em-ubuntu-nativo-live-usb)
5. [Portátil i5-9300H: configurações Docker](#5-portátil-i5-9300h-configurações-docker)
6. [Cloud: Azure Container Instances](#6-cloud-azure-container-instances)
7. [Cloud: VM Azure com Docker Engine](#7-cloud-vm-azure-com-docker-engine)
8. [Custos](#8-custos)
9. [Processamento dos resultados](#9-processamento-dos-resultados)
10. [Referência rápida dos testes](#10-referência-rápida-dos-testes)

---

## 0. Preparação das contas

| Conta | Para quê | Como |
|---|---|---|
| **Azure for Students** | ACI e VM na cloud (crédito gratuito, sem cartão) | ativar com o email da UBI em <https://azure.microsoft.com/free/students> |
| **Docker Hub** | publicar a imagem `vcd-bench` | <https://hub.docker.com> → criar conta e um *Personal Access Token* (Account settings → Personal access tokens) |
| GitHub | repositório do trabalho | criar o repositório e dar acesso aos três elementos |

Antes de criar recursos, confirmar as regiões permitidas pela subscrição de estudante (algumas regiões são bloqueadas por política):
```bash
az login
az account show -o table
az group create -n teste-regiao -l westeurope && az group delete -n teste-regiao --yes   # se der "RequestDisallowedByAzure", tentar northeurope, francecentral, swedencentral…
```

---

## 1. Instalação do Docker

### 1.1 Docker Desktop (Windows 11, portátil e outros PC)

1. Descarregar a versão mais recente em <https://www.docker.com/products/docker-desktop/> (ou, se já estiver instalado: *Settings → Software updates → Check for updates*).
2. Instalar com o *backend* **WSL 2** (opção predefinida). Na edição Home não há outra opção.
3. Confirmar:
   ```powershell
   docker version          # registar Client e Server (Engine)
   docker info             # Operating System: Docker Desktop, Kernel Version (WSL2)
   wsl --version
   wsl -l -v               # docker-desktop em versão 2
   docker run --rm hello-world
   ```
4. Durante os testes, desligar as atualizações automáticas: *Settings → Software updates → Automatically check for updates* (desmarcar).

> O WSL 2 corre o kernel Linux numa VM leve gerida pelo Hyper-V. Por isso, no Windows, **o hipervisor tem de estar ligado** (`bcdedit /set hypervisorlaunchtype auto` + reinício). É o mesmo estado do modo Hyper-V do 1.º projeto.

### 1.2 Docker CE em Ubuntu (live USB ou instalado)

Feito automaticamente pelo [`docker_nativo.sh`](scripts/linux/docker_nativo.sh) com o pacote `docker.io` do Ubuntu. Para instalar manualmente a versão mais recente do repositório oficial da Docker:
```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo docker version
```

### 1.3 Docker Engine na VM Azure

Feito pelo `cloud-init` ([`cloud-init-docker.yaml`](scripts/cloud/cloud-init-docker.yaml)), com o mesmo script oficial `get.docker.com`.

---

## 2. Imagem `vcd-bench`

A imagem ([`docker/Dockerfile`](docker/Dockerfile)) parte de `ubuntu:26.04` (Ubuntu 26.04.1, o mesmo dos convidados do 1.º projeto) e traz sysbench 1.0.20, fio 3.41, iperf3 3.20 e os scripts de [`scripts/container/`](scripts/container).

```powershell
# construir
docker build -f docker/Dockerfile -t vcd-bench:local .
docker run --rm vcd-bench:local                       # mostra a ajuda

# confirmar as versões (têm de ser iguais às das VMs do 1.º projeto)
docker run --rm vcd-bench:local bash -c "sysbench --version; fio --version; iperf3 --version | head -1; grep PRETTY /etc/os-release"

# publicar no Docker Hub
docker login -u henriquelaia
docker tag vcd-bench:local henriquelaia/vcd-bench:1.0
docker push henriquelaia/vcd-bench:1.0

# registar o digest (vai para o relatório e garante que todos usam a mesma imagem)
docker image inspect --format "{{join .RepoDigests \" \"}}" henriquelaia/vcd-bench:1.0
```

**Imagem publicada a 9/12/2026:** `henriquelaia/vcd-bench:1.0`, *digest* `sha256:45bd72a6bfcb97fce8f5adff252957fee30daedc2c70478c28a044cb5413d28f`. Não é preciso construí-la: os scripts descarregam-na. Para garantir que todas as máquinas medem com a mesma imagem, confirmar o *digest* depois de a descarregar:
```powershell
docker pull henriquelaia/vcd-bench:1.0
docker image inspect --format "{{.RepoDigests}}" henriquelaia/vcd-bench:1.0     # tem de mostrar o digest acima
```
Os scripts usam esta imagem por omissão; `-Imagem vcd-bench:local` (ou o 2.º argumento do `docker_nativo.sh`) serve para testar uma imagem construída localmente.

Teste rápido (≈ 3 min) antes das corridas a sério:
```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta teste -N 1 -Env "T_SYS=2","T_FIO=2","T_RAMP=1","FIO_SIZE=256M"
```
Apagar depois a pasta `resultados\brutos\resultados_teste_*`.

---

## 3. Portátil i5-9300H: Docker Desktop

**Tem de ser no mesmo portátil do 1.º projeto** (ver `PLANO.md`, Secção 3.1).

### 3.1 Preparar o anfitrião (como no 1.º projeto)

```powershell
# PowerShell como Administrador
bcdedit /set hypervisorlaunchtype auto        # hipervisor ligado (o WSL2 precisa dele); reiniciar se mudou
powercfg /setactive SCHEME_MIN                # plano "Elevado desempenho"
Add-MpPreference -ExclusionPath "$env:LOCALAPPDATA\Docker"   # excluir o disco do WSL2 da análise do Defender
.\scripts\windows\info_host.ps1               # regista a configuração em resultados\configuracao\
```
Depois: ligado à corrente, aplicações fechadas, OneDrive e Windows Update em pausa, **10 minutos de espera** após o arranque.

### 3.2 CPU, memória e disco (~40 min)

```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta docker_desktop -Imagem henriquelaia/vcd-bench:1.0
```
O script:
- escolhe 2 CPUs em **núcleos físicos diferentes** (`--cpuset-cpus`, como as VMs sem SMT);
- limita a **4 GB sem swap** (`--memory=4g --memory-swap=4g`);
- põe o ficheiro do fio num **volume** (`vcd-fio`, ext4 no disco virtual do WSL2);
- dá permissão para limpar a cache antes de cada teste fio (`--cap-add SYS_ADMIN --security-opt systempaths=unconfined`);
- guarda `docker version`, `docker info`, o digest da imagem e o `.wslconfig` em `resultados\configuracao\`.

### 3.3 Rede (~16 min)

Numa janela de PowerShell **como Administrador** (fica aberta):
```powershell
.\scripts\windows\servidor_rede.ps1 -Iperf "C:\iperf3\iperf3.exe"
```
Noutra janela:
```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta docker_desktop -Servidor host.docker.internal -Imagem henriquelaia/vcd-bench:1.0
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta docker_desktop -Servidor host.docker.internal -Imagem henriquelaia/vcd-bench:1.0
```
É o mesmo percurso das VMs no 1.º projeto (convidado → anfitrião Windows).

> **Nota (corrida de 25/11/2026):** neste percurso o Docker Desktop deu 129–423 Mbit/s em TCP, contra 2–6 Gbit/s das VMs. O `host.docker.internal` resolve para `192.168.65.254`, o que indica que o tráfego passa pelo *proxy* de rede do Docker Desktop e não por uma interface virtual direta. A hipótese é confirmada (ou não) pela §5.2: se `cfg_anfitriao` também for baixo e `cfg_bridge`/`cfg_host` forem muito mais altos, a perda vem desse *proxy* e não do container.

### 3.4 Repetições de controlo (depois da revisão de 9/12/2026)

As VMs foram medidas a 22–24/10 (Windows build 26200) e o Docker Desktop a 25/11 (build 26300), e a VM do WSL2 tinha 8 CPUs e 7,7 GB contra 2 vCPU e 4 GB das VMs. Duas corridas resolvem as duas dúvidas (≈ 1 h 30 no total, nas condições da §3.1, com o `info_host.ps1` **como Administrador**):

**a) Referência do anfitrião no Windows atual** — com os scripts do 1.º projeto e os mesmos parâmetros (fio no Windows e iperf3 em *loopback*), para as pastas `resultados_anfitriao_dez_<data>` e `resultados_rede_anfitriao_dez_<data>`. Se os valores coincidirem com os de outubro, a comparação com as VMs mantém-se válida; se não, usa-se a referência nova para o Docker.
```powershell
# PowerShell como Administrador. A referência de outubro foi medida com o hipervisor desligado:
bcdedit /set hypervisorlaunchtype off            # e reiniciar
git clone https://github.com/henriquelaia/vcd-hyperv-vs-vmware.git
cd vcd-hyperv-vs-vmware\scripts\windows
.\7_fio_anfitriao.ps1  -Fio   "<caminho do fio.exe>"    -Tag anfitriao_dez     # fio 3.41, parâmetros de origem
.\9_rede_loopback.ps1  -Iperf "<caminho do iperf3.exe>" -Tag anfitriao_dez     # iperf3 em loopback
bcdedit /set hypervisorlaunchtype auto           # no fim, e reiniciar (o WSL2 precisa do hipervisor)
```

**b) Docker Desktop com os recursos das VMs** — limitar a VM do WSL2 a 2 CPUs e 4 GB:
```powershell
# criar %USERPROFILE%\.wslconfig com:
#   [wsl2]
#   processors=2
#   memory=4GB
wsl --shutdown                                   # e reiniciar o Docker Desktop
docker info --format "{{.NCPU}} CPUs  {{.MemTotal}} bytes"     # tem de mostrar 2 CPUs e ~4 GB
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta docker_desktop_2cpu -Memoria 3g
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta docker_desktop_2cpu -Memoria 3g -Servidor host.docker.internal
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta docker_desktop_2cpu -Memoria 3g -Servidor host.docker.internal
# no fim: apagar o .wslconfig, wsl --shutdown e reiniciar o Docker Desktop
```
O `-Memoria 3g` deixa 1 GB para o kernel e o Docker dentro da VM de 4 GB (as VMs do 1.º projeto também só tinham ≈ 3,4 GB livres para o convidado). Com `processors=2` o script usa os dois CPUs que existirem e avisa que não são núcleos diferentes.

---

## 4. Portátil i5-9300H: Docker CE em Ubuntu nativo (*live* USB)

Mede o custo do container face ao nativo **no mesmo hardware e à mesma frequência** (turbo desligado, 2,4 GHz) que a referência `nativo_semturbo` do 1.º projeto.

> **Desde 9/12/2026 o script mede também a rede** (nativo em *loopback*, *bridge* entre containers e `--network host`), que é onde um container tem custo real; em CPU e memória o custo é nulo por construção. A CPU e a memória já estão medidas (1/12): **falta a rede**, que é a única medição do trabalho que isola a rede de containers do Docker Desktop. Para fazer só a rede (~50 min), no passo 5 usar `sudo SEM_BENCH=1 bash scripts/linux/docker_nativo.sh live henriquelaia/vcd-bench:1.0`; as etiquetas ficam `nativo_live`, `docker_live_bridge` e `docker_live_host`. Com um disco real disponível (partição ext4 de uma pen ou disco externo montado em `/mnt/x`), acrescentar `DISCO=/mnt/x` para medir também o disco nativo, em *bind mount* e na camada do container (+1 h). No passo 6, juntar ao `git add` as pastas `resultados/brutos/resultados_rede_*live*` e `resultados_rede_udp_*live*`.

1. Arrancar o portátil pela pen com o Ubuntu 26.04.1 Desktop → **Experimentar o Ubuntu**; ligar à Internet e à corrente.
2. *Definições → Energia → Modo de energia: Desempenho*.
3. Num terminal (se o repositório estiver privado, autenticar com o `gh`, porque o GitHub não aceita a palavra-passe da conta):
   ```bash
   sudo apt update && sudo apt install -y git gh
   gh auth login        # GitHub.com → HTTPS → autenticar o Git: Yes → browser
   gh repo clone henriquelaia/vcd-docker-local-cloud vcd2 && cd vcd2
   ```
4. Pôr os dados do Docker em `tmpfs`. A raiz do *live* USB já é um `overlayfs` em RAM e o *snapshotter* `overlayfs` do containerd não monta por cima dele (`failed to mount ... err: invalid argument` no `docker build`). Se o Docker ainda não estiver instalado, correr primeiro o script uma vez (instala-o e falha no *build*):
   ```bash
   sudo systemctl stop docker docker.socket containerd
   sudo rm -rf /var/lib/docker /var/lib/containerd
   sudo mkdir -p /var/lib/docker /var/lib/containerd
   sudo mount -t tmpfs -o size=4G tmpfs /var/lib/docker
   sudo mount -t tmpfs -o size=4G tmpfs /var/lib/containerd
   sudo systemctl start containerd docker
   sudo docker run --rm ubuntu:26.04 echo ok      # tem de mostrar "ok"
   ```
5. Correr os testes:
   ```bash
   sudo bash scripts/linux/docker_nativo.sh live [henriquelaia/vcd-bench:1.0]   # ~50 min; sem imagem, constrói-a do Dockerfile
   cat /sys/devices/system/cpu/intel_pstate/no_turbo   # 1 = turbo desligado (o script desliga-o)
   lscpu -e                                            # MAXMHZ = 2400
   ```
6. **Guardar os resultados antes de desligar** (no *live* USB tudo está em RAM). Sem segunda pen, enviar para o ramo de resultados:
   ```bash
   sudo chown -R ubuntu:ubuntu .
   git config --global user.name "<nome>"; git config --global user.email "<email>"
   git switch resultados/<nome>-portatil     # ou git switch -c
   git add resultados/brutos/resultados_*live* resultados/brutos/info_nativo_live_*.txt
   git commit -m "Resultados nativo_live e docker_live" && git push
   ```
   Com segunda pen: copiar as mesmas pastas para `/media/ubuntu/<pen>/` e correr `sync` antes de desligar.

> **Notas do *live* USB (corrida de 1/12/2026):**
> - Com os dados em `tmpfs`, o Docker 29 usa o *storage driver* `overlayfs` (*snapshotter* do containerd), registado em `info_nativo_live_*.txt`. Não afeta a CPU nem a memória, e o disco não é medido neste cenário.
> - O script avisa que não consegue limpar a cache de páginas; os testes de CPU e memória do sysbench não dependem dela.
> - O Docker 29 recusa `{{join .RepoDigests " "}}` no `docker image inspect` (`wrong type for value`); o `docker_nativo.sh` usa agora `{{.RepoDigests}}`.

---

## 5. Portátil i5-9300H: configurações Docker

Comparação das configurações Docker entre si (requisito R7), **no portátil do 1.º projeto**, com o prefixo `cfg_`. Até 11/12/2026 estas corridas estavam previstas para outro PC; por indicação do docente passaram para a máquina das restantes medições locais.

### 5.0 Ordem da sessão e preparação

Ordem recomendada do que falta fazer no portátil (≈ 6–7 h no total; a *live* USB pode ficar para outro dia):

| # | O quê | Secção | Duração |
|---|---|---|---|
| 1 | atualizar o Docker Desktop e o WSL (`wsl --update`), reiniciar, desligar as atualizações automáticas e confirmar o *digest* da imagem | §1.1 e §2 | 20 min |
| 2 | preparar o anfitrião e correr o `info_host.ps1` **como Administrador** | §3.1 | 15 min |
| 3 | disco: `cfg_volume`, `cfg_camada`, `cfg_bind`, `cfg_volume2` | §5.1 | ≈ 1 h 45 |
| 4 | rede: `cfg_bridge`, `cfg_host`, `cfg_anfitriao`, `cfg_lan` (TCP e UDP) | §5.2 | ≈ 1 h 15 |
| 5 | guardar os resultados no Git | §5.3 | 5 min |
| 6 | controlos `anfitriao_dez` e `docker_desktop_2cpu` | §3.4 | ≈ 1 h 30 |
| 7 | rede (e disco, se houver um disco real) na *live* USB | §4 | ≈ 50 min (+1 h) |

Antes de começar:
- **Não pode existir `%USERPROFILE%\.wslconfig`** durante os passos 3 e 4 (a VM do WSL2 fica com os recursos predefinidos, como a 25/11). O `.wslconfig` só é criado no passo 6, e por isso os controlos ficam para o fim.
- *Settings → Resources → Network → Enable host networking* ligado (necessário para o `cfg_host`); *Apply & restart*.
- As mesmas condições da §3.1: hipervisor ligado, plano "Elevado desempenho", ligado à corrente, exclusão do Defender, aplicações fechadas, OneDrive e Windows Update em pausa, 10 minutos de espera após o arranque.
- Teste rápido da §2 (≈ 3 min) para confirmar que tudo funciona, e apagar a pasta `resultados_teste_*`.

### 5.1 Disco: onde ficam os dados do container
Seguidas, pela ordem indicada, sem usar o portátil entretanto (cerca de 25 a 30 min cada):
```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_volume  -Disco volume -Env "ONLY_FIO=1"   # volume Docker (ext4 no WSL2)
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_camada  -Disco camada -Env "ONLY_FIO=1"   # camada gravável do container
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_bind    -Disco bind   -Env "ONLY_FIO=1"   # pasta do Windows (NTFS via WSL2)
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_volume2 -Disco volume -Env "ONLY_FIO=1"   # controlo: o volume outra vez, no fim
```
O `cfg_volume2` diz quanto varia a mesma configuração entre o início e o fim da sessão: é esse o limiar abaixo do qual uma diferença entre configurações não conta.

No `bind`, a pasta do Windows (`fio_bind\`, na raiz do repositório) aparece dentro do container como `9p`. Se o fio falhar no `bind` por falta de suporte a O_DIRECT, o `bind` só pode ser medido com a cache de páginas (`FIO_DIRECT=0`). Nesse caso mede-se **também o volume com a cache**, para comparar igual com igual (um teste com O_DIRECT e outro sem não são comparáveis):
```powershell
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_bind_cache   -Disco bind   -Env "ONLY_FIO=1","FIO_DIRECT=0"
.\scripts\windows\correr_docker_local.ps1 -Teste bench -Etiqueta cfg_volume_cache -Disco volume -Env "ONLY_FIO=1","FIO_DIRECT=0"
```
A `camada` depende do *storage driver* (`overlay2` ou, com o *image store* do containerd, `overlayfs`): fica registado em `resultados\configuracao\docker_bench_cfg_camada_*.txt` e tem de ser dito no relatório.

### 5.2 Rede: percurso dos pacotes
Pela ordem b), c), a), d), com cerca de 60 s de pausa entre corridas (≈ 8 min cada):
```powershell
# b) container -> container, bridge definida pelo utilizador
.\scripts\windows\correr_docker_local.ps1 -Teste servidor -Rede vcd-net
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta cfg_bridge -Rede vcd-net -Servidor vcd-srv
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta cfg_bridge -Rede vcd-net -Servidor vcd-srv

# c) container -> container, rede do anfitrião (sem NAT nem veth)
.\scripts\windows\correr_docker_local.ps1 -Teste servidor -Rede host
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta cfg_host -Rede host -Servidor 127.0.0.1
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta cfg_host -Rede host -Servidor 127.0.0.1
.\scripts\windows\correr_docker_local.ps1 -Teste parar_servidor

# a) container -> anfitrião Windows, pelo nome
#    antes, noutra janela de PowerShell como Administrador (fica aberta):
#    .\scripts\windows\servidor_rede.ps1 -Iperf "C:\iperf3\iperf3.exe"
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta cfg_anfitriao -Servidor host.docker.internal
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta cfg_anfitriao -Servidor host.docker.internal

# d) container -> anfitrião Windows pelo IP da rede local (sem o nome host.docker.internal)
#    o IP é um dos que o servidor_rede.ps1 mostra (Ethernet ou Wi-Fi), por exemplo 192.168.1.20
.\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta cfg_lan -Servidor <IP do Windows>
.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta cfg_lan -Servidor <IP do Windows>
```
Notas:
- No Docker Desktop, `--network host` é a rede **da VM do WSL2**, não a do Windows, e só funciona com *Enable host networking* ligado (§5.0). Em c) os dois containers falam por `127.0.0.1` dentro dessa VM. Se o `cfg_host` falhar logo na primeira ligação, é essa opção que está desligada.
- **UDP em c): usar o IP da VM em vez de `127.0.0.1`** (corrida de 11/12/2026, Docker Desktop 4.102.0). Com o *host networking* ligado, o UDP para `127.0.0.1` não arranca (`unable to read from stream socket`), embora o TCP funcione. O IP da VM é o de `eth0` no `ambiente_rede.txt` (`192.168.65.3`):
  `.\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta cfg_host -Rede host -Servidor 192.168.65.3`
- O que se quer saber com a), b), c) e d): se o débito baixo de 25/11 (129–423 Mbit/s para `host.docker.internal`) vem do percurso até ao Windows (a) e d) baixos, b) e c) altos) ou do container (tudo baixo).
- Em a) e d) o servidor no Windows é o `iperf3` do 1.º projeto. O `servidor_rede.ps1` cria as regras de entrada na firewall para o `iperf3` (TCP e UDP, porta 5201) e para o ICMP; sem a regra do ICMP o `ping` pelo IP da rede local não responde.
- O `cfg_anfitriao` repete o percurso do `docker_desktop` de 25/11 com a versão atual do Docker Desktop: a diferença entre os dois mostra o efeito da atualização.

### 5.3 Guardar os resultados no fim de cada sessão
Tudo o que for preciso para a análise e o relatório tem de ficar no Git logo que a sessão acaba:
```powershell
git pull
git add resultados/brutos/resultados_cfg_* resultados/brutos/resultados_rede_cfg_* resultados/brutos/resultados_rede_udp_cfg_* resultados/configuracao/
git commit -m "Resultados cfg_* (disco e rede) no portátil"
git push
```
Os `.tar.gz` que os scripts criam ao lado das pastas não vão para o repositório (estão no `.gitignore`). As pastas vão inteiras e sem alterações; as regras estão em [`resultados/README.md`](resultados/README.md).

---

## 6. Cloud: Azure Container Instances

Pode correr no **Azure Cloud Shell** (<https://shell.azure.com>, modo Bash), que já tem a `az`, o `git` e o `python3`.

```bash
git clone https://github.com/henriquelaia/vcd-docker-local-cloud.git vcd2 && cd vcd2   # se estiver privado, pede utilizador e token do GitHub
export IMAGEM=henriquelaia/vcd-bench:1.0
export LOC=spaincentral          # uma região permitida (Secção 0); as medições usaram esta, a westeurope estava bloqueada

bash scripts/cloud/azure_aci.sh criar       # fornecedores, grupo vcd2-rg, VNet, Azure Files
bash scripts/cloud/azure_aci.sh bench       # 2 vCPU / 4 GB, CPU+memória+disco (~45 min)
bash scripts/cloud/azure_aci.sh servidor    # servidor iperf3 na VNet
bash scripts/cloud/azure_aci.sh rede        # TCP, ping e UDP entre dois container groups (~20 min)
bash scripts/cloud/azure_aci.sh recolher    # para resultados/brutos/
```

Notas:
- O disco é a camada do container (`FIO_DIR=/fio`). No ACI não é possível limpar a cache de páginas; o fio usa O_DIRECT e o facto fica registado no `ambiente.txt`.
- O processador físico não é escolhido pelo utilizador: o `lscpu` de cada corrida fica no `ambiente.txt`. Se houver tempo, repetir o `bench` noutra hora do dia (`ETIQ=aci_noite`) para ver a variabilidade.
- Se o ping não responder, o `rede.sh` faz só os testes TCP e regista o facto.
- Se o *pull* falhar por limite do Docker Hub: `export DOCKERHUB_USER=<utilizador do Docker Hub> DOCKERHUB_TOKEN=<token>` e repetir.

---

## 7. Cloud: VM Azure com Docker Engine

Precisa do grupo, da VNet e do servidor iperf3 da Secção 6.

```bash
# confirmar a imagem Ubuntu 26.04 e o tamanho na região
az vm image list -p Canonical --all -o table | grep 26_04 | head
az vm list-skus -l "$LOC" --size Standard_D2s_v4 -o table
az vm list-usage -l "$LOC" -o table | grep -i "DSv4"       # quota da família: tem de ter pelo menos 2 vCPUs livres

bash scripts/cloud/azure_vm.sh criar        # D2s_v4 (2 vCPU, não burstable), Docker Engine via cloud-init; outro tamanho: export VM_SIZE=...
bash scripts/cloud/azure_vm.sh correr       # bench e rede, nativo e em container (~2 h, em segundo plano)
bash scripts/cloud/azure_vm.sh estado       # acompanhar
bash scripts/cloud/azure_vm.sh recolher
```

> **Não usar VMs da série B** (B1s, B2s…): são *burstable* e, quando os créditos de CPU acabam, o desempenho cai, o que falseia os testes.

> **O disco também tem créditos de rajada.** Um disco gerido dá o desempenho que se paga: o P6 de 64 GB tem 240 IOPS e 50 MB/s garantidos e rajadas até 3500 IOPS durante cerca de 30 minutos; a própria VM tem um limite de IOPS e de MB/s com rajada (confirmar os valores na documentação da Azure para o tamanho usado). Como o nativo corre primeiro e o Docker depois, o Docker pode apanhar o disco já sem créditos. Por isso o `correr` faz agora **nativo → Docker → nativo outra vez** (`vm_nativo2`, só disco): se `vm_nativo2` ≈ `vm_nativo`, a comparação do disco é válida; se `vm_nativo2` for mais lento, o que se mediu foi o estrangulamento da Azure e é isso que se escreve no relatório. Com crédito disponível, `DISCO_GB=1024 bash scripts/cloud/azure_vm.sh criar` usa um P30, sem rajada por créditos (e `--disco P30` no `custos_azure.py`).
>
> **Os 2 vCPU da VM são, em regra, as 2 *threads* de um núcleo físico** (em local são 2 núcleos diferentes): o `cpu_t2` não escala como em local e não se compara com o portátil. Na cloud só valem as comparações dentro do mesmo recurso (`vm_docker` face a `vm_nativo`). `aci` face a `vm_nativo` compara dois produtos, possivelmente em processadores diferentes (ver o `lscpu` de cada `ambiente.txt`), e não é um *overhead*.

### 7.1 No fim de cada sessão na cloud
```bash
bash scripts/cloud/azure_aci.sh apagar      # apaga o grupo vcd2-rg: ACI, VM, discos, IP, VNet, armazenamento
az group list -o table                      # confirmar que não ficou nada
```
Confirmar também em *Cost Management → Cost analysis* (portal Azure) o custo real da sessão.

---

## 8. Custos

```bash
# preços oficiais de lista por hora e custo das durações medidas
python3 scripts/cloud/custos_azure.py --regiao "$LOC" --moeda EUR --de-resultados resultados/brutos

# ou com durações indicadas à mão (por exemplo, a VM esteve ligada 3 h)
python3 scripts/cloud/custos_azure.py --regiao "$LOC" --moeda EUR --aci-horas 1.2 --vm-horas 3
```
Exemplo (spaincentral, dezembro de 2026, os valores usados no relatório): ACI com 2 vCPU e 4 GB ≈ **0,1038 €/h**; VM D2s_v4 + disco P6 ≈ **0,1115 €/h**. Com 5,0 h de ACI e 3,0 h de VM, o estimado de lista é 0,85 €, igual ao custo real lido no *Cost Management* a 13/12. No relatório, juntar o custo real do *Cost Management* e uma métrica de custo/desempenho (por exemplo, € por milhão de eventos do sysbench).

O script só soma a duração dos testes. O custo real é maior e tem de ser lido no *Cost Management*: a VM paga desde que é criada até ser apagada (anotar as duas horas), o servidor iperf3 do ACI paga enquanto estiver ligado (também durante os testes da VM), e há ainda o IP público e a conta de armazenamento.

---

## 9. Processamento dos resultados

**Tudo de uma vez.** O `regenerar_csv.py` refaz todas as análises com dados e a tabela de *overhead*; é o que se corre depois de chegarem resultados novos e é a forma de confirmar que os CSV do repositório saem dos dados brutos:
```bash
python3 scripts/analise/regenerar_csv.py              # refaz resultados/csv/
python3 scripts/analise/regenerar_csv.py --verificar  # refaz numa pasta temporária e compara com resultados/csv/, sem alterar nada
python3 scripts/analise/regenerar_csv.py --listar     # análises, referência e pastas de dados brutos de cada uma
```
As análises estão definidas na lista `ANALISES` desse script (cenários por etiqueta; o primeiro é a referência). Os comandos seguintes são os mesmos, análise a análise, para quem quiser correr só uma ou comparar uma corrida nova.

A **primeira pasta indicada é a referência**: o `comparacao.csv` dá o Δ% de cada cenário face a ela. A opção `-o` escolhe a pasta dos CSV.

```bash
P1=resultados/projeto1/dados_brutos
B=resultados/brutos
A=scripts/analise/parse_resultados.py

# containers vs. VMs no portátil, face ao nativo do 1.º projeto (CPU e memória)
python3 $A -o resultados/csv/cpu_mem_portatil  $P1/resultados_nativo_semturbo_* $B/resultados_docker_desktop_20* $P1/resultados_hyperv_2* $P1/resultados_vmware_2*
# Docker CE vs. nativo, na mesma sessão do live USB
python3 $A -o resultados/csv/cpu_mem_live      $B/resultados_nativo_live_20261201_* $B/resultados_docker_live_20261201_*
# disco, face ao Windows anfitrião
python3 $A -o resultados/csv/disco_portatil    $P1/resultados_anfitriao_* $B/resultados_docker_desktop_20* $P1/resultados_hyperv_2* $P1/resultados_vmware_2*
# rede, face ao loopback do anfitrião
python3 $A -o resultados/csv/rede_portatil     $P1/resultados_rede_anfitriao_* $B/resultados_rede_docker_desktop_20* $B/resultados_rede_udp_docker_desktop_20* \
                                               $P1/resultados_rede_hyperv_* $P1/resultados_rede_vmware_* $P1/resultados_rede_udp_hyperv_* $P1/resultados_rede_udp_vmware_*
# (o "_20*" apanha só as pastas com data, e não as do controlo docker_desktop_2cpu)
# os ambientes virtualizados do portátil entre si, face ao Hyper-V (-r escolhe a referência pela etiqueta);
# é aqui que estão o ping e o UDP, que a referência em loopback não tem
python3 $A -r hyperv -o resultados/csv/bench_portatil_virt   $B/resultados_docker_desktop_20* $P1/resultados_hyperv_2* $P1/resultados_vmware_2*    # CPU, memória e disco
python3 $A -r hyperv -o resultados/csv/rede_portatil_virt    $B/resultados_rede_docker_desktop_20* $B/resultados_rede_udp_docker_desktop_20* \
                                               $P1/resultados_rede_hyperv_* $P1/resultados_rede_vmware_* $P1/resultados_rede_udp_hyperv_* $P1/resultados_rede_udp_vmware_*
# configurações Docker no portátil
python3 $A -o resultados/csv/disco_config      $B/resultados_cfg_volume_2* $B/resultados_cfg_camada_* $B/resultados_cfg_bind_2* $B/resultados_cfg_volume2_*
python3 $A -o resultados/csv/rede_config       $B/resultados_rede_cfg_bridge_* $B/resultados_rede_cfg_host_* $B/resultados_rede_cfg_anfitriao_* $B/resultados_rede_cfg_lan_* $B/resultados_rede_udp_cfg_*
# rede de containers face ao nativo em Linux (live USB do portátil)
python3 $A -o resultados/csv/rede_live         $B/resultados_rede_nativo_live_* $B/resultados_rede_docker_live_* $B/resultados_rede_udp_nativo_live_* $B/resultados_rede_udp_docker_live_*
# disco face ao nativo em Linux, só se a live USB foi corrida com DISCO= (pastas dessa sessão: <data> = AAAAMMDD)
python3 $A -o resultados/csv/disco_live        $B/resultados_nativo_live_<data>_* $B/resultados_docker_live_<data>_* $B/resultados_docker_live_camada_*
# cloud, face à VM nativa
python3 $A -o resultados/csv/cloud             $B/resultados_vm_nativo_* $B/resultados_vm_nativo2_* $B/resultados_vm_docker_* $B/resultados_aci_* \
                                               $B/resultados_rede_vm_nativo_* $B/resultados_rede_vm_docker_* $B/resultados_rede_aci_* \
                                               $B/resultados_rede_udp_vm_nativo_* $B/resultados_rede_udp_vm_docker_* $B/resultados_rede_udp_aci_*
```
(No Windows, `python` em vez de `python3`, numa consola *bash*. Se existirem os `.tar.gz` ao lado das pastas, acabar os padrões em `*[0-9]` para só apanhar as pastas, e definir `PYTHONIOENCODING=utf-8` se a consola não mostrar o `Δ`.) A referência de `rede_config` é a *bridge* entre containers, que é o percurso normal de um container.

Cada pasta gerada tem:
- `corridas.csv`: um valor por corrida;
- `resumo.csv`: média, desvio, IC95, CV, mediana, mínimo e máximo;
- `comparacao.csv`: Δ% face à referência, IC95 do Δ%, valor-p do teste t de Welch e a coluna `significativo` (p < 0,05).

Para o relatório, o `tabela_overhead.py` junta os `comparacao.csv` de várias análises numa só tabela, com a métrica principal de cada teste e "n. s." onde a diferença não é significativa:
```bash
python3 scripts/analise/tabela_overhead.py -o resultados/csv/overhead \
    resultados/csv/cpu_mem_portatil resultados/csv/cpu_mem_live resultados/csv/disco_portatil \
    resultados/csv/bench_portatil_virt resultados/csv/rede_portatil_virt
```
Gera `overhead.csv` e `overhead.md`. As figuras do relatório saem dos mesmos CSV com `python3 scripts/analise/graficos.py`, que escreve `relatorio/figuras/*.tex` (pgfplots); correr depois de regenerar os CSV. O PDF do relatório gera-se com `pdflatex relatorio_vcd2.tex` (duas vezes, por causa das referências), na pasta `relatorio/`. O `regenerar_csv.py` acrescenta à lista `disco_config`, `rede_config`, `rede_live` e `cloud` logo que existam.

### 9.1 Regras para ler e escrever os resultados

1. **`significativo = nao` não é perda nem ganho.** Exemplo: em `cpu_t2`, o Docker Desktop fica −3,5% face ao Hyper-V com p = 0,08: escreve-se "sem diferença mensurável", não "3,5% mais lento".
2. **As N = 10 repetições são de uma única sessão.** O IC95 mede a variação dentro dessa sessão, não entre arranques ou dias; isto vai para as Limitações. Onde a média e a mediana divergirem (ver `minimo`/`maximo`), houve interferência numa corrida e mostra-se a mediana.
3. **A rede não se compara em % com o *loopback*.** O *loopback* do anfitrião (17–45 Gbit/s) só copia memória; "−99%" não é um *overhead*. Mostram-se os valores absolutos e comparam-se os ambientes entre si (`rede_portatil_virt`).
4. **Disco acima do nativo é cache, não desempenho.** O `O_DIRECT` no convidado não atravessa o disco virtual: o anfitrião pode responder da sua cache (Hyper-V +38% em `randrw` Q32, Docker Desktop +34% em leitura sequencial face ao anfitrião). Apresentar como artefacto do disco virtual.
5. **`mem_1k_seq_w` e as latências máximas não entram nas conclusões.** O primeiro tem CV até 19% no nativo e põe as VMs "à frente" do hardware; as segundas dependem de um único evento por corrida.
6. **Docker Desktop não é "um container": é um container dentro de uma VM (WSL2 sobre Hyper-V).** As diferenças face à VM Hyper-V do 1.º projeto vêm também do kernel (WSL2 6.18 da Microsoft, Ubuntu 7.0 nas VMs), das páginas grandes (registadas no `ambiente.txt` desde 9/12) e dos recursos da VM do WSL2. O custo do container propriamente dito é o do `docker_live*` face ao `nativo_live`.
7. **Uma diferença só conta se for maior do que a do controlo.** Onde há uma repetição de controlo (`cfg_volume2`, `vm_nativo2`, `anfitriao_dez`), a variação entre a referência e o controlo é o ruído da sessão. Uma diferença com p < 0,05 que fique dentro dessa variação escreve-se "sem diferença mensurável".
8. **Nunca misturar máquinas em valor absoluto**, e na cloud só comparar dentro do mesmo recurso (Secção 7).

---

## 10. Referência rápida dos testes

Iguais ao 1.º projeto. Aquecimento descartado, **N = 10** repetições, pausas de 5 s (sysbench) e limpeza da cache antes de cada fio (quando possível).

| Subsistema | Teste | Comando |
|---|---|---|
| CPU | `cpu_t1`, `cpu_t2` | `sysbench cpu --cpu-max-prime=20000 --threads=1\|2 --time=10 run` |
| Memória | `mem_1k_seq_w` | `sysbench memory --threads=2 --memory-block-size=1K --memory-total-size=100G --time=10 run` |
| | `mem_1m_seq_w`, `mem_1m_seq_r` | `… --memory-block-size=1M --memory-total-size=500G --memory-oper=write\|read …` |
| | `mem_256m_rnd_r` | `… --memory-block-size=256M --memory-access-mode=rnd --memory-oper=read …` |
| Disco | 6 perfis fio | `libaio`, `direct=1`, 4 GiB, 15 s + 3 s: randread/randwrite/randrw 4k Q1, randrw 4k Q32, read/write 1M Q16 |
| Rede TCP | `net_tcp_up`, `_down`, `_up_p4` | `iperf3 -c H -t 10 [-R \| -P 4] -J` |
| Latência | `net_ping` | `ping -c 50 -i 0.2 -q H` |
| Rede UDP | `net_udp_1m`, `_100m`, `_1g` | `iperf3 -u -c H [-b 100M \| -b 1G] -t 10 -J` |

| Limites do container | Valor |
|---|---|
| CPU | `--cpuset-cpus` com 2 CPUs em núcleos físicos diferentes (local); `--cpu 2` (ACI) |
| Memória | `--memory=4g --memory-swap=4g` (local e VM); `--memory 4` (ACI) |
