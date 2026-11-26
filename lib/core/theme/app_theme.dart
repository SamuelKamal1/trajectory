import 'package:material_ui/material_ui.dart';

/// Light and dark themes. The light scheme preserves the app's original
/// palette exactly (primary #00E1D2, grey-800 headings, grey-600 body text);
/// the dark scheme keeps the same seed so controls stay on-brand.
abstract class AppTheme {
  static const Color seed = Color.fromARGB(255, 0, 225, 210);

  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ).copyWith(
          primary: seed,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.grey.shade800,
          onSurfaceVariant: Colors.grey[600],
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(primary: seed, onPrimary: Colors.black);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF121212),
    );
  }
}
