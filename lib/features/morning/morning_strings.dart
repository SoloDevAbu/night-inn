abstract final class MorningStrings {
  static const storyTitle = 'From the innkeeper';
  static const thinking = 'Good morning! Let me find my spectacles...';
  static const noStory =
      'Good morning! I had a story for you, but the cat is sitting on it.';
  static const byAi =
      'Written by an AI from your sleep numbers. You can turn this off in '
      'Settings.';

  static const aiStories = 'Morning stories by AI';
  static const aiStoriesDetail =
      'Sends the numbers of the night, such as hours slept and how often you '
      'opened a blocked app, but not your name. Never recordings, what you say '
      'or app names. When off, the innkeeper tells stories from the book.';
  static const noServer =
      'Not in this version of the app. The innkeeper tells stories from the '
      'book.';

  static const talkTitle = 'Overheard last night';
  static const talkAbout =
      'You talked in your sleep, and someone was listening. The words are a '
      'guess, the recording is real. Both stay on this phone.';

  static String heard(String guest, String time) => '$guest, at $time';

  /// Who speaks if the user has not met any guest yet.
  static const innkeeper = 'The innkeeper';

  static String quote(String words) => '"$words"';
  static const writing = 'One moment, I am still writing this one down...';
  static const noWords = 'You said something, but nobody could make it out.';

  static String play(int seconds) => 'Play, $seconds s';
  static const stop = 'Stop';
  static String playLabel(String time) => 'Play what you said at $time';
  static String stopLabel(String time) => 'Stop what you said at $time';
  static const playFailed = 'This clip cannot be played.';

  static String more(int clips) =>
      clips == 1 ? 'Show 1 more' : 'Show $clips more';
  static const recordings = 'All recordings';
}
