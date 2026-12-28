# Test

## Eseguiti il 2026-12-28 (Linux, Godot 4.8)
- `tests/run_tests.gd`: 24 controlli superati (versione 0.3.0) senza schermo e con resa software a 1920x1080. Gli eventi del controller sono simulati.
- Schermate controllate a vista: menu, gioco, ruggito, risultati.
- APK 0.3.0: firma v2 e v3 valida, allineamento corretto, `armeabi-v7a`, Android 7 o successivo, categoria per la Home TV presente.

- Confronto con resa software, stessa scena: 0.3.0 più veloce di 4,6 volte a 540p e di 5,3 volte a 1080p rispetto alla 0.2.0. È solo un indizio, la conferma spetta alla Stick.
- Sulla Stick: la 0.2.0 si installa con Downloader e si avvia, ma è troppo lenta. Misure in `HARDWARE_COMPATIBILITY.md`.

## Da eseguire sulla Stick
1. **Installare Downloader** dal Play Store e consentirgli "Installa app sconosciute".
2. **Scrivere in Downloader** questo indirizzo, che porta sempre all'ultima versione pubblicata:
   `github.com/ariccobello-git/mesozoic/raw/apk/mesozoic.apk`
3. **Confermare l'installazione** e poi eliminare il file scaricato, se Downloader lo propone.
4. **Avviare Mesozoic** dalla Home o da Impostazioni, App.
5. **Scegliere "Misura le prestazioni"**, attendere circa un minuto e fotografare i risultati.
6. **Scegliere "Gioca"** con il controller Xbox collegato: levette, RT, A, Menu.
7. **Lasciare il gioco aperto 20 minuti** e confrontare gli FPS iniziali e finali.

### Alternativa dal PC con ADB
1. **Attivare il debug.** Impostazioni, Sistema, Informazioni: premere 7 volte OK su "Build". Poi in Opzioni sviluppatore attivare "Debug USB". I nomi possono variare.
2. **Leggere l'indirizzo IP** in Impostazioni, Rete e Internet, rete in uso. PC e Stick devono essere sulla stessa rete.
3. **Sul PC Windows** scaricare gratis Platform Tools da https://developer.android.com/tools/releases/platform-tools, estrarre lo zip e copiare l'APK nella stessa cartella. Aprire il terminale in quella cartella:
   ```
   .\adb connect INDIRIZZO_IP:5555
   .\adb install -r mesozoic-0.3.0.apk
   ```
   Al primo comando la TV chiede di autorizzare il PC. Se la connessione è rifiutata, attivare "Debug wireless", scegliere l'accoppiamento con codice e usare prima `.\adb pair IP:PORTA`, poi `.\adb connect` con la porta mostrata nella schermata principale del debug wireless.

## Problemi noti
- L'app potrebbe apparire nella Home con l'icona quadrata: manca il banner TV.
- La telecamera non evita gli alberi e gli animali possono attraversarsi: le collisioni arrivano con la Fase 2.

## Errori e cause
| Errore | Causa | Rimedio |
|---|---|---|
| T. rex nascosto dal pannello del menu | Guardando verso +Z la destra dello schermo è -X | Controllare sempre le inquadrature con una schermata |
| Esportazione rifiutata per pacchetti SDK mancanti | Godot controlla l'esistenza di cartelle che senza Gradle non usa | Crearle vuote, come descritto in `TECHNICAL_ARCHITECTURE.md` |
| Corpo del T. rex visto dall'interno | Ordine dei vertici invertito, nascosto prima dal disegno su due lati | Usare il disegno su due lati solo per le foglie |
| Chiusura improvvisa scegliendo una voce del menu (non a ogni avvio) | Il pulsante veniva eliminato durante il proprio segnale | Segnale differito; test ripetuto più volte |
| Da 3 a 9 FPS sulla Stick con la 0.2.0 | Materiali standard con luce, rilievo e foschia per pixel su una Mali-G31 | Shader propri; confrontare il peso con la versione precedente prima di consegnare |
| RAM a 0 e controller "virtual-search" nel rapporto | Su Android Godot non fornisce la RAM; la Stick espone dispositivi virtuali | Lettura da /proc/meminfo; nomi "virtual" esclusi |
| Frequenza video assurda nel rapporto | Senza monitor reale Godot restituisce un valore non valido | Limitata a zero |
