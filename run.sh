#!/usr/bin/env bash
# Abre a VM Windows XP (QEMU/KVM) numa janela no seu display. Primeira execução instala sozinho.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"
load_config

usage() { cat <<U
uso: ./run.sh [opção]
  (sem opção)   instala (se o disco estiver vazio) e/ou inicia o Windows XP
  --reinstall   apaga o disco qcow2 e reinstala do zero
  --shot ARQ    salva um screenshot (PPM) da VM em execução
  --status      mostra o estado do disco/VM
  -h, --help    esta ajuda
U
}

# Disco "instalado" = o qcow2 já passou da cópia de arquivos do modo texto (>1 GiB usados).
disk_used_bytes() { [[ -f "$DISK_IMG" ]] && stat -c %s "$DISK_IMG" || echo 0; }
needs_install()   { (( $(disk_used_bytes) < 1073741824 )); }

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  --shot)    [[ -S "$QMP_SOCK" ]] || die "VM não está rodando"
             python3 -I "$PROJECT_DIR/scripts/qmp.py" "$QMP_SOCK" screendump "$(realpath -m "${2:?informe o arquivo}")"; exit 0 ;;
  --status)  [[ -f "$DISK_IMG" ]] && qemu-img info "$DISK_IMG" | grep -E 'virtual size|disk size'
             needs_install && echo "estado: instalação pendente" || echo "estado: instalado"
             [[ -S "$QMP_SOCK" ]] && echo "VM: rodando" || echo "VM: parada"; exit 0 ;;
  --reinstall) [[ -S "$QMP_SOCK" ]] && die "feche a VM antes"; rm -f "$DISK_IMG"; log "disco removido" ;;
  "") ;;
  *) usage; exit 1 ;;
esac

ensure_deps
[[ -S "$QMP_SOCK" ]] && die "a VM já está rodando ($QMP_SOCK)"
rm -f "$QMP_SOCK"
mkdir -p "$VM_DIR"
[[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]] || export DISPLAY=:0

INSTALL=0
if [[ ! -f "$DISK_IMG" ]]; then
  log "criando disco $DISK_IMG ($DISK_SIZE, qcow2 esparso)"
  qemu-img create -f qcow2 "$DISK_IMG" "$DISK_SIZE" >/dev/null
fi
needs_install && INSTALL=1

# Com remote-viewer: vídeo QXL + SPICE (resolução adaptativa). Sem ele: janela GTK do QEMU.
SPICE_SOCK="$VM_DIR/spice.sock"
if command -v remote-viewer >/dev/null; then
  USE_SPICE=1
  VIDEO_ARGS=(-vga qxl -display none
    -spice "unix=on,addr=$SPICE_SOCK,disable-ticketing=on,gl=off"
    -device virtio-serial-pci
    -chardev spicevmc,id=vdagent,name=vdagent
    -device virtserialport,chardev=vdagent,name=com.redhat.spice.0)
else
  USE_SPICE=0
  warn "remote-viewer não instalado (sudo pacman -S virt-viewer): usando janela GTK sem resolução adaptativa"
  VIDEO_ARGS=(-vga "$VGA" -display gtk,zoom-to-fit=off,grab-on-hover=on)
fi

ACCEL="kvm"; [[ -w /dev/kvm ]] || ACCEL="tcg"
args=(
  -name "$VM_NAME"
  -machine "pc,accel=$ACCEL"
  -cpu "$CPU_MODEL"
  -m "$RAM" -smp "$SMP"
  -rtc base=localtime
  "${VIDEO_ARGS[@]}"
  -drive "file=$DISK_IMG,if=ide,index=0,format=qcow2,cache=writeback"
  -boot order=cd,menu=off
  -usb -device usb-tablet
  -nic user,model=rtl8139
  -qmp "unix:$QMP_SOCK,server=on,wait=off"
)
# Pasta de instaladores vira um disco FAT somente leitura (unidade extra no XP).
if compgen -G "$PAYLOAD_DIR/*" >/dev/null; then
  args+=(-drive "file=fat:ro:$PAYLOAD_DIR,format=raw,if=ide,index=1,readonly=on")
fi
if pactl info >/dev/null 2>&1; then
  args+=(-audiodev pa,id=snd0 -device AC97,audiodev=snd0)
fi

if (( INSTALL )); then
  [[ -f "$ISO" ]] || die "ISO não encontrada: $ISO"
  render_unattend
  args+=(
    -drive "file=$ISO,media=cdrom,if=ide,index=2,readonly=on"
    -drive "file=fat:floppy:$FLOPPY_DIR,format=raw,if=floppy,readonly=on"
  )
  log "modo INSTALAÇÃO automática (pt-BR, sem perguntas) — leva ~15-25 min, não feche a janela"
  # Disco vazio cai no CD: aperta espaço no "Press any key to boot from CD".
  python3 -I "$PROJECT_DIR/scripts/qmp.py" "$QMP_SOCK" sendkeys 1 14 spc &
else
  log "iniciando Windows XP"
fi

trap 'rm -f "$QMP_SOCK" "$SPICE_SOCK"; kill $(jobs -p) 2>/dev/null || true' EXIT
rm -f "$SPICE_SOCK"
qemu-system-x86_64 "${args[@]}" &
QEMU_PID=$!
if (( USE_SPICE )); then
  # Janela do remote-viewer; fechar a janela desliga a VM (igual ao comportamento da janela GTK).
  for _ in $(seq 50); do [[ -S "$SPICE_SOCK" ]] && break; sleep 0.2; done
  remote-viewer --title "Windows XP" "spice+unix://$SPICE_SOCK" || true
  python3 -I "$PROJECT_DIR/scripts/qmp.py" "$QMP_SOCK" cmd quit >/dev/null 2>&1 || true
fi
wait "$QEMU_PID"
