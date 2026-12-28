import 'package:dude/features/attendance/data/attendance_insight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  double pct(int p, int a) => p / (p + a) * 100;

  test('canMiss is the largest number of absences that stays on target', () {
    for (final threshold in [60.0, 75.0, 80.0]) {
      for (var p = 1; p <= 40; p++) {
        for (var a = 0; a <= 20; a++) {
          if (pct(p, a) < threshold) continue;
          final n = AttendanceInsight.canMiss(
            present: p,
            absent: a,
            threshold: threshold,
          )!;
          expect(pct(p, a + n), greaterThanOrEqualTo(threshold - 1e-6));
          expect(pct(p, a + n + 1), lessThan(threshold));
        }
      }
    }
  });

  test('mustAttend is the smallest streak that reaches the target', () {
    for (final threshold in [60.0, 75.0, 80.0]) {
      for (var p = 0; p <= 30; p++) {
        for (var a = 1; a <= 20; a++) {
          if (pct(p, a) >= threshold) continue;
          final n = AttendanceInsight.mustAttend(
            present: p,
            absent: a,
            threshold: threshold,
          )!;
          expect(pct(p + n, a), greaterThanOrEqualTo(threshold - 1e-6));
          expect(pct(p + n - 1, a), lessThan(threshold));
        }
      }
    }
  });

  test('handles 0% and 100% targets and empty history', () {
    String msg(int p, int a, double t) =>
        AttendanceInsight.message(present: p, absent: a, threshold: t);
    expect(msg(0, 0, 75), contains('start tracking'));
    expect(msg(5, 1, 0), 'No minimum set.');
    expect(msg(5, 1, 100), contains('out of reach'));
    expect(msg(5, 0, 100), contains('don’t miss'));
    expect(msg(9, 1, 75), 'You can miss 2 classes and stay at 75%.');
    expect(msg(2, 1, 75), 'Attend the next class to reach 75%.');
  });
}
