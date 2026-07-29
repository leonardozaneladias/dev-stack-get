# get.ps1 - bootstrap do dev-stack no Windows via WSL2. EXPERIMENTAL.
#
#   irm https://raw.githubusercontent.com/leonardozaneladias/dev-stack-get/main/get.ps1 | iex
#
# O stack roda DENTRO do WSL2 (Ubuntu): este script instala o WSL2/Ubuntu se
# faltar e dispara o get.sh (bootstrap bash) dentro da distro. Guia completo:
# docs/install-windows.md no repo dev-stack.
#
# ASCII puro de proposito: o PowerShell 5.1 le UTF-8 sem BOM de forma errada.
# FONTE CANONICA: installer/get.ps1 no repo dev-stack (copia publica em
# leonardozaneladias/dev-stack-get, publicada por installer/get-publish.sh).
$ErrorActionPreference = 'Stop'
$GetSh = 'https://raw.githubusercontent.com/leonardozaneladias/dev-stack-get/main/get.sh'

function Say([string]$m){ Write-Host "> $m" -ForegroundColor Cyan }
function Warn([string]$m){ Write-Host "! $m" -ForegroundColor Yellow }

Say 'dev-stack - bootstrap (Windows/WSL2, experimental)'

# 1. wsl.exe existe? (Windows 10 2004+ / Windows 11)
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
  Warn 'WSL nao encontrado. Vou instalar (pede confirmacao de admin e um REINICIO).'
  wsl --install -d Ubuntu-24.04
  Warn 'Quando o Windows reiniciar, rode este mesmo comando de novo para continuar.'
  exit
}

# 2. alguma distro Ubuntu instalada? (saida do wsl vem em UTF-16 - tira os nulos)
$distros = @((wsl -l -q) -replace "`0", '' | Where-Object { $_ -match 'Ubuntu' })
if ($distros.Count -eq 0) {
  Say 'Instalando o Ubuntu 24.04 no WSL (defina usuario e senha quando ele pedir)...'
  wsl --install -d Ubuntu-24.04
  $distros = @((wsl -l -q) -replace "`0", '' | Where-Object { $_ -match 'Ubuntu' })
  if ($distros.Count -eq 0) {
    Warn 'Distro ainda nao apareceu. Se o Windows pediu reinicio, reinicie e rode de novo.'
    exit
  }
}
$distro = ($distros | Select-Object -First 1).Trim()

# 3. continua dentro do Ubuntu: o get.sh cuida de git, login GitHub, clone e
#    abre a pagina do instalador (o browser do Windows acessa via localhost)
#    DEV_GET_REPO (fork): repassado ao get.sh quando setado no PowerShell
#    ($env:DEV_GET_REPO = 'voce/dev-stack') - sanitizado, vira argv de bash.
Say "Continuando dentro do WSL ($distro) - responda os prompts ai..."
$repo = $env:DEV_GET_REPO
if ($repo -and $repo -match '^[a-zA-Z0-9._/-]+$') {
  wsl -d $distro -- bash -c "curl -fsSL $GetSh | DEV_GET_REPO=$repo bash"
} else {
  if ($repo) { Warn "DEV_GET_REPO invalido ('$repo') - usando o repo default" }
  wsl -d $distro -- bash -c "curl -fsSL $GetSh | bash"
}
