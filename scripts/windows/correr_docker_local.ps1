# =============================================================================
# correr_docker_local.ps1 — corre os benchmarks no Docker Desktop (Windows, WSL2)
#
# Aplica sempre os mesmos limites das VMs do 1.º projeto:
#   2 CPUs em núcleos físicos diferentes (--cpuset-cpus) e 4 GB sem swap.
# Os resultados ficam em resultados\brutos\ e a configuração em resultados\configuracao\.
#
# Uso (PowerShell, na raiz do repositório):
#   .\scripts\windows\correr_docker_local.ps1 -Teste bench    -Etiqueta docker_desktop
#   .\scripts\windows\correr_docker_local.ps1 -Teste rede     -Etiqueta docker_desktop -Servidor host.docker.internal
#   .\scripts\windows\correr_docker_local.ps1 -Teste rede_udp -Etiqueta docker_desktop -Servidor host.docker.internal
#
# Configurações Docker (comparação entre configurações):
#   disco:  -Disco volume (omissão) | camada | bind
#   rede:   -Teste servidor -Rede vcd-net   (servidor iperf3 num container)
#           -Teste rede -Rede vcd-net -Servidor vcd-srv        (bridge entre containers)
#           -Teste servidor -Rede host ; -Teste rede -Rede host -Servidor 127.0.0.1
#           -Teste parar_servidor
#   info:   -Teste info   (mostra lscpu -e e os sistemas de ficheiros dentro do container)
#
# Outros parâmetros: -Imagem (omissão henriquelaia/vcd-bench:1.0) -CpuSet auto|"0,2" -Memoria 4g -N 10
#                    -Env "T_SYS=2","FIO_SIZE=256M"   (variáveis extra; só para testes rápidos)
# =============================================================================
param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('bench', 'rede', 'rede_udp', 'servidor', 'parar_servidor', 'info')]
  [string]$Teste,
  [string]$Etiqueta = "docker_desktop",
  [string]$Imagem = "henriquelaia/vcd-bench:1.0",
  [string]$Servidor = "host.docker.internal",
  [string]$CpuSet = "auto",
  [string]$Memoria = "4g",
  [ValidateSet('volume', 'camada', 'bind')][string]$Disco = 'volume',
  [ValidateSet('bridge', 'host', 'vcd-net')][string]$Rede = 'bridge',
  [int]$N = 10,
  [string[]]$Env = @()
)
$ErrorActionPreference = 'Continue'
$env:WSL_UTF8 = '1'   # sem isto o 'wsl --version' escreve em UTF-16 e estraga o ficheiro de configuração

$repo   = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$brutos = Join-Path $repo 'resultados\brutos'
$cfg    = Join-Path $repo 'resultados\configuracao'
New-Item -ItemType Directory -Force $brutos, $cfg | Out-Null

function Invoke-Docker([string[]]$Argumentos) {
  Write-Host ("docker " + ($Argumentos -join ' ')) -ForegroundColor DarkGray
  & docker @Argumentos
  return $LASTEXITCODE
}

# --------------------------------------------------------------- servidor ---
if ($Teste -eq 'parar_servidor') {
  cmd /c "docker rm -f vcd-srv >nul 2>&1"
  Write-Host "Servidor vcd-srv parado."
  exit 0
}

# a imagem tem de existir (local ou no Docker Hub)
cmd /c "docker image inspect $Imagem >nul 2>&1"
if ($LASTEXITCODE -ne 0) {
  Write-Host "A descarregar $Imagem…" -ForegroundColor Cyan
  docker pull $Imagem
  if ($LASTEXITCODE -ne 0) { Write-Host "Imagem $Imagem indisponível." -ForegroundColor Red; exit 1 }
}

if ($Rede -eq 'vcd-net') {
  cmd /c "docker network inspect vcd-net >nul 2>&1"
  if ($LASTEXITCODE -ne 0) { docker network create vcd-net | Out-Null }
}

if ($Teste -eq 'servidor') {
  cmd /c "docker rm -f vcd-srv >nul 2>&1"
  $rc = Invoke-Docker @('run', '-d', '--name', 'vcd-srv', '--network', $Rede, $Imagem, 'iperf3', '-s')
  if ($rc -eq 0) { Write-Host "Servidor iperf3 'vcd-srv' a correr na rede '$Rede'." -ForegroundColor Green }
  exit $rc
}

