# =============================================================================
# info_host.ps1 — recolhe a configuração do anfitrião Windows, do WSL2 e do Docker
# PowerShell como Administrador, na raiz do repositório:
#     Set-ExecutionPolicy -Scope Process Bypass
#     .\scripts\windows\info_host.ps1
# Gera resultados\configuracao\info_host_<máquina>_<data>.txt
# =============================================================================
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$cfg  = Join-Path $repo 'resultados\configuracao'
New-Item -ItemType Directory -Force $cfg | Out-Null
$out = Join-Path $cfg "info_host_$($env:COMPUTERNAME)_$(Get-Date -Format yyyyMMdd_HHmm).txt"
$env:WSL_UTF8 = '1'   # sem isto o 'wsl --version' escreve em UTF-16 e estraga o ficheiro

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
  Write-Host "Sem privilégios de Administrador: o bcdedit, as funcionalidades do Windows e as exclusões do Defender ficam por registar." -ForegroundColor Yellow
  Write-Host "Abrir o PowerShell como Administrador e correr de novo." -ForegroundColor Yellow
}

& {
  "== Administrador: $admin"
  "== CPU";    Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed, CurrentClockSpeed, VirtualizationFirmwareEnabled | Format-List
  "== RAM";     Get-CimInstance Win32_PhysicalMemory | Select-Object Manufacturer, PartNumber, Capacity, Speed, ConfiguredClockSpeed | Format-Table -AutoSize
  "== Discos";  Get-PhysicalDisk | Select-Object FriendlyName, MediaType, BusType, Size | Format-Table -AutoSize
  "== Volumes"; Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter, FileSystem, Size, SizeRemaining | Format-Table -AutoSize
  "== Windows"; Get-ComputerInfo | Select-Object WindowsProductName, WindowsVersion, OsBuildNumber, HyperVisorPresent | Format-List
  "== bcdedit (hypervisorlaunchtype)"; bcdedit /enum "{current}" | Select-String -Pattern "hypervisorlaunchtype"
  "== Funcionalidades (WSL, Plataforma de Máquina Virtual, Hyper-V)"
  Get-WindowsOptionalFeature -Online | Where-Object { $_.FeatureName -match 'Subsystem-Linux|VirtualMachinePlatform|HypervisorPlatform|Microsoft-Hyper-V-All' } | Select-Object FeatureName, State | Format-Table -AutoSize
  "== VBS / Integridade de Memória"; Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard | Select-Object VirtualizationBasedSecurityStatus, SecurityServicesRunning | Format-List
  "== Plano de energia"; powercfg /getactivescheme
  "== Turbo (PERFBOOSTMODE: 0 = desligado) e estado máximo do processador (PROCTHROTTLEMAX, %)"
  powercfg /qh SCHEME_CURRENT SUB_PROCESSOR PERFBOOSTMODE
  powercfg /qh SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX
  "== Bateria (portátil?)"; Get-CimInstance Win32_Battery | Select-Object Name, BatteryStatus
  "== Exclusões do Defender"; (Get-MpPreference).ExclusionPath
  "== WSL"; wsl --version; wsl -l -v
  "== .wslconfig"; if (Test-Path "$env:USERPROFILE\.wslconfig") { Get-Content "$env:USERPROFILE\.wslconfig" } else { "(não existe: valores por omissão)" }
  "== Docker"; docker version; docker info
} *>&1 | Out-File -Encoding utf8 $out
Write-Host "Feito -> $out"
