import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'screens/expense_form.dart';
import 'screens/movements.dart';
import 'screens/overview.dart';
import 'screens/settings.dart';
import 'screens/statistics.dart';
import 'storage.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final store = Store(await Storage.open());
  await store.load();
  runApp(SpesaVeloceApp(store: store));
}

class SpesaVeloceApp extends StatelessWidget {
  const SpesaVeloceApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            onGenerateTitle: (c) => S.of(c).appName,
            debugShowCheckedModeBanner: false,
            // "system" follows the phone: Italian if the phone is in Italian,
            // English otherwise.
            locale: store.language == 'system' ? null : Locale(store.language),
            supportedLocales: S.supportedLocales,
            localizationsDelegates: const [S.delegate, ...GlobalMaterialLocalizations.delegates],
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: ThemeMode.values.byName(store.themeMode),
            home: const HomeShell(),
          ),
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The app can stay open for days: on resume, record what became due.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      StoreScope.read(context).generateRecurring();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: switch (_tab) {
          0 => OverviewScreen(onSeeAll: () => setState(() => _tab = 1)),
          1 => const MovementsScreen(),
          2 => const StatisticsScreen(),
          _ => const SettingsScreen(),
        },
        floatingActionButton: _tab == 3
            ? null
            : FloatingActionButton.extended(
                onPressed: () => openExpenseForm(context),
                icon: const Icon(Icons.add),
                label: Text(s.addExpense),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: s.tabOverview),
            NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long),
                label: s.tabExpenses),
            NavigationDestination(
                icon: const Icon(Icons.insights_outlined),
                selectedIcon: const Icon(Icons.insights),
                label: s.tabStats),
            NavigationDestination(icon: const Icon(Icons.tune), label: s.tabManage),
          ],
        ),
      ),
    );
  }
}
