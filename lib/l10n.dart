import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'backup.dart';
import 'format.dart';
import 'models.dart';

/// Every text of the app, in English and Italian.
class S {
  const S(this.isIt);

  /// True for Italian, false for English.
  final bool isIt;

  static const supportedLocales = [Locale('en'), Locale('it')];
  static const delegate = _Delegate();

  static S of(BuildContext context) => Localizations.of<S>(context, S)!;

  String _(String en, String it) => isIt ? it : en;

  // Navigation and common actions
  String get appName => 'Spesa Veloce';
  String get tabOverview => _('Overview', 'Riepilogo');
  String get tabExpenses => _('Expenses', 'Movimenti');
  String get tabStats => _('Statistics', 'Statistiche');
  String get tabManage => _('Manage', 'Gestione');
  String get addExpense => _('Expense', 'Spesa');
  String get save => _('Save', 'Salva');
  String get cancel => _('Cancel', 'Annulla');
  String get delete => _('Delete', 'Elimina');
  String get undo => _('Undo', 'Annulla');
  String get previous => _('Previous', 'Precedente');
  String get next => _('Next', 'Successivo');
  String get clear => _('Clear', 'Cancella');
  String get today => _('Today', 'Oggi');
  String get yesterday => _('Yesterday', 'Ieri');
  String get recurringTag => _('recurring', 'ricorrente');

  String expenseCount(int n) =>
      n == 1 ? _('1 expense', '1 spesa') : _('$n expenses', '$n spese');

  // Names that depend on the language
  String categoryName(Category c) {
    if (c.name.isNotEmpty) return c.name;
    final names = defaultCategoryNames[c.id];
    return names == null ? c.id : names[isIt ? 1 : 0];
  }

  String method(PaymentMethod m) => isIt ? m.it : m.en;
  String frequency(Frequency f) => isIt ? f.it : f.en;

  // Comparisons
  String _month(int m) => isIt ? monthName(m).toLowerCase() : monthName(m);
  String delta(int pct, String versus, int before) =>
      '${pct > 0 ? '+' : ''}$pct% $versus (${euro(before)})';
  String vsFirstDays(int days, int month) => _(
      'vs the first $days days of ${_month(month)}',
      'rispetto ai primi $days giorni di ${_month(month)}');
  String vsMonth(int month) => _('vs ${_month(month)}', 'rispetto a ${_month(month)}');
  String vsSamePeriod(int year) =>
      _('vs the same period of $year', 'rispetto allo stesso periodo del $year');
  String vsYear(int year) => _('vs $year', 'rispetto al $year');
  String get nothingToCompare =>
      _('No earlier expenses to compare with', 'Nessuna spesa precedente con cui confrontare');

  // Budget
  String budgetLeft(int left, int budget) =>
      _('${euro(left)} left of ${euro(budget)}', 'Restano ${euro(left)} su ${euro(budget)}');
  String budgetOver(int over) =>
      _('Budget exceeded by ${euro(over)}', 'Budget superato di ${euro(over)}');
  String budgetNote(int budget) => _('Budget ${euroShort(budget)}', 'Budget ${euroShort(budget)}');

  // Overview
  String get spentThisMonth => _('Spent this month', 'Speso nel mese');
  String get noExpensesMonth => _('No expenses this month.\nTap "Expense" to add one.',
      'Nessuna spesa in questo mese.\nTocca "Spesa" per aggiungerne una.');
  String get dailyAverage => _('Daily average', 'Media al giorno');
  String get monthForecast => _('Month-end forecast', 'Previsione fine mese');
  String get highestExpense => _('Highest expense', 'Spesa più alta');
  String get monthTrend => _('This month so far', 'Andamento del mese');
  String get runningTotalByDay => _('Running total, day by day', 'Totale progressivo giorno per giorno');
  String get byCategory => _('By category', 'Per categoria');
  String get latestExpenses => _('Latest expenses', 'Ultime spese');
  String get seeAll => _('See all', 'Vedi tutte');
  String deleted(int cents) =>
      _('Expense of ${euro(cents)} deleted', 'Spesa di ${euro(cents)} eliminata');

  // Expenses list
  String get searchHint =>
      _('Search description, category or amount', 'Cerca descrizione, categoria o importo');
  String get period => _('Period', 'Periodo');
  String get category => _('Category', 'Categoria');
  String get methodLabel => _('Method', 'Metodo');
  String total(int cents) => _('Total ${euro(cents)}', 'Totale ${euro(cents)}');
  String get noExpensesFound => _('No expenses found.', 'Nessuna spesa trovata.');

