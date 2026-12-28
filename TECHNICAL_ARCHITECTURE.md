# Architettura tecnica

| Scelta | Motivo |
|---|---|
| Godot 4.8 stabile, GDScript | Gratuito, open source, template Android inclusi |
| Renderer Compatibility (OpenGL ES 3) | Una recensione della seconda generazione segnala l'assenza di Vulkan |
| Solo `armeabi-v7a` | Le recensioni di entrambe le generazioni riportano un sistema a 32 bit |
| Interfaccia a 1080p, resa 3D scalabile | Permette di scendere a 720p senza sfocare i testi |

## Grafica per Mali-G31 (dalla 0.3.0)
- Shader propri in `shaders/`: luce e foschia sui vertici, rilievo per pixel solo sugli animali vicini. I materiali standard di Godot costavano da 3 a 9 FPS sulla Stick.
- Sole fermo: ombre degli alberi disegnate una volta in una mappa, che scurisce suolo, felci e animali. L'ombra degli animali è il corpo schiacciato sul terreno.
- Cielo come immagine su una cupola. La risoluzione 3D parte da 1080p e scende fino a 540p se i fotogrammi superano 37 ms per due controlli di fila; dopo 30 s fluidi riprova a salire; i testi restano a 1080p.
- La direzione del sole è scritta in tre punti (`light.gdshaderinc`, `world.gd`, `make_textures.py`): vanno cambiati insieme.

## Moduli
- `main.gd`: stati, comandi, telecamera, azioni, collisioni tra animali, salvataggio periodico.
- `world.gd`: terreno, piante in settori MultiMesh con versione semplificata da lontano, lago, cielo, mappa delle ombre, collisioni con tronchi e acqua, alberi abbattuti.
- `tools/make_textures.py`: crea tutte le texture (pelle, suolo, corteccia, fronde, cielo, ombra degli alberi).
- `dinosaur.gd`: animale generico con due livelli di dettaglio, pose e andatura procedurale; `rex.gd` e `edmontosaurus.gd` descrivono le specie, `animal_mesh.gd` ne costruisce il corpo.
- `prey.gd`: comportamento delle prede. `vitals.gd`: bisogni. `save_game.gd`: salvataggio con file temporaneo e versione.
- `benchmark.gd`: cinque scene fisse, tempi reali dei fotogrammi, dati del dispositivo.
- `ui.gd`, `text.gd`: schermate per TV e testi in due lingue.

## Catena di creazione dell'APK
1. Godot esporta con il template precompilato, senza Gradle.
2. `tools/tv_launcher.py` aggiunge la categoria `LEANBACK_LAUNCHER`, che Godot permette solo con Gradle, per mostrare l'app nella Home della TV.
3. `zipalign` e `apksigner` allineano e firmano.

Gli APK sono firmati con una chiave di prova, conservata fuori da Git. Se si cambia chiave bisogna disinstallare la versione precedente.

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
