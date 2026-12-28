# Mesozoic

Survival 3D in cui si vive come un animale preistorico, pensato per Xiaomi TV Stick 4K con controller Bluetooth. La versione 0.4.1 è la prima fetta giocabile: un T. rex che caccia, mangia, beve e può morire, in una foresta con un lago e un branco di prede.

## Avvio sul PC
Aprire la cartella con Godot 4.8 e premere F5.

## Test automatici
`godot --headless --path . -s tests/run_tests.gd`

## Creazione dell'APK
Servono Godot 4.8 con i template Android, Java 17 o successivo, `apksigner`, `zipalign`, Python 3 e una chiave di firma. I dettagli sono in `TECHNICAL_ARCHITECTURE.md`; il comando è `tools/build_apk.sh`.

## Installazione sulla Stick
Con l'app Downloader: `github.com/ariccobello-git/mesozoic/raw/apk/mesozoic.apk`. I dettagli sono in `TESTING.md`.
