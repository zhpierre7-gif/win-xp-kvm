#!/usr/bin/env bash
# Baixa os instaladores que entram na VM pelo disco "payload" (unidade extra no XP).
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
mkdir -p "$PAYLOAD_DIR"

# Firefox 52.9.0 ESR = última versão que roda no Windows XP.
FF_URL="https://archive.mozilla.org/pub/firefox/releases/52.9.0esr/win32/pt-BR/Firefox%20Setup%2052.9.0esr.exe"
FF_SHA512_URL="https://archive.mozilla.org/pub/firefox/releases/52.9.0esr/SHA512SUMS"

if [[ ! -s "$PAYLOAD_DIR/ff.exe" ]]; then
  log "baixando Firefox 52.9.0 ESR pt-BR"
  curl -fL --progress-bar -o "$PAYLOAD_DIR/ff.exe.part" "$FF_URL"
  want="$(curl -fsSL "$FF_SHA512_URL" | grep ' win32/pt-BR/Firefox Setup 52.9.0esr.exe$' | cut -d' ' -f1)"
  got="$(sha512sum "$PAYLOAD_DIR/ff.exe.part" | cut -d' ' -f1)"
  [[ -n "$want" && "$want" == "$got" ]] || { rm -f "$PAYLOAD_DIR/ff.exe.part"; die "checksum do Firefox não confere"; }
  mv "$PAYLOAD_DIR/ff.exe.part" "$PAYLOAD_DIR/ff.exe"
fi
# spice-guest-tools 0.74 = driver de vídeo QXL + agente (resolução acompanha a janela). Versão com suporte a XP.
if [[ ! -s "$PAYLOAD_DIR/spice.exe" ]]; then
  log "baixando spice-guest-tools 0.74"
  curl -fL --progress-bar -o "$PAYLOAD_DIR/spice.exe.part" "https://www.spice-space.org/download/binaries/spice-guest-tools/spice-guest-tools-0.74.exe"
  mv "$PAYLOAD_DIR/spice.exe.part" "$PAYLOAD_DIR/spice.exe"
fi
log "payload pronto em $PAYLOAD_DIR"; ls -lh "$PAYLOAD_DIR"
