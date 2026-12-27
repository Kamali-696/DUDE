import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mood_quotes.dart';

/// Immutable UI state for MoodSpace (selected mood + active quote).
class MoodSpaceState {
  const MoodSpaceState({
    required this.selectedMood,
    required this.currentQuote,
  });

  final MoodType selectedMood;
  final String currentQuote;
}

/// Manages mood selection and non-repeating offline quote refreshes.
class MoodSpaceNotifier extends Notifier<MoodSpaceState> {
  @override
  MoodSpaceState build() {
    const initialMood = MoodType.happy;
    return MoodSpaceState(
      selectedMood: initialMood,
      currentQuote: MoodQuotes.nextQuote(initialMood),
    );
  }

  void selectMood(MoodType mood) {
    final current = state.selectedMood == mood ? state.currentQuote : null;
    state = MoodSpaceState(
      selectedMood: mood,
      currentQuote: MoodQuotes.nextQuote(mood, currentQuote: current),
    );
  }

  void refreshQuote() {
    state = MoodSpaceState(
      selectedMood: state.selectedMood,
      currentQuote: MoodQuotes.nextQuote(
        state.selectedMood,
        currentQuote: state.currentQuote,
      ),
    );
  }
}

final moodSpaceProvider = NotifierProvider<MoodSpaceNotifier, MoodSpaceState>(
  MoodSpaceNotifier.new,
);
