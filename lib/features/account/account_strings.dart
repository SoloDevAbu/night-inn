import 'package:night_inn/data/remote/backend.dart';

abstract final class AccountStrings {
  static const title = 'Account';
  static const phoneOnly = 'This version keeps your inn on this phone only';
  static const addEmail = 'Add your email to back up your inn';
  static const almostDone = 'One more step';

  static const guestTitle = 'Keep your inn safe';
  static const guestDetail =
      'Add your email, and your inn moves with you to a new phone. '
      'Already have an account? Use the same email.';
  static const wasSignedOut =
      'You were signed out, so your inn is not backed up any more. This '
      'happens when you sign in on another phone.';
  static const signInAgain = 'You were signed out';
  static const privacy =
      'The backup holds your inn, coins, streak, and your guests with the days '
      'of their first and last visit. Never your sleep times, recordings or '
      'blocked apps.';
  static const email = 'Email';
  static const emailHint = 'you@example.com';
  static const sendCode = 'Send me a code';

  static const codeTitle = 'Check your email';
  static String codeSent(String email) => 'We sent 6 digits to $email.';
  static const code = 'Code';
  static const confirm = 'Confirm';
  static const newCode = 'Send a new code';
  static const newCodeSent = 'A new code is on its way.';
  static const otherEmail = 'Use another email';

  static const looking = 'Looking for your inn...';
  static const lookingDetail =
      'We are checking if this account already has an inn. This needs a '
      'connection.';

  static const chooseTitle = 'You have two inns';
  static const chooseDetail =
      'This account can keep one. The other one will be gone for good.';
  static const savedInn = 'In your account';
  static const phoneInn = 'On this phone';
  static const savedUnreadable =
      'This inn cannot be opened here. Either a newer version of Night Inn '
      'saved it, and updating the app helps, or its last backup was cut short.';
  static String innSummary({
    required int guests,
    required int coins,
    required int bestStreak,
  }) => [
    if (guests == 1) '1 guest met' else '$guests guests met',
    if (coins == 1) '1 coin' else '$coins coins',
    if (bestStreak == 1)
      'best streak 1 night'
    else
      'best streak $bestStreak nights',
  ].join(', ');
  static const useSaved = 'Use the saved inn';
  static const usePhone = "Keep this phone's inn";
  static const useSavedConfirm = 'Replace the inn on this phone?';
  static const usePhoneConfirm = 'Replace the saved inn?';
  static String goneForGood(String name) => '"$name" will be gone for good.';
  static const replace = 'Replace';
  static const broughtBack = 'Welcome back, innkeeper.';

  static const signedInAs = 'Signed in as';
  static const backup = 'Backup';
  static const saved = 'Everything is saved';
  static const waiting = 'Waiting for a connection';
  static const onePhone =
      'An account works on one phone at a time. Signing in on another one '
      'signs you out here.';
  static const signOut = 'Sign out';
  static const signOutDetail =
      'Your inn stays on this phone, and in your account as it is now. New '
      'changes are not backed up until you sign in again.';

  static const deleteAccount = 'Delete account';
  static const deleteGuest = 'Delete online data';
  static const deleteTitle = 'Delete it all online?';
  static const deleteDetail =
      'This deletes your account, your backup and everything you share with '
      'friends. It cannot be undone. Your inn stays on this phone.';
  static const deleteConfirm = 'Delete';
  static const deleted = 'Everything online is deleted.';

  static String problem(BackendProblem problem) => switch (problem) {
    BackendProblem.unreachable =>
      'No connection to the inn. Check your internet and try again.',
    BackendProblem.tooMany => 'That was a bit fast. Try again in a minute.',
    BackendProblem.signedOut => 'You were signed out. Start again.',
    BackendProblem.wrongCode => 'That code is wrong or too old.',
    BackendProblem.badEmail => 'That does not look like an email address.',
    BackendProblem.refused => 'That did not work. Try again later.',
  };
}
