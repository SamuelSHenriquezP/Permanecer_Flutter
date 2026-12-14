#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
command -v flutter >/dev/null || { echo 'Instala Flutter y agrega flutter/bin al PATH.'; exit 1; }
platforms="${1:-android,web}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
flutter create --no-pub --platforms="$platforms" --org com.permanecer --project-name permanecer "$tmp/permanecer"
for item in android ios web windows macos linux .metadata .gitignore; do
  if [ -e "$tmp/permanecer/$item" ] && [ ! -e "$item" ]; then cp -R "$tmp/permanecer/$item" .; fi
done
if [ -f android/app/src/main/AndroidManifest.xml ]; then
  python3 - <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
if 'android:allowBackup=' not in s:s=s.replace('<application','<application android:allowBackup="false"',1)
s=s.replace('android:label="permanecer"','android:label="Permanecer"')
p.write_text(s)
PY
fi
flutter pub get
dart format lib test
echo 'Proyecto preparado. Ejecuta flutter run -d chrome o flutter run.'
