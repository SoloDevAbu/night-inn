abstract final class OnboardingStrings {
  static String progress(int step, int of) => 'Step $step of $of';

  static const next = 'Next';
  static const notNow = 'Not now';

  static const welcomeTitle = 'Welcome, innkeeper';
  static const welcome =
      'You must be the new owner! The inn is a little haunted, but the guests '
      'like it that way.';
  static const guests = 'Sleep on time';
  static const guestsDetail = 'Guests arrive, and they pay in coins';
  static const monsters = 'Scroll at night';
  static const monstersDetail =
      'Opening a blocked app lets a monster in, and it breaks things';
  static const safe = 'Nothing is ever lost';
  static const safeDetail =
      'Guests are always safe, and everything can be repaired';
  static const begin = 'Show me around';
  static const skip = 'Skip the tour';

  static const bedtimeTitle = 'When do you sleep?';
  static const bedtimeKnown = 'I will light the lamps for you then.';
  static const bedtimeChange = 'Change bedtimes';

  static const appsTitle = 'What keeps you up?';
  static const apps =
      'Choose the apps that steal your sleep. I keep them closed from the '
      'moment you open the inn until your wake time.';
  static const appsUnlock =
      'If you ever need one, the emergency unlock opens them all at once. '
      'No monster comes because of it.';
  static String appsChosen(int count) =>
      count == 1 ? '1 app chosen' : '$count apps chosen';
  static const appsChoose = 'Choose apps';
  static const appsChange = 'Change apps';

  static const alarmTitle = 'Shall I wake you?';
  static const alarm =
      'I play soft music at your wake time and turn it up slowly.';
  static const alarmSwitch = 'Wake me gently';
  static const alarmDetail = 'Rings while the inn is open for the night';

  static const recordingTitle = 'Do you talk at night?';
  static const recording =
      'If you like, I listen for snoring and sleep talk. In the morning a '
      'guest repeats what you said.';
  static const recordingPrivacy =
      'This is off until you turn it on. Clips stay on this phone unless you '
      'share one, and you can delete them at any time.';
  static const recordingOn = 'The inn will listen at night.';
  static const recordingOpen = 'See how it works';
  static const recordingChange = 'Change this';

  static const privacyTitle = 'Help the builders?';
  static const privacy =
      'Two things that help us fix the inn. Both are off unless you turn them '
      'on, and you can change your mind in the settings.';

  static const privacyInn =
      'So that friends can visit, the look of your inn is also kept on our '
      'server: its name, rooms and last guests. Never when you slept.';

  static const readyTitle = 'The beds are made';
  static String ready(String bedtime) =>
      'At $bedtime, press "Open the Inn" and put your phone down. I take care '
      'of the rest.';
  static const readyNoBedtime =
      'When you go to bed, press "Open the Inn" and put your phone down. I '
      'take care of the rest.';
  static const readyMorning =
      'In the morning, come and see who stayed the night.';
  static const toInn = 'To my inn';
}
