# Funções compartilhadas. Usado por run.sh e scripts/*.
log()  { printf '\033[1;36m[xp]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[xp] aviso:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[xp] erro:\033[0m %s\n' "$*" >&2; exit 1; }

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

load_config() {
  # shellcheck disable=SC1091
  source "$PROJECT_DIR/config.env"
  [[ -f "$PROJECT_DIR/config.local.env" ]] && source "$PROJECT_DIR/config.local.env"
  QMP_SOCK="$VM_DIR/qmp.sock"
  FLOPPY_DIR="$VM_DIR/floppy"
  return 0
}

# Garante que os binários necessários existem; senão tenta instalar (sudo).
ensure_deps() {
  local missing=0
  command -v qemu-system-x86_64 >/dev/null || missing=1
  command -v qemu-img >/dev/null || missing=1
  command -v python3 >/dev/null || missing=1
  if (( missing )); then
    warn "QEMU/python3 ausentes. Instalando via sudo..."
    if command -v pacman >/dev/null; then sudo pacman -S --needed --noconfirm qemu-desktop python
    elif command -v apt-get >/dev/null; then sudo apt-get install -y qemu-system-x86 qemu-utils python3
    elif command -v dnf >/dev/null; then sudo dnf install -y qemu-system-x86 qemu-img python3
    else die "gerenciador de pacotes desconhecido; instale qemu manualmente"; fi
  fi
  [[ -r /dev/kvm && -w /dev/kvm ]] || warn "/dev/kvm sem acesso: a VM rodará sem aceleração (lenta)."
  return 0
}

# Renderiza winnt.sif a partir do template para a pasta do disquete virtual.
render_unattend() {
  local xres="${RESOLUTION%x*}" yres="${RESOLUTION#*x}"
  mkdir -p "$FLOPPY_DIR"
  sed -e "s|@PRODUCT_KEY@|$XP_PRODUCT_KEY|" \
      -e "s|@COMPUTER_NAME@|$XP_COMPUTER_NAME|" \
      -e "s|@USER_NAME@|$XP_USER_NAME|" \
      -e "s|@ADMIN_PASSWORD@|${XP_ADMIN_PASSWORD:-*}|" \
      -e "s|@XRES@|$xres|" -e "s|@YRES@|$yres|" \
      "$PROJECT_DIR/unattend/winnt.sif.tpl" | sed 's/$/\r/' > "$FLOPPY_DIR/winnt.sif"
}
