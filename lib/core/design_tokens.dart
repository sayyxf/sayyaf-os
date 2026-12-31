import 'package:flutter/material.dart';

/// Central design tokens (spec §3.2). Widgets reference these, not literals.
class AppTokens {
  const AppTokens._();

  // Spacing scale (4-pt)
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;

  // Radius scale
  static const double rSmall = 8, rMedium = 12, rLarge = 16, rXl = 20;

  // Motion
  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animMed = Duration(milliseconds: 250);

  static const Color brandSeed = Color(0xFF0E7C66); // calm teal-green
  static const Color brandAccent = Color(0xFFC9A227); // restrained gold

  static ThemeData theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brandSeed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.dark
          ? const Color(0xFF101418)
          : const Color(0xFFF6F7F8),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rLarge),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(rMedium)),
        filled: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(rMedium)),
        ),
      ),
    );
  }
}

/// The kept modules (v1.1 streamlined set).
/// Removed in v1.1 after user-facing analysis: Creator OS, Skill OS
/// (duplicate of Study subjects), File OS (records-only, no picker),
/// Wellness OS (folded away — it was buried inside Focus), and the
/// Insights tab (its numbers already live on Home). Their tables remain
/// in the database for backup compatibility but have no UI.
class ModuleDef {
  const ModuleDef(this.id, this.title, this.icon, this.color, this.subtitle);
  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final String subtitle;
}

const kModules = <ModuleDef>[
  ModuleDef('home', 'Home', Icons.home_rounded, Color(0xFF0E7C66), 'Your day at a glance'),
  ModuleDef('life', 'Tasks & Habits', Icons.today_rounded, Color(0xFF7C5CFF), 'To-dos, priorities, streaks'),
  ModuleDef('study', 'Study', Icons.school_rounded, Color(0xFF2D9CDB), 'Subjects & topics'),
  ModuleDef('money', 'Money', Icons.account_balance_wallet_rounded, Color(0xFF27AE60), 'LKR + 365-day savings'),
  ModuleDef('deen', 'Deen', Icons.mosque_rounded, Color(0xFFC9A227), 'Prayer · Hijri · Dhikr'),
  ModuleDef('knowledge', 'Notes', Icons.lightbulb_rounded, Color(0xFFF2994A), 'Capture & find knowledge'),
  ModuleDef('journal', 'Journal', Icons.book_rounded, Color(0xFFEB5757), 'Private reflections'),
  ModuleDef('focus', 'Focus', Icons.timer_rounded, Color(0xFF56CCF2), 'Pomodoro timer'),
  ModuleDef('ai', 'AI Assistant', Icons.smart_toy_rounded, Color(0xFF9B51E0), 'Offline helper'),
  ModuleDef('settings', 'Settings', Icons.settings_rounded, Color(0xFF828282), 'Backup, theme, privacy'),
];

ModuleDef moduleById(String id) =>
    kModules.firstWhere((m) => m.id == id, orElse: () => kModules.first);
