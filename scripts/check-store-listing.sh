#!/usr/bin/env bash
# Regra da ficha da Microsoft Store (AGENTS.md, issue #237): os textos da ficha não citam produtos,
# projetos, marcas ou autores de terceiros. Os créditos ficam no app, no README e no THIRD_PARTY_NOTICES.md.
# Plataforma, hospedagem do código e licença (Windows, Microsoft, GitHub, MIT) são permitidos.
#
# Uso: scripts/check-store-listing.sh [arquivo...]
#   Sem argumentos, confere os arquivos de texto da ficha em store/ (os que existirem).
#   Arquivo com a marca "store-listing: desatualizado" é pulado (texto antigo, a ser substituído).
# Sai com 1 se achar algum nome da lista; imprime arquivo:linha: nome.
set -euo pipefail
cd "$(dirname "$0")/.."

# Nomes que a ficha não pode citar (comparação sem diferenciar maiúsculas, palavra inteira).
NAMES=(
  # produtos, projetos e tecnologias de terceiros
  MilkDrop Butterchurn Winamp Electron Chromium WebGL
  Spotify YouTube SoundCloud Uppbeat
  # autores de presets citados nos textos e nas capturas
  Geiss Flexi Martin Rovastar ORB Rocke stahlregen 'amandio c' mash0000
)
OUTDATED='store-listing: desatualizado'

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  files=()
  for f in store/listing/LISTING.md store/copy.json store/metadata.json; do
    [ -f "$f" ] && files+=("$f")
  done
fi

pattern="\\b($(IFS='|'; echo "${NAMES[*]}"))\\b"
fail=0
checked=0
for f in "${files[@]}"; do
  if grep -qF "$OUTDATED" "$f"; then
    echo "pulado (desatualizado): $f"
    continue
  fi
  checked=$((checked + 1))
  if hits=$(grep -nioP "$pattern" "$f"); then
    while IFS= read -r h; do echo "::error file=$f::$f:$h"; done <<<"$hits"
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "A ficha da Store cita nomes de terceiros (regra no AGENTS.md). Tire-os do texto; os créditos ficam no app e no README."
  exit 1
fi
echo "ok: $checked arquivo(s) da ficha sem nomes de terceiros"
