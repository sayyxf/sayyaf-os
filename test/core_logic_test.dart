import 'package:flutter_test/flutter_test.dart';
import 'package:sayyaf_os/core/prayer_times.dart';
import 'package:sayyaf_os/core/rule_ai.dart';
import 'package:sayyaf_os/core/savings_algorithm.dart';

void main() {
  group('365-day savings algorithm', () {
    test('default plan sums to exactly 100000 within 50..500', () {
      final plan = generateSavingsPlan();
      expect(plan.length, 365);
      expect(plan.fold<int>(0, (a, b) => a + b), 100000);
      expect(plan.every((a) => a >= 50 && a <= 500), isTrue);
    });

    test('is deterministic for a given seed', () {
      expect(generateSavingsPlan(seed: 7), generateSavingsPlan(seed: 7));
    });

    test('rejects unreachable targets', () {
      expect(() => generateSavingsPlan(target: 1000),
          throwsArgumentError);
      expect(() => generateSavingsPlan(target: 999999),
          throwsArgumentError);
    });

    test('rebalance preserves total and range', () {
      final plan = generateSavingsPlan();
      final changed = rebalancePlan(plan, 0, 500);
      expect(changed[0], 500);
      expect(changed.fold<int>(0, (a, b) => a + b), 100000);
      expect(changed.every((a) => a >= 50 && a <= 500), isTrue);
      final back = rebalancePlan(changed, 0, 50);
      expect(back.fold<int>(0, (a, b) => a + b), 100000);
    });

    test('rebalance rejects out-of-range amounts', () {
      final plan = generateSavingsPlan();
      expect(() => rebalancePlan(plan, 0, 10), throwsArgumentError);
      expect(() => rebalancePlan(plan, 0, 9999), throwsArgumentError);
    });
  });

  group('prayer times (Colombo, calculated)', () {
    final times = calculatePrayerTimes(
      date: DateTime(2026, 12, 31),
      latitude: 6.9271,
      longitude: 79.8612,
    );

    test('are in chronological order', () {
      final ordered = times.ordered.map((p) => p.$2).toList();
      for (var i = 1; i < ordered.length; i++) {
        expect(ordered[i].isAfter(ordered[i - 1]), isTrue,
            reason: '${ordered[i]} should be after ${ordered[i - 1]}');
      }
    });

    test('Fajr is early morning and Maghrib is evening', () {
      expect(times.fajr.hour, inInclusiveRange(4, 6));
      expect(times.maghrib.hour, inInclusiveRange(17, 19));
      expect(times.dhuhr.hour, inInclusiveRange(11, 13));
    });

    test('nextAfter returns a future prayer', () {
      final now = DateTime(2026, 12, 31, 3, 0);
      final (name, t) = times.nextAfter(now);
      expect(name, 'Fajr');
      expect(t.isAfter(now), isTrue);
      final late = times.nextAfter(DateTime(2026, 12, 31, 23, 59));
      expect(late.$1, 'Fajr');
      expect(late.$2.day, 1); // tomorrow (Jan 1)
      // Sunrise is not a prayer: after sunrise the next prayer is Dhuhr.
      final afterSunrise = times.nextAfter(DateTime(2026, 12, 31, 6, 30));
      expect(afterSunrise.$1, 'Dhuhr');
    });

    test('rejects invalid coordinates', () {
      expect(
          () => calculatePrayerTimes(
              date: DateTime(2026), latitude: 999, longitude: 0),
          throwsArgumentError);
    });
  });

  group('Hijri conversion (tabular arithmetic)', () {
    test('2024-03-11 is approximately 1 Ramadan 1445', () {
      final h = gregorianToHijri(DateTime(2024, 3, 11));
      expect(h.year, 1445);
      expect(h.month, 9);
      expect(h.day, inInclusiveRange(1, 2));
    });

    test('next Ramadan is in the future and within ~355 days', () {
      final from = DateTime(2026, 12, 31);
      final r = nextRamadan(from);
      expect(r.isAfter(from.subtract(const Duration(days: 1))), isTrue);
      expect(r.difference(from).inDays, lessThan(360));
      final h = gregorianToHijri(r);
      expect(h.month, 9);
      expect(h.day, inInclusiveRange(1, 2));
    });
  });

  group('rule-based AI', () {
    const ctx = AiContext(
      tasksDueToday: 2,
      openTasks: 5,
      studyPercent: 40,
      savingsSavedAmount: 12500,
      savingsTarget: 100000,
      focusMinutesToday: 50,
      nextPrayerLabel: 'Maghrib at 18:05',
    );
    const ai = RuleAiEngine();

    test('proposes a task action instead of executing it', () {
      final reply = ai.respond('add task: Revise ICT chapter 1', ctx);
      expect(reply.action?.type, AiActionType.createTask);
      expect(reply.action?.title, 'Revise ICT chapter 1');
    });

    test('summarises today from real context numbers', () {
      final reply = ai.respond("today's plan", ctx);
      expect(reply.text, contains('2'));
      expect(reply.text, contains('Maghrib'));
      expect(reply.action, isNull);
    });

    test('savings question reports only stored numbers', () {
      final reply = ai.respond('how are my savings?', ctx);
      expect(reply.text, contains('12500'));
      expect(reply.text, contains('100000'));
    });

    test('unknown questions do not fabricate answers', () {
      final reply = ai.respond('what is the capital of France?', ctx);
      expect(reply.text, contains("don't have a local AI model"));
      expect(reply.action, isNull);
    });
  });
}
