#!/bin/bash
# Compila e monta a Barrinha.app em ./build. Com --instalar, copia para ~/Applications.
# UNIVERSAL=1 compila para Apple Silicon e Intel. VERSAO=x.y.z muda o número da versão.
set -euo pipefail
cd "$(dirname "$0")"
VERSAO="${VERSAO:-2.3.0}"
ARQ=(); [ -n "${UNIVERSAL:-}" ] && ARQ=(--arch arm64 --arch x86_64)
swift build -c release --product Barrinha ${ARQ[@]+"${ARQ[@]}"}
APP=build/Barrinha.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release ${ARQ[@]+"${ARQ[@]}"} --show-bin-path)/Barrinha" "$APP/Contents/MacOS/"
if [ ! -f recursos/Barrinha.icns ]; then
  mkdir -p build/Barrinha.iconset
  swift recursos/icone.swift build/Barrinha.iconset
  iconutil -c icns build/Barrinha.iconset -o recursos/Barrinha.icns
fi
cp recursos/Barrinha.icns recursos/regras.json recursos/rules.json "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>ai.saraiva.barrinha</string>
<key>CFBundleName</key><string>Barrinha</string>
<key>CFBundleDisplayName</key><string>Barrinha</string>
<key>LSHasLocalizedDisplayName</key><true/>
<key>CFBundleExecutable</key><string>Barrinha</string>
<key>CFBundleIconFile</key><string>Barrinha</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSAO</string>
<key>CFBundleVersion</key><string>$VERSAO</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSRemindersFullAccessUsageDescription</key><string>Para salvar as promessas que você marcar como lembretes.</string>
</dict></plist>
P
# O mesmo app nas duas línguas: Barrinha em português, Bluemark nas outras.
for x in "pt|Barrinha|Para salvar as promessas que você marcar como lembretes." "en|Bluemark|To save the promises you mark as reminders."; do
  IFS='|' read -r l n t <<< "$x"; mkdir -p "$APP/Contents/Resources/$l.lproj"
  printf '"CFBundleDisplayName" = "%s";\n"CFBundleName" = "%s";\n"NSRemindersFullAccessUsageDescription" = "%s";\n' "$n" "$n" "$t" > "$APP/Contents/Resources/$l.lproj/InfoPlist.strings"
done
plutil -lint -s "$APP/Contents/Info.plist" "$APP"/Contents/Resources/*.lproj/InfoPlist.strings
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
if [ "${1:-}" = "--instalar" ]; then
  pkill -x Barrinha || true
  mkdir -p ~/Applications; rm -rf ~/Applications/Barrinha.app
  ditto "$APP" ~/Applications/Barrinha.app
  echo "Instalada em ~/Applications/Barrinha.app"
fi