# ------------------------------------------- 2 CPUs em núcleos diferentes ---
if ($CpuSet -eq 'auto') {
  $linhas = docker run --rm $Imagem lscpu '-p=CPU,CORE' | Where-Object { $_ -notmatch '^#' -and $_ -match ',' }
  $vistos = @{}; $escolha = @()
  foreach ($l in $linhas) {
    $cpu, $core = $l.Split(',')
    if (-not $vistos.ContainsKey($core)) { $vistos[$core] = $true; $escolha += $cpu }
    if ($escolha.Count -eq 2) { break }
  }
  if ($escolha.Count -lt 2) {
    # a VM do WSL2 só mostra um núcleo (por exemplo, .wslconfig com processors=2): usar os dois primeiros CPUs
    $escolha = @($linhas | Select-Object -First 2 | ForEach-Object { $_.Split(',')[0] })
    Write-Host "Aviso: a VM do Docker não mostra 2 núcleos diferentes; são usados os CPUs $($escolha -join ',')." -ForegroundColor Yellow
  }
  if ($escolha.Count -lt 2) { Write-Host "A VM do Docker só tem 1 CPU: são precisos 2 (ver .wslconfig)." -ForegroundColor Red; exit 1 }
  $CpuSet = $escolha -join ','
  # No Docker Desktop a topologia é a da VM do WSL2: o hipervisor não prende estes
  # CPUs virtuais a núcleos físicos. Só no Linux nativo (docker_nativo.sh) isso é garantido.
  Write-Host "CPUs escolhidos (núcleos diferentes na topologia que o Docker vê): $CpuSet" -ForegroundColor Cyan
}

# --------------------------------------------------- registo da configuração
$data = Get-Date -Format yyyyMMdd_HHmm
$ficheiroCfg = Join-Path $cfg "docker_${Teste}_${Etiqueta}_$data.txt"
& {
  "== teste: $Teste   etiqueta: $Etiqueta   imagem: $Imagem   cpuset: $CpuSet   memoria: $Memoria   disco: $Disco   rede: $Rede   N: $N"
  "== docker version"; docker version
  "== docker info";    docker info
  "== imagem (digest)"; docker image inspect --format '{{.Id}} {{join .RepoDigests \" \"}}' $Imagem
  "== wsl --version";  wsl --version
  "== .wslconfig";     if (Test-Path "$env:USERPROFILE\.wslconfig") { Get-Content "$env:USERPROFILE\.wslconfig" } else { "(não existe)" }
  "== plano de energia"; powercfg /getactivescheme
  "== turbo (PERFBOOSTMODE: 0 = desligado) e estado máximo do processador"
  powercfg /qh SCHEME_CURRENT SUB_PROCESSOR PERFBOOSTMODE | Select-String 'PERFBOOSTMODE|Current|atual'
  powercfg /qh SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX | Select-String 'PROCTHROTTLEMAX|Current|atual'
  "== recursos da VM do Docker (CPUs e memória que o WSL2 dá ao Docker)"
  docker info --format 'CPUs: {{.NCPU}}   memória: {{.MemTotal}} bytes   kernel: {{.KernelVersion}}   driver: {{.Driver}}'
} *>&1 | Out-File -Encoding utf8 $ficheiroCfg

# ------------------------------------------------------------- docker run ---
$a = @('run', '--rm', '--name', "vcd-$Teste",
       '--cpuset-cpus', $CpuSet, '--memory', $Memoria, '--memory-swap', $Memoria,
       '-e', "N=$N", '-v', "${brutos}:/resultados")
foreach ($e in $Env) { $a += @('-e', $e) }

switch ($Teste) {
  'bench' {
    # permite limpar a cache de páginas antes de cada teste fio, como nas VMs
    $a += @('--cap-add', 'SYS_ADMIN', '--security-opt', 'systempaths=unconfined')
    switch ($Disco) {
      'volume' { $a += @('-v', 'vcd-fio:/fio') }                    # ext4 no disco virtual do WSL2
      'bind'   { $d = Join-Path $repo 'fio_bind'; New-Item -ItemType Directory -Force $d | Out-Null
                 $a += @('-v', "${d}:/fio") }                       # pasta do Windows (NTFS, via WSL2)
      'camada' { }                                                  # camada gravável do container (overlay2)
    }
    $a += @($Imagem, 'bench.sh', $Etiqueta)
  }
  'rede'     { $a += @('--network', $Rede, $Imagem, 'rede.sh', $Etiqueta, $Servidor) }
  'rede_udp' { $a += @('--network', $Rede, $Imagem, 'rede_udp.sh', $Etiqueta, $Servidor) }
  'info'     { $a += @('-v', 'vcd-fio:/fio', $Imagem, 'bash', '-c', 'lscpu -e; echo; free -m; echo; df -T / /fio /resultados') }
}

$rc = Invoke-Docker $a
Write-Host "Configuração registada em $ficheiroCfg"
exit $rc
