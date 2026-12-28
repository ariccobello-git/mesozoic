# Compatibilità hardware

La Stick dell'utente è di **prima generazione** (MiTV-AYFR0), identificata dalla prova del 2026-12-28. Esistono due generazioni.

| | Prima generazione | Seconda generazione |
|---|---|---|
| CPU | 4 Cortex-A35 (dichiarato) | 4 Cortex-A55 (dichiarato), fino a 2,5 GHz (stampa) |
| GPU | Mali-G31 MP2 (dichiarato) | Mali-G310 V2 (dichiarato) |
| RAM, memoria | 2 GB, 8 GB (dichiarato) | 2 GB, 8 GB (dichiarato) |
| Spazio libero | dato non chiaro nella recensione | circa 4 GB (recensione) |
| Sistema | Android TV 11 (dichiarato), 32 bit (recensione) | Google TV (dichiarato), Android 14 a 32 bit (recensione) |
| Vulkan | presente (recensione) | assente (recensione), presente nella scheda del chip |
| Processore | S905Y4 (recensione) o S805Y (CNX Software): le fonti non concordano | S905X5M (recensione) |

Xiaomi dichiara per la seconda generazione +80% di CPU e +150% di GPU.

## Controller
Le recensioni riportano il supporto ai gamepad Bluetooth. Xiaomi non garantisce la compatibilità con ogni marca. Il controller Xbox dell'utente è da verificare.

## Misure sul dispositivo
Stick dell'utente, 2026-12-28, versione 0.2.0 (foto della schermata Risultati). Mali-G31, OpenGL ES 3.2, Android 11, 32 bit, video 1920x1080 a 60 Hz, 1527 MB liberi.

| Scena 0.2.0 | FPS medi | 1% peggiore |
|---|---|---|
| 1080p, un animale | 4,8 | 4,5 |
| 1080p, 12 animali, foresta | 3,2 | 3,1 |
| 1080p, foresta con ombre | 2,8 | 2,7 |
| 720p, foresta con ombre | 5,6 | 5,4 |
| 540p, foresta senza ombre | 8,9 | 5,3 |

Confronto tra le due righe con ombre: circa 155 ns per pixel più 36 ms fissi per fotogramma. Il limite è il costo per pixel.

| Scena 0.3.0 | FPS medi | 1% peggiore |
|---|---|---|
| 540p, foresta e animali | 33,5 | 23,5 |
| 720p, foresta e animali | 29,3 | 19,6 |
| 1080p, foresta e animali | 27,7 | 23,2 |
| 720p, un animale | 30,0 | 20,3 |
| 720p, senza piante | 38,3 | 27,6 |

Il costo per pixel è ora piccolo (circa 4 ns). Pesano 26-28 ms fissi per fotogramma, di cui circa 8 per le piante. Abbassare la risoluzione aiuta poco: per questo la 0.4.0 parte da 1080p.

Versione 0.4.0 in "Gioca": 30 FPS stabili a 540p (riferito dall'utente, 2026-12-28).
Il controller Xbox non era collegato: resta da provare.

## Fonti
- Xiaomi, prima generazione: https://www.mi.com/it/product/xiaomi-tv-stick-4k/specs/
- Xiaomi, seconda generazione: https://www.mi.com/it/product/xiaomi-tv-stick-4k-2nd-gen/specs/
- CNX Software: https://www.cnx-software.com/2025/07/24/xiaomi-tv-stick-4k-2nd-gen-a-quad-core-cortex-a55-tv-stick-with-google-tv/
- Recensione prima generazione: https://androidpctv.com/xiaomi-tv-stick-4k-review/
- Recensione seconda generazione: https://androidpctv.com/xiaomi-tv-stick-4k-2nd-gen-review/
- Controller, FAQ Xiaomi: https://www.mi.com/uk/support/faq/details/KA-543998/
- Verifica sviluppatori: https://developer.android.com/developer-verification/guides
