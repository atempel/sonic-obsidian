#!/usr/bin/env bash
# Teste do scripts/check-store-listing.sh: passa num texto limpo, falha num texto com nome da lista
# e pula um arquivo marcado como desatualizado.
set -uo pipefail
cd "$(dirname "$0")/.."
check=scripts/check-store-listing.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
ok=1

printf '# Listing\nTurns the music you play into light on Windows. Open source under the MIT license, code on GitHub.\nA flexible, martini-free text.\n' >"$tmp/clean.md"
printf '{"en": {"title": "Runs MilkDrop presets"}}\n' >"$tmp/dirty.json"
printf 'Presets by geiss and Amandio C.\n' >"$tmp/dirty.md"
printf '<!-- store-listing: desatualizado -->\nRuns MilkDrop presets through Butterchurn.\n' >"$tmp/outdated.md"

expect() { # expect <código esperado> <descrição> <arquivos...>
  local want=$1 desc=$2; shift 2
  "$check" "$@" >"$tmp/out" 2>&1; local got=$?
  if [ "$got" -eq "$want" ]; then echo "ok   $desc"; else echo "FALHA $desc (saída $got, esperado $want)"; cat "$tmp/out"; ok=0; fi
}

expect 0 'texto limpo passa' "$tmp/clean.md"
expect 1 'texto com nome da lista falha' "$tmp/dirty.json"
expect 1 'nome em minúsculas e com espaço falha' "$tmp/dirty.md"
expect 0 'arquivo marcado como desatualizado é pulado' "$tmp/outdated.md"
expect 1 'um arquivo sujo entre limpos falha' "$tmp/clean.md" "$tmp/dirty.md"
grep -q 'dirty.md:1:geiss' "$tmp/out" && echo 'ok   aponta arquivo, linha e nome' || { echo 'FALHA não apontou arquivo, linha e nome'; cat "$tmp/out"; ok=0; }

[ "$ok" -eq 1 ] && echo 'todos os testes passaram' || exit 1
