import 'dart:math';

/// Supported emotional states in MoodSpace.
enum MoodType {
  sad('Sad'),
  jealous('Jealous'),
  tired('Tired'),
  distracted('Distracted'),
  energetic('Energetic'),
  happy('Happy'),
  takingABreak('Taking a Break');

  const MoodType(this.label);

  final String label;
}

/// Predefined offline motivational quote catalog kept separate from UI code.
abstract final class MoodQuotes {
  static const Map<MoodType, List<String>> byMood = {
    MoodType.sad: [
      'A heavy moment does not erase how far you have already come.',
      'You are allowed to move slowly today — small gentle steps still count.',
      'Clouds pass even when the sky feels grey all afternoon. Breathe and reset.',
      'Be as kind to yourself right now as you would be to a close friend.',
    ],
    MoodType.jealous: [
      'Someone else’s chapter does not take anything away from your story.',
      'Comparison steals focus; turn that spark into curiosity for your own path.',
      'You only see their highlight reel, never their quiet doubts or late nights.',
      'Root for others lightly and keep building your own steady momentum.',
    ],
    MoodType.tired: [
      'Rest is not falling behind — it is how your energy reloads.',
      'Pick one small thing to finish, then give yourself permission to pause.',
      'Water, stretch, and five slow breaths can shift the whole next hour.',
      'Done calmly today beats burning out trying to finish everything at once.',
    ],
    MoodType.distracted: [
      'Close the extra tabs in your mind — start with just five focused minutes.',
      'Clear the next tiny step; momentum usually shows up after you begin.',
      'One distraction-free block is worth more than three scattered hours.',
      'Write the wandering thought down for later and return gently to now.',
    ],
    MoodType.energetic: [
      'Ride this wave on the task that matters most before checking noise.',
      'Great energy is a gift — aim it clearly at one meaningful win.',
      'Use this momentum to make tomorrow’s version of you grateful.',
      'Keep it crisp: focus deeply, finish strong, and celebrate the progress.',
    ],
    MoodType.happy: [
      'Pause and soak in this good moment — you earned this lightness.',
      'Joy is fuel; carry a bit of this warmth into whatever comes next.',
      'Notice what helped you feel this way today so you can return to it.',
      'Share a kind word or celebrate your win — good moods multiply.',
    ],
    MoodType.takingABreak: [
      'A real break lets your mind wander freely — step away from the screen.',
      'Pause without guilt. Clarity often arrives the moment you stop pushing.',
      'Stretch your shoulders, drink some water, and look out at something far.',
      'Unplugging for ten minutes protects the focus of the next two hours.',
    ],
  };

  /// Returns a quote for [mood] that differs from [currentQuote] whenever more
  /// than one quote exists for that mood.
  static String nextQuote(
    MoodType mood, {
    String? currentQuote,
    Random? random,
  }) {
    final quotes = byMood[mood]!;
    if (quotes.length <= 1) return quotes.first;

    final candidates = currentQuote == null
        ? quotes
        : quotes.where((q) => q != currentQuote).toList();
    final rng = random ?? Random();
    return candidates[rng.nextInt(candidates.length)];
  }
}
