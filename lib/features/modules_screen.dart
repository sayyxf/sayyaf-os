import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/creator_screen.dart';
import 'package:sayyaf_os/features/deen_screen.dart';
import 'package:sayyaf_os/features/files_screen.dart';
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
    case 'skill':
      return StudyScreen(state, title: 'Skill OS');
    case 'creator':
      return CreatorScreen(state);
    case 'money':
      return MoneyScreen(state);
    case 'life':
      return LifeScreen(state);
    case 'deen':
      return DeenScreen(state);
    case 'knowledge':
      return KnowledgeScreen(state);
    case 'focus':
    case 'wellness':
      return FocusScreen(state);
    case 'files':
      return FilesScreen(state);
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
    const visible = [
      'study', 'creator', 'skill', 'money', 'life', 'deen',
      'knowledge', 'focus', 'files', 'journal',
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
        const Text(
            '14 connected modules, one local database. Home, AI Assistant, Insights and Settings live in the bottom bar.'),
        const SizedBox(height: AppTokens.s4),
        for (final id in visible)
          Builder(builder: (context) {
            final def = kModules.firstWhere((m) => m.id == id);
            return Card(
              margin: const EdgeInsets.only(bottom: AppTokens.s3),
              child: ListTile(
                leading: CircleAvatar(child: Icon(def.icon, size: 20)),
                title: Text(def.title),
                subtitle: Text(def.subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => modulePage(state, id))),
              ),
            );
          }),
        const Card(
          child: ListTile(
            title: Text('About Skill OS'),
            subtitle: Text(
                'Skill roadmaps use the same subject/topic engine: add a subject like “Programming — Flutter” in Skill OS, then track lessons as topics.'),
          ),
        ),
      ],
    );
  }
}
