#!/bin/bash
# Monta o instalador: build/Barrinha.dmg, para Apple Silicon e Intel, e a soma SHA-256 ao lado.
set -euo pipefail
cd "$(dirname "$0")"
export VERSAO="${VERSAO:-2.1.0}" UNIVERSAL=1
./montar.sh
RAIZ="$(mktemp -d)"; trap 'rm -rf "$RAIZ"' EXIT
ditto build/Barrinha.app "$RAIZ/Barrinha.app"
ln -s /Applications "$RAIZ/Applications"
mkdir "$RAIZ/.background"
tiffutil -cathidpicheck recursos/instalador.png recursos/instalador@2x.png -out "$RAIZ/.background/fundo.tiff" >/dev/null 2>&1
# Posição dos ícones e fundo, gravados pelo Finder. Valem só para um volume chamado "Barrinha".
cp recursos/instalador.DS_Store "$RAIZ/.DS_Store"
hdiutil create -quiet -ov -volname Barrinha -srcfolder "$RAIZ" -fs HFS+ -format ULFO build/Barrinha.dmg
hdiutil verify -quiet build/Barrinha.dmg
(cd build && shasum -a 256 Barrinha.dmg | tee Barrinha.dmg.sha256)
