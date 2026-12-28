# Test

## Eseguiti il 2026-12-28 (Linux, Godot 4.8)
- `tests/run_tests.gd`: 56 controlli superati (versione 0.4.1) senza schermo; la 0.4.0 anche con resa software a 1920x1080. Gli eventi del controller sono simulati.
- Schermate controllate a vista: menu, corsa, albero abbattuto, bevuta, caccia, morte, misura.
- APK 0.4.1: firma v2 e v3 valida, allineamento corretto, `armeabi-v7a`, Android 7 o successivo, categoria per la Home TV presente.

- Confronto con resa software tra 0.3.0 e 0.4.0, cinque animali: 61,1 e 60,8 ms a 540p, 91,2 e 99,0 ms a 1080p; chiamate di disegno da 77 a 58. È solo un indizio, la conferma spetta alla Stick.
- Sulla Stick: la 0.3.0 si installa, si avvia e in "Gioca" segna 30 FPS a 540p. Anche la 0.4.0 dà 30 FPS stabili a 540p (riferito dall'utente). La 0.4.1 non è ancora stata provata. Misure in `HARDWARE_COMPATIBILITY.md`.

## Da eseguire sulla Stick
1. **Installare Downloader** dal Play Store e consentirgli "Installa app sconosciute".
2. **Scrivere in Downloader** questo indirizzo, che porta sempre all'ultima versione pubblicata:
   `github.com/ariccobello-git/mesozoic/raw/apk/mesozoic.apk`
3. **Confermare l'installazione** e poi eliminare il file scaricato, se Downloader lo propone.
4. **Avviare Mesozoic** dalla Home o da Impostazioni, App.
5. **Scegliere "Misura le prestazioni"**, attendere circa un minuto e fotografare i risultati.
6. **Scegliere "Gioca"** con il controller Xbox collegato: levette, RT per correre, X per mordere, A per bere e mangiare, Y per ruggire, Menu per uscire. Vale anche il telecomando: frecce, OK, Indietro.
7. **Lasciare il gioco aperto 20 minuti** e confrontare gli FPS iniziali e finali.

### Alternativa dal PC con ADB
1. **Attivare il debug.** Impostazioni, Sistema, Informazioni: premere 7 volte OK su "Build". Poi in Opzioni sviluppatore attivare "Debug USB". I nomi possono variare.
2. **Leggere l'indirizzo IP** in Impostazioni, Rete e Internet, rete in uso. PC e Stick devono essere sulla stessa rete.
3. **Sul PC Windows** scaricare gratis Platform Tools da https://developer.android.com/tools/releases/platform-tools, estrarre lo zip e copiare l'APK nella stessa cartella. Aprire il terminale in quella cartella:
   ```
   .\adb connect INDIRIZZO_IP:5555
   .\adb install -r mesozoic-0.4.1.apk
   ```
   Al primo comando la TV chiede di autorizzare il PC. Se la connessione è rifiutata, attivare "Debug wireless", scegliere l'accoppiamento con codice e usare prima `.\adb pair IP:PORTA`, poi `.\adb connect` con la porta mostrata nella schermata principale del debug wireless.

## Problemi noti
- L'app potrebbe apparire nella Home con l'icona quadrata: manca il banner TV.
- La telecamera nasconde le foglie davanti all'animale, ma un tronco può ancora coprirlo per un momento.
- Non c'è ancora audio.

## Errori e cause
| Errore | Causa | Rimedio |
|---|---|---|
| T. rex nascosto dal pannello del menu | Guardando verso +Z la destra dello schermo è -X | Controllare sempre le inquadrature con una schermata |
| Esportazione rifiutata per pacchetti SDK mancanti | Godot controlla l'esistenza di cartelle che senza Gradle non usa | Crearle vuote, come descritto in `TECHNICAL_ARCHITECTURE.md` |
| Corpo del T. rex visto dall'interno | Ordine dei vertici invertito, nascosto prima dal disegno su due lati | Usare il disegno su due lati solo per le foglie |
| Chiusura improvvisa scegliendo una voce del menu (non a ogni avvio) | Il pulsante veniva eliminato durante il proprio segnale | Segnale differito; test ripetuto più volte |
| Da 3 a 9 FPS sulla Stick con la 0.2.0 | Materiali standard con luce, rilievo e foschia per pixel su una Mali-G31 | Shader propri; confrontare il peso con la versione precedente prima di consegnare |
| RAM a 0 e controller "virtual-search" nel rapporto | Su Android Godot non fornisce la RAM; la Stick espone dispositivi virtuali | RAM tolta dal rapporto (anche /proc/meminfo dava 0); nomi "virtual" esclusi |
| Frequenza video assurda nel rapporto | Senza monitor reale Godot restituisce un valore non valido | Limitata a zero |
| Si passava attraverso alberi e animali | Le collisioni erano rinviate e non dichiarate all'utente nella consegna | Tronchi, animali e carcasse solidi, con test dedicati |
| Lago invisibile | Superficie dell'acqua disegnata solo dal lato inferiore | Disegno su due lati; schermata dalla riva |
| Ombra scura sopra gli animali a terra | L'ombra schiacciata sul suolo finiva sopra il corpo sdraiato | Ombra spenta quando l'animale è a terra |
| Risoluzione ferma a 540p con 30 FPS stabili (causa probabile) | Bastavano 2 secondi lenti per scendere, senza mai risalire | Due controlli lenti di fila, scatti isolati esclusi, risalita dopo 30 s fluidi |
