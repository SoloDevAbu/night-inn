import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/blocking_strings.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';
import 'package:night_inn/features/native/native.dart';

/// Every app that may be blocked, by name.
final FutureProvider<List<BlockableApp>> blockableAppsProvider =
    FutureProvider.autoDispose<List<BlockableApp>>(
      (ref) => ref.watch(appBlockerProvider).blockableApps(),
      retry: (_, _) => null,
    );

class AppPickerScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends ConsumerState<AppPickerScreen> {
  final _search = TextEditingController();

  /// Kept here and not read back from the provider, which only follows once the
  /// phone has saved. Two quick taps must both count.
  late Set<String> _chosen;

  /// These come first, and stay in place while the user switches them.
  late final Set<String> _chosenBefore;

  /// Not in a provider, because a provider's argument can end up in an error
  /// report, and app ids are private.
  final Map<String, Future<Uint8List?>> _icons = {};

  @override
  void initState() {
    super.initState();
    _chosenBefore = _chosen = ref.read(chosenAppsProvider).toSet();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggle(
    String id,
    List<BlockableApp> apps, {
    required bool isChosen,
  }) async {
    setState(() {
      final chosen = isChosen ? {..._chosen, id} : _chosen.difference({id});
      // Forgets apps that are gone. Nobody could switch those off here.
      _chosen = chosen.intersection({for (final app in apps) app.id});
    });
    try {
      await ref
          .read(chosenAppsProvider.notifier)
          .set(_chosen.toList(growable: false));
    } on Exception {
      if (!mounted) return;
      setState(() => _chosen = ref.read(chosenAppsProvider).toSet());
      showPixelToast(
        context,
        BlockingStrings.saveFailed,
        icon: PixelGlyph.warning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelScreen(
      title: BlockingStrings.apps,
      child: switch (ref.watch(blockableAppsProvider)) {
        AsyncValue(value: final apps?) when apps.isEmpty => const _Message(
          BlockingStrings.noApps,
        ),
        AsyncValue(value: final apps?) => _buildList(apps),
        AsyncError() => _Message(
          BlockingStrings.appsFailed,
          onRetry: () => ref.invalidate(blockableAppsProvider),
        ),
        _ => const _Message(BlockingStrings.loadingApps),
      },
    );
  }

  Widget _buildList(List<BlockableApp> apps) {
    final isLocked = ref.watch(nightBlockingProvider) == NightBlocking.on;
    final query = _search.text.trim();
    final shown = [
      for (final app in [
        ...apps.where((app) => _chosenBefore.contains(app.id)),
        ...apps.where((app) => !_chosenBefore.contains(app.id)),
      ])
        if (app.name.toLowerCase().contains(query.toLowerCase())) app,
    ];
    // One list for everything, so that the search field scrolls away and leaves
    // room when the text is large or the keyboard is open.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(PixelMetrics.gapSmall),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PixelMetrics.gap,
              children: [
                if (isLocked) const PixelText(BlockingStrings.lockedTonight),
                PixelTextField(
                  controller: _search,
                  label: BlockingStrings.search,
                  hint: BlockingStrings.searchHint,
                  // Keeps what is typed out of the keyboard's suggestions.
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                ),
                if (shown.isEmpty) PixelText(BlockingStrings.noMatch(query)),
              ],
            ),
          ),
        ),
        SliverList.separated(
          itemCount: shown.length,
          separatorBuilder: (_, _) => const PixelDivider(),
          itemBuilder: (context, index) {
            final app = shown[index];
            return PixelSwitchRow(
              key: ValueKey(app.id),
              title: app.name,
              leading: _AppIcon(
                _icons[app.id] ??= ref.read(appBlockerProvider).appIcon(app.id),
              ),
              value: _chosen.contains(app.id),
              onChanged: (isChosen) =>
                  _toggle(app.id, apps, isChosen: isChosen),
            );
          },
        ),
      ],
    );
  }
}

/// The icon of an app, redrawn in the inn's chunky pixels.
class _AppIcon extends StatelessWidget {
  const new(this.icon);

  static const _pixels = 18;

  final Future<Uint8List?> icon;

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: PixelIcon(PixelGlyph.lock, color: NightPalette.controlEdge),
    );
    return SizedBox.square(
      dimension: _pixels * PixelMetrics.unitOf(context),
      child: FutureBuilder(
        future: icon,
        builder: (context, snapshot) => switch (snapshot.data) {
          null => placeholder,
          final bytes => Image.memory(
            bytes,
            cacheWidth: _pixels,
            cacheHeight: _pixels,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
          ),
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const new(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(PixelMetrics.gap),
    children: [
      PixelText(text),
      if (onRetry case final onRetry?) ...[
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(label: BlockingStrings.retry, onPressed: onRetry),
      ],
    ],
  );
}
