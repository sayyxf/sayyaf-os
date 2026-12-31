import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/deen_screen.dart';
import 'package:sayyaf_os/features/focus_screen.dart';
import 'package:sayyaf_os/features/journal_screen.dart';
import 'package:sayyaf_os/features/knowledge_screen.dart';
import 'package:sayyaf_os/features/life_screen.dart';
import 'package:sayyaf_os/features/money_screen.dart';
import 'package:sayyaf_os/features/settings_screen.dart';
import 'package:sayyaf_os/features/study_screen.dart';

Widget modulePage(AppState state, String id) {
  switch (id) {
    case 'study':
      return StudyScreen(state);
    case 'money':
      return MoneyScreen(state);
    case 'life':
      return LifeScreen(state);
    case 'deen':
      return DeenScreen(state);
    case 'knowledge':
      return KnowledgeScreen(state);
    case 'focus':
      return FocusScreen(state);
    case 'journal':
      return JournalScreen(state);
    case 'settings':
      return SettingsScreen(state);
    default:
      return StudyScreen(state);
  }
}

class ModulesScreen extends StatelessWidget {
  const ModulesScreen(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    const ids = [
      'life', 'study', 'money', 'deen', 'knowledge', 'journal', 'focus',
    ];
    return ListView(
      padding: const EdgeInsets.all(AppTokens.s4),
      children: [
        Text('Modules',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppTokens.s1),
        const Text('Only the important tools — tap to open.'),
        const SizedBox(height: AppTokens.s4),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppTokens.s3,
          crossAxisSpacing: AppTokens.s3,
          childAspectRatio: 1.25,
          children: [
            for (final id in ids)
              Builder(builder: (context) {
                final def = moduleById(id);
                return InkWell(
                  borderRadius: BorderRadius.circular(AppTokens.rLarge),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => modulePage(state, id))),
                  child: Container(
                    padding: const EdgeInsets.all(AppTokens.s4),
                    decoration: BoxDecoration(
                      color: def.color.withValues(alpha: 0.14),
                      borderRadius:
                          BorderRadius.circular(AppTokens.rLarge),
                      border: Border.all(
                          color: def.color.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppTokens.s2),
                          decoration: BoxDecoration(
                            color: def.color,
                            borderRadius:
                                BorderRadius.circular(AppTokens.rSmall),
                          ),
                          child: Icon(def.icon, color: Colors.white, size: 24),
                        ),
                        const Spacer(),
                        Text(def.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(def.subtitle,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ],
    );
  }
}
