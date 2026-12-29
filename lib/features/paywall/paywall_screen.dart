import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/paywall_strings.dart';
import 'package:night_inn/features/paywall/plus_perk.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

/// Sells Night Inn Plus, and shows the plan of who has it.
class PaywallScreen extends ConsumerWidget {
  const new({required this.perks, super.key});

  final List<PlusPerk> perks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(plusStoreProvider);
    final entitlements = ref.watch(entitlementsProvider);
    final hasPlus = ref.watch(plusProvider);
    return PixelScreen(
      title: PaywallStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          if (store == null)
            const PixelPanel(child: PixelText(PaywallStrings.noStore))
          else if (!entitlements.isLoading) ...[
            if (store.isPractice) ...[
              const _Notice(PaywallStrings.practice),
              const SizedBox(height: PixelMetrics.gap),
            ],
            if (hasPlus)
              _PlanPanel(entitlements: entitlements.requireValue!)
            else
              const PixelText(PaywallStrings.intro),
            const SizedBox(height: PixelMetrics.gap),
            PixelPanel(
              title: PaywallStrings.included,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final perk in perks)
                    PixelRowContent(
                      leading: PixelIcon(perk.icon, color: NightPalette.lamp),
                      title: perk.title,
                      subtitle: perk.detail,
                    ),
                ],
              ),
            ),
            const SizedBox(height: PixelMetrics.gap),
            if (!hasPlus) ...[
              _Shop(screen: context),
              const SizedBox(height: PixelMetrics.gap),
            ],
            const PixelPanel(
              title: PaywallStrings.freeTitle,
              child: PixelText(PaywallStrings.free),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const PixelIcon(PixelGlyph.warning, color: NightPalette.lamp),
      const SizedBox(width: PixelMetrics.gap),
      Expanded(child: PixelText(text, color: NightPalette.textMuted)),
    ],
  );
}

/// The plan that the user has.
class _PlanPanel extends ConsumerWidget {
  const new({required this.entitlements});

  final Entitlements entitlements;

  /// Google Play lists all of the user's subscriptions there.
  static final Uri _manage = Uri.parse(
    'https://play.google.com/store/account/subscriptions',
  );

  Future<void> _openPlay(BuildContext context, WidgetRef ref) async {
    final isOpen = await ref.read(openLinkProvider)(_manage);
    if (!isOpen && context.mounted) {
      showPixelToast(context, PaywallStrings.cannotOpen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Subscription(:kind, :expiresAt) = entitlements.subscription!;
    final isOver = ref.watch(plusStateProvider) == PlusState.unchecked;
    final lastDay = ref.watch(timeZoneProvider).dateAt(expiresAt);
    return PixelPanel(
      title: PaywallStrings.on,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(
            isOver
                ? PaywallStrings.unchecked
                : PaywallStrings.until(kind, lastDay),
          ),
          if (!isOver) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            const PixelText(
              PaywallStrings.renews,
              color: NightPalette.textMuted,
            ),
          ],
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: PaywallStrings.manage,
            kind: PixelButtonKind.secondary,
            onPressed: () => _openPlay(context, ref),
          ),
        ],
      ),
    );
  }
}

/// The plans, and the button that buys one.
class _Shop extends ConsumerStatefulWidget {
  const new({required this.screen});

  /// Where messages appear, because the shop is gone once the user has a plan.
  final BuildContext screen;

  @override
  ConsumerState<_Shop> createState() => _ShopState();
}

class _ShopState extends ConsumerState<_Shop> {
  PlanPeriod _period = PlanPeriod.yearly;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).track(const AnalyticsEvent.paywallShown());
  }

  Future<void> _run(
    Future<StoreReply<Entitlements>> Function() request, {
    required String done,
    required String nothing,
  }) async {
    setState(() => _isBusy = true);
    final now = ref.read(clockProvider);
    final StoreReply<Entitlements> reply;
    try {
      reply = await request();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
    final message = switch (reply) {
      Answer(:final value) => value.isPremiumAt(now()) ? done : nothing,
      Cancelled() => null,
      Pending() => PaywallStrings.pending,
      Refused(:final problem) => PaywallStrings.problem(problem),
    };
    final screen = widget.screen;
    if (message != null && screen.mounted) showPixelToast(screen, message);
  }

  Future<void> _buy(PlanOffer plan) => _run(
    () => ref.read(storeKeeperProvider).buy(plan),
    done: PaywallStrings.welcome,
    // The store took the purchase but unlocked nothing.
    nothing: PaywallStrings.problem(StoreProblem.failed),
  );

  Future<void> _restore() => _run(
    ref.read(storeKeeperProvider).restore,
    done: PaywallStrings.restored,
    nothing: PaywallStrings.nothingToRestore,
  );

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: PaywallStrings.plans,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...switch (ref.watch(plansProvider)) {
          AsyncData(value: Answer(value: final plans)) when plans.isNotEmpty =>
            _plans(plans),
          AsyncData(value: final reply) => _failed(
            reply is Refused<List<PlanOffer>>
                ? reply.problem
                : StoreProblem.failed,
          ),
          AsyncError() => _failed(StoreProblem.failed),
          _ => const [PixelText(PaywallStrings.loading)],
        },
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelButton(
          label: PaywallStrings.restore,
          kind: PixelButtonKind.secondary,
          onPressed: _isBusy ? null : _restore,
        ),
      ],
    ),
  );

  List<Widget> _plans(List<PlanOffer> plans) {
    final chosen = plans.firstWhere(
      (plan) => plan.period == _period,
      orElse: () => plans.first,
    );
    return [
      for (final plan in plans)
        _PlanRow(
          plan: plan,
          isChosen: plan == chosen,
          onTap: _isBusy ? null : () => setState(() => _period = plan.period),
        ),
      const SizedBox(height: PixelMetrics.gapSmall),
      PixelText(PaywallStrings.terms(chosen)),
      const SizedBox(height: PixelMetrics.gap),
      PixelButton(
        label: PaywallStrings.buy(chosen),
        onPressed: _isBusy ? null : () => _buy(chosen),
      ),
    ];
  }

  List<Widget> _failed(StoreProblem problem) => [
    PixelText(PaywallStrings.problem(problem)),
    const SizedBox(height: PixelMetrics.gap),
    PixelButton(
      label: PaywallStrings.tryAgain,
      onPressed: () => ref.invalidate(plansProvider),
    ),
  ];
}

class _PlanRow extends StatelessWidget {
  const new({required this.plan, required this.isChosen, required this.onTap});

  final PlanOffer plan;
  final bool isChosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => PixelTappable(
    onPressed: onTap,
    selected: isChosen,
    builder: (context, state) => PixelRowHighlight(
      state: state,
      child: PixelRowContent(
        // Invisible on the others, so that the text does not jump.
        leading: PixelIcon(
          PixelGlyph.check,
          color: isChosen ? NightPalette.good : NightPalette.panel,
        ),
        title: PaywallStrings.period(plan.period),
        subtitle: PaywallStrings.planDetail(plan),
      ),
    ),
  );
}
