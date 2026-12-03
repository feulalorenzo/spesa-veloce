# Spesa Veloce

App Flutter per Android e iPhone per tracciare le proprie spese durante l'anno. Funziona interamente in locale: nessun server e nessun account. Su Android la build di release non ha il permesso di accesso a Internet.

## Download

L'APK per Android si scarica dalla [pagina delle release](https://github.com/feulalorenzo/spesa-veloce/releases/latest), senza dover installare Flutter:

1. Scaricare `SpesaVeloce-1.0.apk` sul telefono e aprirlo.
2. Se Android lo blocca, consentire l'installazione da questa origine.
3. Premere **Installa**.

Per iPhone vedere [Installazione su iPhone](#installazione-su-iphone), da Windows o da Mac.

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

Non serve per usare l'app su Android: basta l'APK già pronto nella sezione [Download](#download).

### Android

```
flutter pub get
flutter build apk --release
```

L'APK viene creato in `build/app/outputs/flutter-apk/app-release.apk`.

La build locale è firmata con la chiave di debug del PC su cui viene compilata. Un APK firmato con una chiave diversa non si installa sopra la versione esistente: occorre esportare un backup, reinstallare l'app e importarlo.

#### Pubblicare una versione

Il workflow [Release Android](.github/workflows/android.yml) esegue i test, compila l'APK e lo allega a una release quando si pubblica un tag:

```
git tag v1.0
git push origin v1.0
```

Per firmare tutte le release con la stessa chiave, salvare il keystore di debug codificato in base64 nel secret `DEBUG_KEYSTORE_BASE64` del repository. Senza il secret ogni build usa una chiave temporanea e non si installa sopra la precedente.

### iOS

Il workflow [Build iOS](.github/workflows/ios.yml) compila l'app su un runner macOS e si avvia a mano:

1. Su GitHub aprire **Actions**, poi **Build iOS** e **Run workflow**.
2. A esecuzione terminata scaricare `SpesaVeloce-ipa` dalla sezione Artifacts della pagina Summary.
3. Estrarre lo zip, che contiene `SpesaVeloce.ipa`.

Su un Mac lo stesso passaggio si esegue con `flutter build ios --release --no-codesign`.

L'IPA non è firmato e va firmato prima dell'installazione.

## Installazione su iPhone

L'IPA prodotto da GitHub Actions non è firmato. [Sideloadly](https://sideloadly.io) lo firma con un Apple ID e lo installa sull'iPhone collegato con il cavo. Funziona sia da Windows sia da Mac e non richiede Flutter né Xcode.

Conviene usare l'Apple ID di chi userà l'iPhone: sarà la stessa persona a dover rinnovare la firma.

### Da Windows

1. Installare iTunes e iCloud dal sito Apple (non dal Microsoft Store) e [Sideloadly](https://sideloadly.io).
2. Collegare l'iPhone con il cavo, sbloccarlo e autorizzare il computer.
3. In Sideloadly caricare `SpesaVeloce.ipa`, selezionare l'iPhone, inserire il proprio Apple ID e premere **Start**.
4. Completare la [configurazione dell'iPhone](#configurazione-delliphone).

### Da Mac

1. Scaricare e installare [Sideloadly](https://sideloadly.io) per macOS. Al primo avvio concedere i permessi richiesti.
2. Collegare l'iPhone con il cavo, sbloccarlo e autorizzare il computer.
3. Trascinare `SpesaVeloce.ipa` nella finestra di Sideloadly, selezionare l'iPhone, inserire il proprio Apple ID e premere **Start**. Con la verifica in due passaggi viene chiesto anche il codice ricevuto sull'iPhone.
4. Al termine il log di Sideloadly deve finire con `Done`.
5. Completare la [configurazione dell'iPhone](#configurazione-delliphone).

### Configurazione dell'iPhone

1. Aprire l'app: iOS mostra un avviso che richiede la Modalità sviluppatore.
2. Attivare **Impostazioni > Privacy e sicurezza > Modalità sviluppatore**. La voce compare solo dopo aver installato la prima app firmata da uno sviluppatore: se prima non c'era, ora è in fondo all'elenco.
3. L'iPhone si riavvia. Dopo il riavvio confermare con **Attiva** e inserire il codice di sblocco.
4. In **Impostazioni > Generali > VPN e gestione dispositivo** selezionare l'Apple ID usato per firmare e premere **Autorizza**.

Su iOS 15 la Modalità sviluppatore non esiste e basta il punto 4.

### Rinnovo della firma

Con un Apple ID gratuito la firma dura 7 giorni, poi l'app non si apre più. Per rinnovarla ripetere l'installazione con lo stesso Apple ID: l'app viene sostituita e i dati restano. Non eliminare l'app dall'iPhone, perché eliminandola si perdono i dati; per sicurezza esportare periodicamente un backup.

Con un account Apple Developer a pagamento la firma dura un anno.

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