  // Statistics
  String year(int y) => _('Year $y', 'Anno $y');
  String spentInYear(int y) => _('Spent in $y', 'Speso nel $y');
  String get statsEmpty => _('Charts will appear here once there are expenses this year.',
      'I grafici compariranno qui appena ci sono spese in questo anno.');
  String get monthlyAverage => _('Monthly average', 'Media al mese');
  String get priciestMonth => _('Most expensive month', 'Mese più caro');
  String get monthByMonth => _('Spending month by month', 'Spesa mese per mese');
  String get monthByMonthHint => _('The line shows the average. Tap a column for details.',
      'La linea indica la media. Tocca una colonna per il dettaglio.');
  String compareWith(int y) => _('Compared with $y', 'Confronto con il $y');
  String get runningTotal => _('Running total', 'Totale progressivo');
  String get tapForTrend => _('Tap to see the trend', "Tocca per vedere l'andamento");
  String get weekdays => _('Days of the week', 'Giorni della settimana');
  String get weekdaysHint => _('Total spent on each day', 'Totale speso in ciascun giorno');
  String get paymentMethod => _('Payment method', 'Metodo di pagamento');
  String get topExpenses => _('Highest expenses', 'Spese più alte');
  String get monthlyTable => _('Monthly table', 'Tabella mensile');

  // Category detail
  String totalIn(int y) => _('Total $y', 'Totale $y');
  String get noExpensesYear => _('No expenses this year.', 'Nessuna spesa in questo anno.');
  String get monthByMonthShort => _('Month by month', 'Mese per mese');
  String get lineIsAverage => _('The line shows the average', 'La linea indica la media');

  // Expense form
  String get newExpense => _('New expense', 'Nuova spesa');
  String get editExpense => _('Edit expense', 'Modifica spesa');
  String get duplicate => _('Duplicate', 'Duplica');
  String get amount => _('Amount', 'Importo');
  String get amountHint => '0${decimalSeparator}00';
  String get descriptionOptional => _('Description (optional)', 'Descrizione (facoltativa)');
  String get date => _('Date', 'Data');
  String get invalidAmount => _('Enter a valid amount, for example 12${decimalSeparator}50',
      'Inserisci un importo valido, ad esempio 12${decimalSeparator}50');
  String get chooseCategory => _('Choose a category', 'Scegli una categoria');

  // Recurring expenses
  String get recurringTitle => _('Recurring expenses', 'Spese ricorrenti');
  String get addRecurring => _('Recurring', 'Ricorrenza');
  String get recurringEmpty => _(
      'Rent, subscriptions, bills: add them here and they will be recorded automatically when due.',
      'Affitto, abbonamenti, bollette: aggiungili qui e verranno registrati da soli alla scadenza.');
  String nextDue(Frequency f, DateTime d) =>
      '${frequency(f)} · ${_('next', 'prossima')} ${dayLong(d)}';
  String paused(Frequency f) => '${frequency(f)} · ${_('paused', 'in pausa')}';
  String get newRecurring => _('New recurring expense', 'Nuova ricorrenza');
  String get editRecurring => _('Edit recurring expense', 'Modifica ricorrenza');
  String get deleteRecurringTitle => _('Delete the recurring expense?', 'Eliminare la ricorrenza?');
  String get deleteRecurringText => _('Expenses already recorded stay in the list.',
      'Le spese già registrate restano nei movimenti.');
  String get description => _('Description', 'Descrizione');
  String get descriptionHint => _('Rent', 'Affitto');
  String get firstDue => _('First due date', 'Prima scadenza');
  String get pastDueNote => _('Past due dates will be recorded right away.',
      'Le scadenze passate verranno registrate subito nei movimenti.');
  String get active => _('Active', 'Attiva');

  // Categories
  String get categoriesTitle => _('Categories and budgets', 'Categorie e budget');
  String get addCategory => _('Category', 'Categoria');
  String get noBudget => _('No budget', 'Nessun budget');
  String monthlyBudgetOf(int cents) =>
      _('Budget ${euro(cents)} a month', 'Budget ${euro(cents)} al mese');
  String get newCategory => _('New category', 'Nuova categoria');
  String get editCategory => _('Edit category', 'Modifica categoria');
  String get name => _('Name', 'Nome');
  String get budgetOptional => _('Monthly budget (optional)', 'Budget mensile (facoltativo)');
  String get color => _('Color', 'Colore');
  String get icon => _('Icon', 'Icona');
  String get enterName => _('Enter a name', 'Inserisci un nome');
  String get nameTaken =>
      _('A category with this name already exists', 'Esiste già una categoria con questo nome');
  String get invalidBudget => _('The budget is not a valid amount', 'Il budget non è un importo valido');
  String deleteCategoryTitle(String name) => _('Delete "$name"?', 'Eliminare "$name"?');
  String deleteCategoryText(int n, String other) => n == 0
      ? _('No expense uses it.', 'Nessuna spesa la usa.')
      : _('Its $n expenses will move to "$other".', 'Le sue $n spese passeranno ad "$other".');

