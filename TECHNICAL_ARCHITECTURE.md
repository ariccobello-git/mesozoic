# Architettura tecnica

| Scelta | Motivo |
|---|---|
| Godot 4.8 stabile, GDScript | Gratuito, open source, template Android inclusi |
| Renderer Compatibility (OpenGL ES 3) | Una recensione della seconda generazione segnala l'assenza di Vulkan |
| Solo `armeabi-v7a` | Le recensioni di entrambe le generazioni riportano un sistema a 32 bit |
| Interfaccia a 1080p, resa 3D scalabile | Permette di scendere a 720p senza sfocare i testi |

## Moduli
- `main.gd`: stati, comandi, telecamera, movimento.
- `world.gd`: terreno, piante in settori MultiMesh con versione semplificata da lontano, luce.
- `tools/make_textures.py`: crea tutte le texture (pelle, suolo, corteccia, fronde, nuvole).
- `dinosaur.gd`: mesh con due livelli di dettaglio, con scheletro e andatura procedurale.
- `benchmark.gd`: quattro scene fisse, tempi reali dei fotogrammi, dati del dispositivo.
- `ui.gd`, `text.gd`: schermate per TV e testi in due lingue.

## Catena di creazione dell'APK
1. Godot esporta con il template precompilato, senza Gradle.
2. `tools/tv_launcher.py` aggiunge la categoria `LEANBACK_LAUNCHER`, che Godot permette solo con Gradle, per mostrare l'app nella Home della TV.
3. `zipalign` e `apksigner` allineano e firmano.

L'APK 0.1.0 è firmato con una chiave di prova, conservata fuori da Git. Se si cambia chiave bisogna disinstallare la versione precedente.

L'ambiente cloud non raggiunge `dl.google.com`: `apksigner`, `zipalign` e `adb` arrivano dai pacchetti Ubuntu, e le cartelle SDK `platforms/android-36` e `cmdline-tools/latest` sono vuote, perché Godot ne controlla solo l'esistenza. Gradle non è quindi utilizzabile lì; plugin Android nativi richiederebbero la compilazione sul PC.

## Rischi
| Rischio | Contromisura |
|---|---|
| GPU debole, soprattutto prima generazione | Misura prima di fissare la grafica; ombre e risoluzione regolabili |
| 2 GB di RAM, circa 1 GB libero secondo le recensioni | Risorse caricate per zona |
| Rallentamento da calore | Prova prolungata di 20 minuti |
| Verifica sviluppatori Android, estesa a tutti i paesi dal 2027 | Installazione via ADB o distribuzione limitata fino a 50 dispositivi, senza verifica d'identità |

## Pubblicazione
L'APK corrente è l'unico file del ramo `apk`, scaricabile con un indirizzo fisso da Downloader. Il ramo è separato da `main` per non appesantire il codice. Dall'ambiente cloud non si possono creare release GitHub.
