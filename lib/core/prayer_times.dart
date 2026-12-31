import 'dart:math' as math;

/// Offline prayer-time calculation (NOAA solar approximation).
///
/// These are *calculated* times. They may differ by a few minutes from a
/// local mosque timetable — the UI says so and allows manual offsets.
/// This class never claims universal exactness.
class PrayerTimes {
  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;

  List<(String, DateTime)> get ordered => [
        ('Fajr', fajr),
        ('Sunrise', sunrise),
        ('Dhuhr', dhuhr),
        ('Asr', asr),
        ('Maghrib', maghrib),
        ('Isha', isha),
      ];

  /// Next prayer (including tomorrow's Fajr) after [now].
  /// Sunrise is *not* a prayer, so it is skipped here (it is still
  /// shown in the timetable).
  (String, DateTime) nextAfter(DateTime now) {
    for (final (name, t) in ordered) {
      if (name == 'Sunrise') continue;
      if (t.isAfter(now)) return (name, t);
    }
    return ('Fajr', fajr.add(const Duration(days: 1)));
  }
}

double _rad(double d) => d * math.pi / 180.0;
double _deg(double r) => r * 180.0 / math.pi;

/// Sun declination (rad) and equation of time (minutes) for a day-of-year.
({double decl, double eqTimeMin}) _sunPosition(int dayOfYear) {
  final g = 2 * math.pi / 365 * (dayOfYear - 1);
  final eqTimeMin = 229.18 *
      (0.000075 +
          0.001868 * math.cos(g) -
          0.032077 * math.sin(g) -
          0.014615 * math.cos(2 * g) -
          0.040849 * math.sin(2 * g));
  final decl = 0.006918 -
      0.399912 * math.cos(g) +
      0.070257 * math.sin(g) -
      0.006758 * math.cos(2 * g) +
      0.000907 * math.sin(2 * g) -
      0.002697 * math.cos(3 * g) +
      0.00148 * math.sin(3 * g);
  return (decl: decl, eqTimeMin: eqTimeMin);
}

DateTime _atMinutes(DateTime date, double minutes) {
  final base = DateTime(date.year, date.month, date.day);
  return base.add(Duration(minutes: minutes.round()));
}

PrayerTimes calculatePrayerTimes({
  required DateTime date,
  required double latitude,
  required double longitude,
  double tzOffsetHours = 5.5,
  double fajrAngle = 18,
  double ishaAngle = 17,
  int asrFactor = 1, // 1 = standard, 2 = Hanafi
  Map<String, int> offsetsMinutes = const {},
}) {
  if (latitude < -90 || latitude > 90) {
    throw ArgumentError('latitude out of range');
  }
  if (longitude < -180 || longitude > 180) {
    throw ArgumentError('longitude out of range');
  }
  final dayOfYear = DateTime(date.year, date.month, date.day)
      .difference(DateTime(date.year))
      .inDays;
  final sun = _sunPosition(dayOfYear);
  final latRad = _rad(latitude);

  // Solar noon in local minutes.
  final noonMin = 720 - 4 * longitude - sun.eqTimeMin + tzOffsetHours * 60;

  double hourAngleMinutes(double altitudeDeg) {
    final alt = _rad(altitudeDeg);
    var cosH = (math.sin(alt) - math.sin(latRad) * math.sin(sun.decl)) /
        (math.cos(latRad) * math.cos(sun.decl));
    cosH = cosH.clamp(-1.0, 1.0);
    return _deg(math.acos(cosH)) * 4; // 1 degree = 4 minutes
  }

  // Asr altitude: arccot(factor + tan(|lat - decl|))
  final asrAltDeg = _deg(math.atan(
      1 / (asrFactor + math.tan((latRad - sun.decl).abs()))));

  DateTime at(String name, double minutes) {
    final off = offsetsMinutes[name] ?? 0;
    return _atMinutes(date, minutes + off);
  }

  final sunriseMin = noonMin - hourAngleMinutes(-0.833);
  return PrayerTimes(
    fajr: at('Fajr', noonMin - hourAngleMinutes(-fajrAngle)),
    sunrise: at('Sunrise', sunriseMin),
    dhuhr: at('Dhuhr', noonMin),
    asr: at('Asr', noonMin + hourAngleMinutes(asrAltDeg)),
    maghrib: at('Maghrib', noonMin + hourAngleMinutes(-0.833)),
    isha: at('Isha', noonMin + hourAngleMinutes(-ishaAngle)),
  );
}

