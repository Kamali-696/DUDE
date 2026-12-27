import 'dart:math';

import 'package:dude/features/mood_space/data/mood_quotes.dart';
import 'package:dude/features/mood_space/providers/mood_space_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every supported mood has multiple offline quotes', () {
    expect(MoodType.values.map((m) => m.label), [
      'Sad',
      'Jealous',
      'Tired',
      'Distracted',
      'Energetic',
      'Happy',
      'Taking a Break',
    ]);

    for (final mood in MoodType.values) {
      final quotes = MoodQuotes.byMood[mood];
      expect(quotes, isNotNull);
      expect(quotes!.length, greaterThanOrEqualTo(2));
    }
  });

  test('nextQuote never immediately repeats the current quote', () {
    final rng = Random(42);
    for (final mood in MoodType.values) {
      var current = MoodQuotes.nextQuote(mood, random: rng);
      for (var i = 0; i < 20; i++) {
        final next = MoodQuotes.nextQuote(
          mood,
          currentQuote: current,
          random: rng,
        );
        expect(next, isNot(current), reason: 'Repeated quote for $mood');
        current = next;
      }
    }
  });

  test('MoodSpaceNotifier selects moods and refreshes quotes cleanly', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(moodSpaceProvider.notifier);
    notifier.selectMood(MoodType.tired);

    final first = container.read(moodSpaceProvider);
    expect(first.selectedMood, MoodType.tired);
    expect(MoodQuotes.byMood[MoodType.tired], contains(first.currentQuote));

    notifier.refreshQuote();
    final second = container.read(moodSpaceProvider);
    expect(second.selectedMood, MoodType.tired);
    expect(second.currentQuote, isNot(first.currentQuote));
    expect(MoodQuotes.byMood[MoodType.tired], contains(second.currentQuote));
  });
}
