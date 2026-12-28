#!/usr/bin/env bash
# Esporta l'APK di prova per Android TV. Richiede: GODOT, apksigner, zipalign, python3
# e le variabili GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER e _PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
"$GODOT" --headless --path . --export-release "Android TV" build/raw.apk
python3 tools/tv_launcher.py build/raw.apk build/unaligned.apk
zipalign -f -p 4 build/unaligned.apk build/aligned.apk
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
apksigner sign --ks "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" --ks-key-alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
	--ks-pass env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD --out "build/mesozoic-$version.apk" build/aligned.apk
apksigner verify --min-sdk-version 24 "build/mesozoic-$version.apk"
rm -f build/raw.apk* build/unaligned.apk build/aligned.apk "build/mesozoic-$version.apk.idsig"
ls -l "build/mesozoic-$version.apk"
