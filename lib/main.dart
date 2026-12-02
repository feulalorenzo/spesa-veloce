import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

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
  await initializeDateFormatting('it_IT');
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
            title: 'Spesa Veloce',
            debugShowCheckedModeBanner: false,
            locale: const Locale('it', 'IT'),
            supportedLocales: const [Locale('it', 'IT')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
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

  /// L'app può restare aperta per giorni: al rientro registra le scadenze.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      StoreScope.read(context).generateRecurring();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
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
                  label: const Text('Spesa'),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Riepilogo'),
              NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Movimenti'),
              NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Statistiche'),
              NavigationDestination(icon: Icon(Icons.tune), label: 'Gestione'),
            ],
          ),
        ),
      );
}