  // Manage
  String get planning => _('Planning', 'Pianificazione');
  String get monthlyBudget => _('Monthly budget', 'Budget mensile');
  String get notSet => _('Not set', 'Non impostato');
  String categoriesCount(int n) => _('$n categories', '$n categorie');
  String activeCount(int n) => _('$n active', '$n attive');
  String get yourData => _('Your data', 'I tuoi dati');
  String get exportBackup => _('Export full backup', 'Esporta backup completo');
  String get exportBackupHint => _('JSON file with all your data', 'File JSON con tutti i dati');
  String lastBackup(DateTime d) => _('Last backup: ${dayLong(d)}', 'Ultimo backup: ${dayLong(d)}');
  String get exportCsv => _('Export expenses as CSV', 'Esporta spese in CSV');
  String get exportCsvHint => _('For Excel or Google Sheets', 'Per Excel o Fogli Google');
  String get import => _('Import', 'Importa');
  String get importHint => _('JSON backup or CSV', 'Backup JSON oppure CSV');
  String get wipeAll => _('Delete all data', 'Cancella tutti i dati');
  String get appearance => _('Appearance', 'Aspetto');
  String get themeSystem => _('System', 'Sistema');
  String get themeLight => _('Light', 'Chiaro');
  String get themeDark => _('Dark', 'Scuro');
  String get language => _('Language', 'Lingua');
  String get localOnlyNote => _(
      'Your data stays only on this phone: uninstalling the app deletes it, so export a backup now and then.',
      "I dati restano solo su questo telefono: disinstallando l'app si perdono, quindi esporta ogni tanto un backup.");
  String get budgetHelper => _('Leave empty to remove it', 'Lascia vuoto per toglierlo');
  String get invalidAmountShort => _('Invalid amount', 'Importo non valido');
  String get fileSaved => _('File saved', 'File salvato');
  String exportFailed(Object e) => _('Export failed: $e', 'Esportazione non riuscita: $e');
  String importFailed(Object e) => _('Import failed: $e', 'Importazione non riuscita: $e');
  String get importBackupTitle => _('Import backup', 'Importa backup');
  String importBackupText(int inFile, int current) => _(
      'The file contains $inFile expenses.\n\n'
          'Merge: adds only what is missing.\n'
          'Replace: deletes the current data ($current expenses) and loads the file.',
      'Il file contiene $inFile spese.\n\n'
          'Unisci: aggiunge solo ciò che manca.\n'
          'Sostituisci: cancella i dati attuali ($current spese) e carica quelli del file.');
  String get merge => _('Merge', 'Unisci');
  String get replace => _('Replace', 'Sostituisci');
  String restored(int n) => _('Data restored: $n expenses', 'Dati ripristinati: $n spese');
  String added(int n) => _('$n expenses added', '$n spese aggiunte');
  String get importCsvTitle => _('Import CSV', 'Importa CSV');
  String importCsvText(int found, List<int> bad) {
    final lines = '${bad.take(8).join(', ')}${bad.length > 8 ? '…' : ''}';
    return _('Found $found expenses. Those already present will not be duplicated.',
            'Trovate $found spese. Quelle già presenti non verranno duplicate.') +
        (bad.isEmpty
            ? ''
            : _('\n\n${bad.length} invalid lines will be skipped ($lines).',
                '\n\n${bad.length} righe non valide saranno ignorate ($lines).'));
  }

  String get wipeTitle => _('Delete all data?', 'Cancellare tutti i dati?');
  String wipeText(int n) => _(
      'This deletes $n expenses, the recurring expenses, your own categories and the budgets. '
          'It cannot be undone: export a backup first.',
      'Verranno eliminate $n spese, le ricorrenze, le categorie personali e i budget. '
          'Non si può annullare: esporta prima un backup.');
  String get wipeConfirm => _('Delete everything', 'Cancella tutto');
  String get wiped => _('Data deleted', 'Dati cancellati');

  String importError(ImportError e) => switch (e) {
        ImportError.notBackup => _('The file is not a Spesa Veloce backup.',
            'Il file non è un backup di Spesa Veloce.'),
        ImportError.newerVersion => _('The backup was made by a newer version of the app.',
            "Il backup è stato creato da una versione più recente dell'app."),
        ImportError.corrupt =>
          _('The backup is damaged or incomplete.', 'Il backup è danneggiato o incompleto.'),
        ImportError.empty => _('The file is empty.', 'Il file è vuoto.'),
        ImportError.missingColumns => _('The file needs at least the "Date" and "Amount" columns.',
            'Servono almeno le colonne "Data" e "Importo".'),
        ImportError.unreadable => _('The file cannot be read: it must be a UTF-8 JSON or CSV file.',
            'Il file non è leggibile: serve un JSON o CSV in UTF-8.'),
      };

  /// Column headers of the exported CSV.
  List<String> get csvHeaders => isIt
      ? const ['Data', 'Importo', 'Categoria', 'Descrizione', 'Metodo']
      : const ['Date', 'Amount', 'Category', 'Description', 'Method'];
}

class _Delegate extends LocalizationsDelegate<S> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => ['en', 'it'].contains(locale.languageCode);

  /// Also switches the number and date formats to the same language.
  @override
  Future<S> load(Locale locale) {
    final it = locale.languageCode == 'it';
    Intl.defaultLocale = it ? 'it_IT' : 'en_US';
    return SynchronousFuture(S(it));
  }

  @override
  bool shouldReload(_Delegate old) => false;
}
