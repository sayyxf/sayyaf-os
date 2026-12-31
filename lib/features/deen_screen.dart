import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:sayyaf_os/core/prayer_times.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class DeenScreen extends StatelessWidget {
  const DeenScreen(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final now = DateTime.now();
        final times = calculatePrayerTimes(
            date: now,
            latitude: state.lat,
            longitude: state.lng,
            asrFactor: state.asrFactor);
        final (nextName, nextTime) = times.nextAfter(now);
        final countdown = nextTime.difference(now);
        final hijri = gregorianToHijri(now);
        final ramadan = nextRamadan(now);
        final ramadanIn = ramadan.difference(
            DateTime(now.year, now.month, now.day)).inDays;
        final today = dayIso(now);
        final doneToday = state.prayerLogs
            .where((p) => p['date'] == today)
            .map((p) => p['prayer'] as String)
            .toSet();

        final dhikr = state.dhikrLogs
            .where((d) => d['date'] == today)
            .toList();
        int dhikrCount(String phrase) {
          final row = dhikr.where((d) => d['phrase'] == phrase).toList();
          return row.isEmpty ? 0 : (row.first['count'] as num).toInt();
        }

        Future<void> bumpDhikr(String phrase, {int by = 1}) async {
          final next = dhikrCount(phrase) + by;
          await state.db.db.insert(
              'dhikr_logs', {'date': today, 'phrase': phrase, 'count': next},
              conflictAlgorithm: ConflictAlgorithm.replace);
          await state.load();
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Deen OS')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Next prayer: $nextName',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                            '${DateFormat('HH:mm').format(nextTime)} · in ${countdown.inHours}h ${countdown.inMinutes % 60}m'),
                        const SizedBox(height: 8),
                        Text(
                            'Hijri: ${hijri.day}/${hijri.month}/${hijri.year} AH\n'
                            'Ramadan begins in $ramadanIn day(s) (~${DateFormat('d MMM yyyy').format(ramadan)}). '
                            'Hijri dates may vary by moon-sighting convention.'),
                      ],
                    ),
                  ),
                ),
              ),
              const SectionTitle('Today\'s prayers (calculated)'),
              for (final (name, t) in times.ordered.where((p) => p.$1 != 'Sunrise'))
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: Checkbox(
                      value: doneToday.contains(name),
                      onChanged: (done) async {
                        if (done!) {
                          await state.db.db.insert('prayer_logs',
                              {'date': today, 'prayer': name},
                              conflictAlgorithm: ConflictAlgorithm.ignore);
                        } else {
                          await state.db.db.delete('prayer_logs',
                              where: 'date = ? AND prayer = ?',
                              whereArgs: [today, name]);
                        }
                        await state.load();
                      },
                    ),
                    title: Text(name),
                    trailing: Text(DateFormat('HH:mm').format(t),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                    '⚠️ Prayer times are calculated offline for ${state.lat.toStringAsFixed(2)}°, ${state.lng.toStringAsFixed(2)}° (Asia/Colombo, UTC+5:30) and can differ by a few minutes from your local mosque. Change location/method in Settings. Always prefer your mosque timetable. Adhan audio/notifications arrive in the next phase.'),
              ),
              const SectionTitle('Dhikr counter (today)'),
              for (final phrase in ['SubḥānAllāh', 'Alḥamdulillāh', 'Allāhu Akbar'])
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: Text(phrase,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium)),
                            Text('${dhikrCount(phrase)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final step in [1, 33, 99])
                              Padding(
                                padding:
                                    const EdgeInsets.only(right: 8),
                                child: FilledButton.tonal(
                                  onPressed: () =>
                                      bumpDhikr(phrase, by: step),
                                  child: Text('+$step'),
                                ),
                              ),
                            const Spacer(),
                            if (dhikrCount(phrase) > 0)
                              TextButton(
                                onPressed: () async {
                                  await state.db.db.delete('dhikr_logs',
                                      where: 'date = ? AND phrase = ?',
                                      whereArgs: [today, phrase]);
                                  await state.load();
                                },
                                child: const Text('Reset'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Quran (114 surahs, Arabic + Tamil + English), audio recitation, Qibla compass, 99 Names and verified Hadith collections are Phase 2 downloadable resources — this build does not fabricate any religious text.'),
              ),
            ],
          ),
        );
      },
    );
  }
}
