/// Everything that a feature adds to the app: one line in each list it needs.
///
/// Git merges this file by keeping the lines of both sides, so parallel
/// branches do not conflict here. That needs every entry on a line of its own;
/// the comment in each list stops the formatter from joining them. After a
/// merge, `dart fix --apply lib/app` sorts the imports, and the order of the
/// lists needs a look. docs/CODING_RULES.md has an example.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/app/recovery/copy_keeper.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/challenges/challenges.dart';
import 'package:night_inn/features/decor_packs/decor_packs.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/health/health.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/home_widget/home_widget.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/onboarding/onboarding.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/progress/progress.dart';
import 'package:night_inn/features/quests/quests.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/share/share.dart';
import 'package:night_inn/features/shared_inn/shared_inn.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/sounds/sounds.dart';
import 'package:night_inn/features/telemetry/telemetry.dart';
import 'package:night_inn/features/title/title_screen.dart';
import 'package:night_inn/features/transcripts/transcripts.dart';

/// The screens. Paths are relative to the home screen, such as `alarm`.
final List<RouteBase> featureRoutes = [
  // One on each line.
  blockingRoute,
  healthRoute,
  guestsRoute,
  settingsRoute(settingsItems),
  recordingRoute,
  alarmRoute,
  ringingRoute,
  soundsRoute,
  nightRoute,
  bedtimesRoute,
  morningRoute(morningParts),
  accountRoute,
  buildRoute(shopParts),
  progressRoute,
  friendsRoute,
  challengesRoute,
  sharedInnRoute,
  paywallRoute(plusPerks),
  packsRoute,
  shareRoute,
  permissionsRoute,
  privacyRoute,
  onboardingRoute(const TitleScreen()),
  eventsRoute(festivalParts),
  questsRoute,
];

/// The buttons on the home screen, in order.
final List<HomeAction> homeActions = [
  // One on each line.
  nightHomeAction,
  questsHomeAction,
  buildHomeAction,
  progressHomeAction,
  blockingHomeAction,
  guestsHomeAction,
  eventsHomeAction,
  friendsHomeAction,
  challengesHomeAction,
  sharedInnHomeAction,
  soundsHomeAction,
  settingsHomeAction,
];

/// The rows of the settings screen, in order within their section.
final List<SettingsItem> settingsItems = [
  // One on each line.
  innNameItem,
  homeWidgetItem,
  alarmItem,
  shareUsageItem,
  shareCrashesItem,
  bedtimesItem,
  healthItem,
  soundEffectsItem,
  vibrationItem,
  lessMotionItem,
  versionItem,
  licensesItem,
  accountItem,
  paywallItem,
  packsItem,
  recordingItem,
  aiStoriesItem,
  permissionsItem,
  privacyItem,
];

/// What features tell about a night on the morning screen, in order.
final List<MorningPart> morningParts = [
  // One on each line.
  storyMorningPart,
  arrivalsMorningPart,
  attacksMorningPart,
  questsMorningPart,
  sleepTalkMorningPart,
  friendsMorningPart,
  shareMorningPart,
];

/// What features show about the festival that is on, in order.
final List<FestivalPart> festivalParts = [
  // One on each line.
  guestsFestivalPart,
  decorationsFestivalPart,
];

/// What features add to the top of the decoration shop, in order.
final List<WidgetBuilder> shopParts = [
  // One on each line.
  packsShopPart,
];

/// What Night Inn Plus adds, as the paywall lists it, in order.
final List<PlusPerk> plusPerks = [
  // One on each line.
  coinPursePerk,
];

/// What must run from the start, even if no screen uses it, such as ending the
/// night when the alarm is stopped.
final List<ProviderListenable<Object?>> startupProviders = [
  // One on each line.
  telemetryProvider, // First, to see the errors of the others.
  firstInnProvider,
  onboardingGuideProvider,
  healthConsentProvider,
  nightSavingProvider,
  nightRecordingProvider,
  sleepTalkWriterProvider,
  recordingLicensesProvider,
  alarmKeeperProvider,
  ringingPresenterProvider,
  nightBlockingProvider,
  nightKeeperProvider,
  nightSettlerProvider,
  monsterSenderProvider,
  accountKeeperProvider,
  storeKeeperProvider,
  coinPurseProvider,
  packKeeperProvider,
  homeWidgetKeeperProvider,
  exportKeeperProvider,
  challengeKeeperProvider,
  sharedInnKeeperProvider,
  questKeeperProvider,
  feedbackProvider,
  innCopyKeeperProvider,
];

/// What still runs when the app starts with only the basics, because it kept
/// closing by itself: the night, its alarm, the blocked apps and the welcome.
/// Anything that talks to a server, a shop or a heavy plugin stays out.
final List<ProviderListenable<Object?>> basicProviders = [
  // One on each line.
  telemetryProvider,
  firstInnProvider,
  onboardingGuideProvider,
  alarmKeeperProvider,
  ringingPresenterProvider,
  nightBlockingProvider,
  nightKeeperProvider,
  nightSettlerProvider,
  innCopyKeeperProvider,
];
