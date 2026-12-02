import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// Colori dei grafici: un solo accento, grigio per il confronto.
class Viz {
  const Viz._(this.dark);
  final bool dark;

  static Viz of(BuildContext c) =>
      Viz._(Theme.of(c).brightness == Brightness.dark);

  Color get surface => dark ? const Color(0xFF191919) : const Color(0xFFFFFFFF);
  Color get page => dark ? const Color(0xFF0B0B0B) : const Color(0xFFF9F9F9);
  Color get ink => dark ? const Color(0xFFEFEFEF) : const Color(0xFF191919);
  Color get ink2 => dark ? const Color(0xFF9C9C9C) : const Color(0xFF666666);
  Color get grid => dark ? const Color(0xFF303030) : const Color(0xFFE7E7E7);
  Color get muted => dark ? const Color(0xFF6A6A6A) : const Color(0xFFB0B0B0);
  Color get accent => dark ? const Color(0xFF338CED) : const Color(0xFF257DE0);
  Color get good => dark ? const Color(0xFF53C556) : const Color(0xFF006C10);
  Color get critical => const Color(0xFFDC3C3D);
  Color get warning => const Color(0xFFFBB315);

  Color slot(int i) => (dark ? _dark : _light)[i % 8];

  static const _light = [
    Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894), Color(0xFFF2A600),
    Color(0xFFEE7FAC), Color(0xFF008A17), Color(0xFF6A4CE2), Color(0xFFEC4647),
  ];
  static const _dark = [
    Color(0xFF338CED), Color(0xFFE76624), Color(0xFF00A888), Color(0xFFD28E05),
    Color(0xFFE24D8B), Color(0xFF0AAC23), Color(0xFF9887EF), Color(0xFFEB6263),
  ];
}

const categoryIcons = <String, IconData>{
  'cart': Icons.shopping_cart_outlined,
  'home': Icons.home_outlined,
  'food': Icons.restaurant_outlined,
  'car': Icons.directions_car_outlined,
  'health': Icons.favorite_outline,
  'movie': Icons.movie_outlined,
  'bag': Icons.shopping_bag_outlined,
  'flight': Icons.flight_outlined,
  'subs': Icons.subscriptions_outlined,
  'coffee': Icons.local_cafe_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'bus': Icons.directions_bus_outlined,
  'pets': Icons.pets_outlined,
  'child': Icons.child_care_outlined,
  'sport': Icons.fitness_center_outlined,
  'school': Icons.school_outlined,
  'gift': Icons.card_giftcard_outlined,
  'phone': Icons.phone_android_outlined,
  'game': Icons.sports_esports_outlined,
  'tools': Icons.build_outlined,
  'bolt': Icons.bolt_outlined,
  'tax': Icons.account_balance_outlined,
  'beauty': Icons.spa_outlined,
  'other': Icons.category_outlined,
};

IconData categoryIcon(Category c) => categoryIcons[c.icon] ?? Icons.category_outlined;

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final v = Viz._(dark);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF257DE0),
    brightness: b,
  ).copyWith(surface: v.page, onSurface: v.ink, onSurfaceVariant: v.ink2);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: v.page,
    appBarTheme: AppBarTheme(
      backgroundColor: v.page,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: v.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: v.grid),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: v.surface),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
