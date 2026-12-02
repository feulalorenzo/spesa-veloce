# Spesa Veloce

App Flutter per Android e iPhone per tracciare le proprie spese durante l'anno. Funziona interamente in locale: nessun server e nessun account. Su Android la build di release non ha il permesso di accesso a Internet.

## Funzionalità

**Riepilogo**
- Totale del mese e confronto con il mese precedente
- Avanzamento del budget mensile
- Media giornaliera e previsione di fine mese (dal giorno 5)
- Grafico progressivo del mese e spesa per categoria

**Movimenti**
- Elenco delle spese raggruppate per giorno
- Ricerca e filtri per periodo, categoria e metodo di pagamento
- Eliminazione con swipe e possibilità di annullare

**Statistiche**
- Spesa mese per mese con media
- Confronto progressivo con l'anno precedente
- Categorie con dettaglio dell'andamento
- Giorni della settimana, metodi di pagamento, spese più alte e tabella mensile

**Gestione**
- Budget mensile complessivo e per categoria
- Categorie personalizzabili (nome, icona, colore)
- Spese ricorrenti settimanali, mensili o annuali, registrate alla scadenza
- Tema chiaro, scuro o di sistema

## Dati, esportazione e importazione

I dati sono salvati in un database SQLite sul telefono. Su Android il backup automatico è disattivato; su iPhone il backup iCloud del dispositivo, se attivo, potrebbe includerli. Disinstallando l'app i dati vengono persi: conviene esportare periodicamente un backup.

| Formato | Contenuto | Importazione |
|---------|-----------|--------------|
| JSON | Backup completo: spese, categorie, ricorrenze, budget e tema | Unione ai dati presenti o sostituzione |
| CSV | Solo le spese | Aggiunge le spese mancanti, senza duplicati |

Il CSV esportato usa il punto e virgola come separatore e la virgola per i decimali. In importazione sono obbligatorie le colonne `Data` e `Importo`; `Categoria`, `Descrizione` e `Metodo` sono facoltative. Sono accettati i separatori `;`, `,` e tabulazione, e le date nei formati `2026-03-05` e `05/03/2026`.

```csv
Data;Importo;Categoria;Descrizione;Metodo
2026-03-05;12,50;Alimentari;Supermercato;Carta
```

## Requisiti

- Android 7.0 (API 24) o successivo, oppure iOS 15 o successivo
- Per compilare: Flutter 3.50 o successivo
  - Android: Android SDK 36
  - iOS: macOS con Xcode, oppure GitHub Actions

## Compilazione

### Android

```
flutter pub get
flutter build apk --release
```

L'APK viene creato in `build/app/outputs/flutter-apk/app-release.apk`.

La build di release è firmata con la chiave di debug del PC su cui viene compilata: un aggiornamento compilato su un altro PC non si installa sopra la versione esistente. In quel caso occorre esportare un backup, reinstallare l'app e importarlo.

### iOS

Il workflow [Build iOS](.github/workflows/ios.yml) compila l'app su un runner macOS e si avvia a mano:

1. Su GitHub aprire **Actions**, poi **Build iOS** e **Run workflow**.
2. A esecuzione terminata scaricare `SpesaVeloce-ipa` dalla sezione Artifacts della pagina Summary.
3. Estrarre lo zip, che contiene `SpesaVeloce.ipa`.

Su un Mac lo stesso passaggio si esegue con `flutter build ios --release --no-codesign`.

L'IPA non è firmato e va firmato prima dell'installazione.

## Installazione su iPhone da Windows

1. Installare iTunes e iCloud dal sito Apple (non dal Microsoft Store) e [Sideloadly](https://sideloadly.io).
2. Collegare l'iPhone con il cavo, sbloccarlo e autorizzare il computer.
3. In Sideloadly caricare `SpesaVeloce.ipa`, selezionare l'iPhone, inserire il proprio Apple ID e premere **Start**.
4. Sull'iPhone autorizzare lo sviluppatore in **Impostazioni > Generali > VPN e gestione dispositivo**.
5. Da iOS 16 attivare **Impostazioni > Privacy e sicurezza > Modalità sviluppatore** e riavviare.

Con un Apple ID gratuito la firma dura 7 giorni. Alla scadenza occorre reinstallare l'app sopra quella esistente con lo stesso Apple ID, senza eliminarla: eliminandola si perdono i dati.

## Test

```
flutter analyze
flutter test
```

## Struttura del progetto

```
lib/
  main.dart       avvio e navigazione
  models.dart     spese, categorie, ricorrenze
  storage.dart    database SQLite
  store.dart      stato dell'app
  stats.dart      calcoli delle statistiche
  backup.dart     esportazione e importazione JSON/CSV
  format.dart     importi e date
  theme.dart      colori, icone e tema
  widgets.dart    componenti condivisi e grafici
  screens/        schermate
test/             test della logica e del database
```

## Librerie principali

- `sqflite`: database locale
- `fl_chart`: grafici
- `file_picker`: selezione e salvataggio dei file
- `material_ui`: componenti dell'interfaccia
- `intl`: formati italiani di date e importi
