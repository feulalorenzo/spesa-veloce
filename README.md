# Spesa Veloce

App Android in Flutter per tracciare le proprie spese durante l'anno. Funziona interamente in locale: nessun server, nessun account e nessun permesso di accesso a Internet nella build di release.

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

I dati sono salvati in un database SQLite sul telefono e il backup automatico di Android è disattivato. Disinstallando l'app i dati vengono persi: conviene esportare periodicamente un backup.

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

- Android 7.0 (API 24) o successivo
- Per compilare: Flutter 3.50 o successivo e Android SDK 36

## Compilazione

```
flutter pub get
flutter build apk --release
```

L'APK viene creato in `build/app/outputs/flutter-apk/app-release.apk`.

La build di release è firmata con la chiave di debug del PC su cui viene compilata: un aggiornamento compilato su un altro PC non si installa sopra la versione esistente. In quel caso occorre esportare un backup, reinstallare l'app e importarlo.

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
