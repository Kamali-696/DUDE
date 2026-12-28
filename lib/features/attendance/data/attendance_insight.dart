import 'dart:math' as math;

/// Turns raw counts into the thing students actually want to know: how many
/// classes can be missed, or must be attended, to stay on target.
abstract final class AttendanceInsight {
  // Guards against results like 2.9999999996 for exact ratios.
  static const _epsilon = 1e-9;

  /// Classes that can be missed in a row while staying at or above
  /// [threshold] percent. `null` when the threshold is 0 (no limit).
  static int? canMiss({
    required int present,
    required int absent,
    required double threshold,
  }) {
    if (threshold <= 0) return null;
    final spare = present / (threshold / 100) - (present + absent);
    return math.max(0, (spare + _epsilon).floor());
  }

  /// Consecutive classes to attend to reach [threshold] percent. `null` when
  /// it can no longer be reached (100% target after an absence).
  static int? mustAttend({
    required int present,
    required int absent,
    required double threshold,
  }) {
    final t = threshold / 100;
    final missing = t * (present + absent) - present;
    if (missing <= _epsilon) return 0;
    if (t >= 1) return null;
    return (missing / (1 - t) - _epsilon).ceil();
  }

  static String message({
    required int present,
    required int absent,
    required double threshold,
  }) {
    if (present + absent == 0) return 'Mark a class to start tracking.';
    final goal = '${threshold.toStringAsFixed(0)}%';
    final need = mustAttend(
      present: present,
      absent: absent,
      threshold: threshold,
    );
    if (need == null) return '$goal is out of reach after an absence.';
    if (need > 0) {
      return need == 1
          ? 'Attend the next class to reach $goal.'
          : 'Attend the next $need classes to reach $goal.';
    }
    final spare = canMiss(
      present: present,
      absent: absent,
      threshold: threshold,
    );
    if (spare == null) return 'No minimum set.';
    if (spare == 0) return 'On target, but don’t miss the next one.';
    return 'You can miss $spare ${spare == 1 ? 'class' : 'classes'} '
        'and stay at $goal.';
  }
}
