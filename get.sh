#!/bin/bash
# get.sh — bootstrap do dev-stack: um comando leva a maquina do zero ate a
# pagina do instalador.
#
#   macOS:  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leonardozaneladias/dev-stack-get/main/get.sh)"
#   WSL2:   mesmo comando, dentro do Ubuntu (ou via get.ps1 no PowerShell)
#   (compat: a forma antiga `curl -fsSL .../get.sh | bash` continua funcionando)
#
# Argumentos extras vao para o install.sh:
#   /bin/bash -c "$(curl -fsSL .../get.sh)" -- --check    (o `--` e obrigatorio: vira o $0)
#   curl -fsSL .../get.sh | bash -s -- --check            (na forma pipe)
# O que ele faz: garante git (CLT no mac / apt no linux), autentica no GitHub
# (repo privado: chave SSH existente ou device flow do gh — codigo no browser),
# clona o repo e executa ./install.sh no terminal — no formato `bash -c "$(curl ...)"`
# o stdin ja e o tty (o script inteiro baixa ANTES de executar); com `curl | bash`
# o stdin e o pipe e o /dev/tty e religado (sem isso o instalador cairia no modo texto).
#
# FONTE CANONICA: installer/get.sh no repo dev-stack. A copia publica em
# leonardozaneladias/dev-stack-get e publicada por installer/get-publish.sh.
set -euo pipefail

REPO="${DEV_GET_REPO:-leonardozaneladias/dev-stack}"

say(){  printf '\033[36m›\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m!\033[0m %s\n' "$*"; }
die(){  printf '\033[31mx\033[0m %s\n' "$*" >&2; exit 1; }

os_kind(){ [ "$(uname -s)" = "Darwin" ] && echo darwin || echo linux; }

# destino do clone: DEV_STACK_DIR > clone ja existente > default por plataforma
dest_dir(){
  if [ -n "${DEV_STACK_DIR:-}" ]; then echo "$DEV_STACK_DIR"; return; fi
  local d
  for d in "$HOME/dev-stack" "$HOME/Projects/dev-stack"; do
    if [ -f "$d/install.sh" ] && [ -d "$d/.git" ]; then echo "$d"; return; fi
  done
  if [ "$(os_kind)" = darwin ]; then echo "$HOME/Projects/dev-stack"; else echo "$HOME/dev-stack"; fi
}

# macOS: git (e o python3 da GUI) vem do Command Line Tools
ensure_clt(){
  xcode-select -p >/dev/null 2>&1 && return 0
  say "Instalando o Command Line Tools da Apple (confirme na janela do sistema)..."
  xcode-select --install >/dev/null 2>&1 || true
  say "Aguardando a instalacao terminar — pode demorar alguns minutos."
  until xcode-select -p >/dev/null 2>&1; do sleep 5; done
}

ensure_linux_deps(){
  command -v git >/dev/null 2>&1 && command -v curl >/dev/null 2>&1 && return 0
  say "Instalando git e curl via apt (vai pedir a senha do sudo)..."
  sudo apt-get update -y && sudo apt-get install -y git curl ca-certificates
}

# ja existe chave SSH com acesso ao GitHub?
ssh_ok(){
  ssh -o BatchMode=yes -o ConnectTimeout=5 -T git@github.com 2>&1 \
    | grep -qi 'successfully authenticated'
}

GH=""
find_gh(){ command -v gh >/dev/null 2>&1 && GH="$(command -v gh)"; [ -n "$GH" ]; }

# baixa o binario oficial do gh (release publica, sem auth) num dir temporario
fetch_gh(){
  local tmp ver arch
  tmp="$(mktemp -d)"
  ver="$(curl -fsSL https://api.github.com/repos/cli/cli/releases/latest \
        | grep -m1 '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')"
  [ -n "$ver" ] || die "nao consegui descobrir a versao do gh (github.com fora do ar?)"
  say "Baixando o GitHub CLI v${ver} (so para autenticar e clonar)..."
  if [ "$(os_kind)" = darwin ]; then
    curl -fsSL "https://github.com/cli/cli/releases/download/v${ver}/gh_${ver}_macOS_universal.zip" -o "$tmp/gh.zip"
    unzip -q "$tmp/gh.zip" -d "$tmp"
  else
    case "$(uname -m)" in aarch64|arm64) arch=arm64;; *) arch=amd64;; esac
    curl -fsSL "https://github.com/cli/cli/releases/download/v${ver}/gh_${ver}_linux_${arch}.tar.gz" -o "$tmp/gh.tgz"
    tar -xzf "$tmp/gh.tgz" -C "$tmp"
  fi
  GH="$(find "$tmp" -type f -name gh | head -1)"
  [ -n "$GH" ] && [ -x "$GH" ] || die "download do gh falhou"
}

clone_repo(){
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  if ssh_ok; then
    say "Chave SSH do GitHub detectada — clonando via SSH."
    git clone "git@github.com:${REPO}.git" "$dest"
    return 0
  fi
  find_gh || fetch_gh
  if ! "$GH" auth status >/dev/null 2>&1; then
    say "Login no GitHub (o repo e privado): confirme o codigo no browser ou no celular."
    "$GH" auth login --hostname github.com --git-protocol https --web < /dev/tty
  fi
  "$GH" repo clone "$REPO" "$dest"
}

main(){
  say "dev-stack — bootstrap ($(os_kind))"
  if [ "$(os_kind)" = darwin ]; then ensure_clt; else ensure_linux_deps; fi
  local dest; dest="$(dest_dir)"
  case "$dest" in /mnt/*) warn "AVISO: $dest fica no disco do Windows — clone dentro do ext4 (~/) para ter performance/HMR.";; esac
  if [ -f "$dest/install.sh" ]; then
    say "Clone ja existe em $dest — seguindo para o instalador."
  else
    clone_repo "$dest"
  fi
  cd "$dest"
  # garante o terminal no stdin: no formato `bash -c "$(curl ...)"` ja e o tty
  # (vira no-op); com `curl | bash` o stdin e o pipe, e o install.sh detecta
  # TTY para abrir a GUI (e o modo texto precisa ler respostas)
  if ( : < /dev/tty ) 2>/dev/null; then
    exec ./install.sh "$@" < /dev/tty
  fi
  exec ./install.sh "$@"
}

# para os testes (bats): DEV_GET_SOURCED=1 carrega as funcoes sem executar
# (o exit e o fallback para source fora de funcao — shellcheck nao enxerga)
# shellcheck disable=SC2317
if [ "${DEV_GET_SOURCED:-0}" = "1" ]; then return 0 2>/dev/null || exit 0; fi
main "$@"
