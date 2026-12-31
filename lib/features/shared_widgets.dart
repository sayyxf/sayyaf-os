import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/design_tokens.dart';

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppTokens.s5),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).hintColor),
            const SizedBox(height: AppTokens.s3),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.s4, AppTokens.s5, AppTokens.s4, AppTokens.s2),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      );
}

/// Small dialog returning one text field per hint ('' allowed).
Future<List<String>?> showInputDialog(
  BuildContext context, {
  required String title,
  required List<String> hints,
  String confirmLabel = 'Save',
}) async {
  final controllers =
      hints.map((_) => TextEditingController()).toList();
  final result = await showDialog<List<String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < hints.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.s3),
                child: TextField(
                  controller: controllers[i],
                  decoration: InputDecoration(hintText: hints[i]),
                  minLines: 1,
                  maxLines: 3,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () =>
              Navigator.pop(ctx, controllers.map((c) => c.text.trim()).toList()),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  for (final c in controllers) {
    c.dispose();
  }
  return result;
}

Future<bool> showConfirmDialog(
    BuildContext context, String title, String body) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm')),
      ],
    ),
  );
  return ok ?? false;
}

void showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
