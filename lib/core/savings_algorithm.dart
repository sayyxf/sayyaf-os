import 'dart:math';

/// Constrained 365-day savings allocation.
///
/// Guarantees: every amount in [minAmount, maxAmount], total == [target].
List<int> generateSavingsPlan({
  int days = 365,
  int target = 100000,
  int minAmount = 50,
  int maxAmount = 500,
  int seed = 42,
}) {
  if (days <= 0) throw ArgumentError('days must be positive');
  if (minAmount < 0 || maxAmount < minAmount) {
    throw ArgumentError('invalid amount range');
  }
  if (target < days * minAmount || target > days * maxAmount) {
    throw ArgumentError(
        'target $target unreachable for $days days in [$minAmount,$maxAmount]');
  }
  final plan = List<int>.filled(days, minAmount);
  var remaining = target - days * minAmount;
  final rng = Random(seed);
  // Distribute the remainder in small variable increments.
  while (remaining > 0) {
    final i = rng.nextInt(days);
    final room = maxAmount - plan[i];
    if (room == 0) continue;
    var inc = 1 + rng.nextInt(60);
    if (inc > room) inc = room;
    if (inc > remaining) inc = remaining;
    plan[i] += inc;
    remaining -= inc;
  }
  assert(plan.fold<int>(0, (a, b) => a + b) == target);
  return plan;
}

/// Change one day's amount while preserving the exact total.
/// Throws [StateError] if the other days cannot absorb the difference.
List<int> rebalancePlan(List<int> plan, int index, int newAmount,
    {int minAmount = 50, int maxAmount = 500}) {
  if (index < 0 || index >= plan.length) {
    throw RangeError.index(index, plan, 'index');
  }
  if (newAmount < minAmount || newAmount > maxAmount) {
    throw ArgumentError('amount must be in [$minAmount,$maxAmount]');
  }
  final result = List<int>.from(plan);
  var delta = newAmount - result[index]; // >0 means others must shrink
  result[index] = newAmount;
  // Walk the other days in reverse order for determinism.
  for (var k = result.length - 1; k >= 0 && delta != 0; k--) {
    if (k == index) continue;
    if (delta > 0) {
      final room = result[k] - minAmount;
      final take = room < delta ? room : delta;
      result[k] -= take;
      delta -= take;
    } else {
      final room = maxAmount - result[k];
      final give = room < -delta ? room : -delta;
      result[k] += give;
      delta += give;
    }
  }
  if (delta != 0) {
    throw StateError('cannot rebalance: no room in other days');
  }
  return result;
}

class SavingsProgress {
  const SavingsProgress({
    required this.totalTarget,
    required this.savedDays,
    required this.savedAmount,
    required this.remainingAmount,
    required this.remainingDays,
  });
  final int totalTarget;
  final int savedDays;
  final int savedAmount;
  final int remainingAmount;
  final int remainingDays;

  double get fraction =>
      totalTarget == 0 ? 0 : (savedAmount / totalTarget).clamp(0.0, 1.0);
}