// ---------------------------------------------------------------------------
// Hijri calendar (tabular arithmetic) — pure integer arithmetic, offline.
// Hijri dates can differ by a day according to moon-sighting convention;
// callers must present it that way.
// ---------------------------------------------------------------------------

int _gregorianToJdn(int y, int m, int d) {
  final a = (14 - m) ~/ 12;
  final y2 = y + 4800 - a;
  final m2 = m + 12 * a - 3;
  return d +
      ((153 * m2 + 2) ~/ 5) +
      365 * y2 +
      y2 ~/ 4 -
      y2 ~/ 100 +
      y2 ~/ 400 -
      32045;
}

DateTime _jdnToGregorian(int jdn) {
  // Fliegel–Van Flandern
  var l = jdn + 68569;
  final n = (4 * l) ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = (4000 * (l + 1)) ~/ 1461001;
  l = l - (1461 * i) ~/ 4 + 31;
  final j = (80 * l) ~/ 2447;
  final day = l - (2447 * j) ~/ 80;
  l = j ~/ 11;
  final month = j + 2 - 12 * l;
  final year = 100 * (n - 49) + i + l;
  return DateTime(year, month, day);
}

typedef HijriDate = ({int year, int month, int day});

/// Tabular (arithmetic) Islamic calendar. Anchor: 1 Muharram 1 AH =
/// JDN 1948440 (= 19 Jul 622 Gregorian). Leap years in each 30-year cycle:
/// 2,5,7,10,13,16,18,21,24,26,29 (355-day years). This matches the civil
/// calendar exactly (e.g. 2024-03-11 = 1 Ramadan 1445) and may differ by a
/// day from moon-sighting calendars — the UI states that.
const _hijriLeapYears = {2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29};
bool _isHijriLeap(int y) => _hijriLeapYears.contains(((y - 1) % 30) + 1);
int _hijriDaysInYear(int y) => _isHijriLeap(y) ? 355 : 354;
int _hijriMonthLength(int y, int m) {
  if (m == 12) return _isHijriLeap(y) ? 30 : 29;
  return m.isOdd ? 30 : 29;
}

int _daysBeforeHijriYear(int y) {
  var days = 0;
  for (var k = 1; k < y; k++) {
    days += _hijriDaysInYear(k);
  }
  return days;
}

int _daysBeforeHijriMonth(int y, int m) {
  var days = 0;
  for (var k = 1; k < m; k++) {
    days += _hijriMonthLength(y, k);
  }
  return days;
}

HijriDate gregorianToHijri(DateTime date) {
  final jd = _gregorianToJdn(date.year, date.month, date.day);
  var total = jd - 1948440;
  var year = total ~/ 355 + 1;
  while (_daysBeforeHijriYear(year) > total) {
    year--;
  }
  while (_daysBeforeHijriYear(year + 1) <= total) {
    year++;
  }
  var rem = total - _daysBeforeHijriYear(year);
  var month = 1;
  while (rem >= _hijriMonthLength(year, month)) {
    rem -= _hijriMonthLength(year, month);
    month++;
  }
  return (year: year, month: month, day: rem + 1);
}

int _hijriToJdn(int y, int m, int d) =>
    1948440 + _daysBeforeHijriYear(y) + _daysBeforeHijriMonth(y, m) + d - 1;

/// Next 1 Ramadan (Gregorian date) on/after [from].
DateTime nextRamadan(DateTime from) {
  final h = gregorianToHijri(from);
  var jdn = _hijriToJdn(h.year, 9, 1);
  var ramadan = _jdnToGregorian(jdn);
  final fromDay = DateTime(from.year, from.month, from.day);
  if (ramadan.isBefore(fromDay)) {
    jdn = _hijriToJdn(h.year + 1, 9, 1);
    ramadan = _jdnToGregorian(jdn);
  }
  return ramadan;
}
