#!/bin/bash
# Monta os instaladores, para Apple Silicon e Intel, com a soma SHA-256 ao lado:
# build/Barrinha.dmg em português e build/Bluemark.dmg em inglês. O app dentro dos dois é o mesmo.
set -euo pipefail
cd "$(dirname "$0")"
export VERSAO="${VERSAO:-2.3.0}" UNIVERSAL=1
[ -n "${SEM_MONTAR:-}" ] || ./montar.sh
TEMP="$(mktemp -d)"; trap 'rm -rf "$TEMP"' EXIT

embalar() { # nome do volume, sufixo do fundo
  local raiz="$TEMP/$1"
  mkdir -p "$raiz/.background"
  ditto build/Barrinha.app "$raiz/Barrinha.app"
  ln -s /Applications "$raiz/Applications"
  tiffutil -cathidpicheck "recursos/instalador$2.png" "recursos/instalador$2@2x.png" -out "$raiz/.background/fundo.tiff" >/dev/null 2>&1
  # Posição dos ícones e fundo, gravados pelo Finder para um volume chamado "Barrinha".
  # "Bluemark" tem o mesmo tamanho, então dá para trocar o nome do volume sem quebrar o arquivo; o do app fica.
  perl -0pe "s/Barrinha(?!\\.app)/$1/g; my \$de = join '', map { \"\\0\$_\" } split //, 'Barrinha'; my \$para = join '', map { \"\\0\$_\" } split //, '$1'; s/\\Q\$de\\E(?!\\0\\.\\0a)/\$para/g" recursos/instalador.DS_Store > "$raiz/.DS_Store"
  hdiutil create -quiet -ov -volname "$1" -srcfolder "$raiz" -fs HFS+ -format ULFO "build/$1.dmg"
  hdiutil verify -quiet "build/$1.dmg"
  (cd build && shasum -a 256 "$1.dmg" | tee "$1.dmg.sha256")
}
embalar Barrinha ""
embalar Bluemark "-en"
