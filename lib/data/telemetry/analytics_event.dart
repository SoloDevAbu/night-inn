import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';

enum NightEnd {
  alarm,
  user,

  /// The user forgot to close the inn, so the app did.
  recovered,
}

enum RevealFormat { video, image }

/// Something that happened in the app, for counting how features are used.
///
/// This is the whole list. An event holds only yes or no and names from a fixed
/// set, never text or an id. How well somebody slept stays out as well.
///
/// The time of each event is sent with it. So the start and the end of a night
/// together show when and how long somebody slept.
///
/// To add an event, add a constructor here and its fields to
/// [allowedAnalyticsFields]. Names must not change once the app is published.
final class AnalyticsEvent extends Value {
  const new appOpened() : name = 'app_opened', fields = const {};

  const new onboardingFinished()
    : name = 'onboarding_finished',
      fields = const {};

  /// A new night, with what the user has turned on for it. Going back to sleep
  /// in the same night is not another start.
  new nightStarted({
    required bool blocking,
    required bool recording,
    required bool alarm,
  }) : name = 'night_started',
       fields = Map.unmodifiable({
         'blocking': blocking,
         'recording': recording,
         'alarm': alarm,
       });

  /// The night is over and the app shows the morning. Closing the inn too early
  /// for that sends nothing, because the user may go back to sleep. So a start
  /// without a finish is not an abandoned night: the user may just have got up
  /// early.
  new nightFinished(NightEnd end)
    : name = 'night_finished',
      fields = Map.unmodifiable({'end': end.name});

  const new emergencyUnlockUsed()
    : name = 'emergency_unlock_used',
      fields = const {};

  new guestArrived(Rarity rarity)
    : name = 'guest_arrived',
      fields = Map.unmodifiable({'rarity': rarity.name});

  const new damageRepaired() : name = 'damage_repaired', fields = const {};

  new areaOpened(AreaId area)
    : name = 'area_opened',
      fields = Map.unmodifiable({'area': area.name});

  const new decorationPlaced() : name = 'decoration_placed', fields = const {};

  const new questFinished() : name = 'quest_finished', fields = const {};

  const new friendAdded() : name = 'friend_added', fields = const {};

  const new giftSent() : name = 'gift_sent', fields = const {};

  new revealShared(RevealFormat format)
    : name = 'reveal_shared',
      fields = Map.unmodifiable({'format': format.name});

  const new paywallShown() : name = 'paywall_shown', fields = const {};

  new subscriptionStarted(PlanKind plan)
    : name = 'subscription_started',
      fields = Map.unmodifiable({'plan': plan.name});

  final String name;
  final Map<String, Object> fields;

  @override
  List<Object?> get props => [name, fields];
}

/// Every event that may leave the phone, with the values each field may have.
///
/// Kept apart from [AnalyticsEvent] on purpose: this is checked again on what
/// PostHog is about to send, whoever made it.
final Map<String, Map<String, Set<Object>>> allowedAnalyticsFields = {
  'app_opened': {},
  'onboarding_finished': {},
  'night_started': {
    'blocking': _yesOrNo,
    'recording': _yesOrNo,
    'alarm': _yesOrNo,
  },
  'night_finished': {'end': _names(NightEnd.values)},
  'emergency_unlock_used': {},
  'guest_arrived': {'rarity': _names(Rarity.values)},
  'damage_repaired': {},
  'area_opened': {'area': _names(AreaId.values)},
  'decoration_placed': {},
  'quest_finished': {},
  'friend_added': {},
  'gift_sent': {},
  'reveal_shared': {'format': _names(RevealFormat.values)},
  'paywall_shown': {},
  'subscription_started': {'plan': _names(PlanKind.values)},
};

const _yesOrNo = <Object>{true, false};

Set<Object> _names(List<Enum> values) => {
  for (final value in values) value.name,
};
