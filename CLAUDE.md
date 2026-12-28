# Regole operative

Il brief completo dell'utente è `PROJECT_MESOZOIC_Istruzioni_Claude.md` nella cartella condivisa del progetto. Qui c'è solo ciò che serve a ogni sessione.

- Contesto personale. Italiano, messaggi brevi, un solo agente, costo 0 €.
- Prima di lavorare leggere `SESSION_LOG.md` e la sezione "Errori e cause" di `TESTING.md`.
- Motore: Godot 4.8 stabile, GDScript, renderer Compatibility. L'APK deve contenere `armeabi-v7a`.
- Stati ammessi: Progettata, Implementata, Testata, Verificata sul dispositivo. L'ultimo vale solo dopo una prova sulla Stick dell'utente.
- Prima di consegnare: `tests/run_tests.gd` senza errori, poi `tools/build_apk.sh`.
- Ogni APK consegnato aumenta `config/version` in `project.godot` e `version/code` in `export_presets.cfg`.
- Ogni testo visibile va in `scripts/text.gd`, in italiano e inglese.
- Ogni risorsa esterna va registrata in `ASSET_LICENSES.md` prima di usarla.
- Mai chiavi o dati personali in Git.
