import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

void main() {
  testWidgets('design tokens provide light and dark themes', (tester) async {
    expect(AppTokens.theme(Brightness.light).useMaterial3, isTrue);
    expect(AppTokens.theme(Brightness.dark).useMaterial3, isTrue);
    expect(kModules.length, 10);
    expect(kModules.map((m) => m.id).toSet().length, 10);
  });

  testWidgets('EmptyState renders its message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: EmptyState('Nothing here'))),
    );
    expect(find.text('Nothing here'), findsOneWidget);
  });
}
