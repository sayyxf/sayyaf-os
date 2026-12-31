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

/// The 14 modules (spec §4). `phase1` = fully working in this build;
/// others are registered in navigation with an honest roadmap screen.
class ModuleDef {
  const ModuleDef(this.id, this.title, this.icon, this.phase1, this.subtitle);
  final String id;
  final String title;
  final IconData icon;
  final bool phase1;
  final String subtitle;
}

const kModules = <ModuleDef>[
  ModuleDef('home', 'Home OS', Icons.home_rounded, true, 'Command centre'),
  ModuleDef('study', 'Study OS', Icons.school_rounded, true, 'Subjects, topics, revision'),
  ModuleDef('creator', 'Creator OS', Icons.video_call_rounded, true, 'Content pipeline'),
  ModuleDef('skill', 'Skill OS', Icons.code_rounded, true, 'Roadmaps tracked as topics*'),
  ModuleDef('money', 'Money OS', Icons.account_balance_wallet_rounded, true, 'LKR + 365-day challenge'),
  ModuleDef('life', 'Life OS', Icons.today_rounded, true, 'Tasks, habits, planner'),
  ModuleDef('deen', 'Deen OS', Icons.mosque_rounded, true, 'Prayer, Hijri, Dhikr'),
  ModuleDef('knowledge', 'Knowledge OS', Icons.lightbulb_rounded, true, 'Notes & references'),
  ModuleDef('focus', 'Focus OS', Icons.timer_rounded, true, 'Pomodoro & deep work'),
  ModuleDef('wellness', 'Wellness OS', Icons.favorite_rounded, true, 'Sleep, water, mood'),
  ModuleDef('files', 'File OS', Icons.folder_rounded, true, 'Local document records'),
  ModuleDef('journal', 'Journal OS', Icons.book_rounded, true, 'Private journal'),
  ModuleDef('ai', 'AI Command Centre', Icons.smart_toy_rounded, true, 'Offline rule assistant'),
  ModuleDef('settings', 'System Settings', Icons.settings_rounded, true, 'Profile, backup, privacy'),
];
