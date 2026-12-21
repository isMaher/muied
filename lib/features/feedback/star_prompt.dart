import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/time/now.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../doctor_ai/chat_controller.dart' show chatControllerProvider;
import '../doctor_ai/emergency_detector.dart' show EmergencyKind;
import '../more/more_kit.dart';
import 'feedback_info.dart';
import 'feedback_page.dart' show feedbackLauncherProvider;

/// Good moments that can lead to the star prompt.
enum StarMoment { doseTaken, pdfShared }

/// Moments after which the prompt must stay away for a while.
enum QuietMoment { sos, doseSkipped }

/// What the prompt rules remember between launches.
class StarPromptState {
  const StarPromptState({
    this.shown = false,
    this.dosesTaken = 0,
    this.pdfShares = 0,
    this.quietSince,
  });

  final bool shown;
  final int dosesTaken;
  final int pdfShares;

  /// Last SOS, skipped or missed dose.
  final DateTime? quietSince;

  StarPromptState copyWith({
    bool? shown,
    int? dosesTaken,
    int? pdfShares,
    DateTime? quietSince,
  }) => StarPromptState(
    shown: shown ?? this.shown,
    dosesTaken: dosesTaken ?? this.dosesTaken,
    pdfShares: pdfShares ?? this.pdfShares,
    quietSince: quietSince ?? this.quietSince,
  );
}

/// Pure rules for the one-time "Star it on GitHub" prompt.
///
/// Shown once, ever, right after a good moment: the 7th dose marked taken or
/// the 3rd shared PDF. Never after a missed or skipped dose or SOS: those
/// start a quiet period, and a dose logged late counts as missed.
class StarPromptRules {
  const StarPromptRules({
    this.dosesNeeded = 7,
    this.sharesNeeded = 3,
    this.quiet = const Duration(hours: 24),
    this.lateAfter = const Duration(hours: 1),
  });

  final int dosesNeeded;
  final int sharesNeeded;
  final Duration quiet;

  /// A dose taken later than this after its time counts as missed.
  final Duration lateAfter;

  StarPromptState onQuiet(StarPromptState s, DateTime now) =>
      s.copyWith(quietSince: now);

  /// Counts [moment]. A dose taken late counts as a missed dose instead.
  StarPromptState onMoment(
    StarPromptState s,
    StarMoment moment,
    DateTime now, {
    DateTime? scheduled,
  }) {
    switch (moment) {
      case StarMoment.doseTaken:
        if (scheduled != null && now.difference(scheduled) > lateAfter) {
          return onQuiet(s, now);
        }
        return s.copyWith(dosesTaken: s.dosesTaken + 1);
      case StarMoment.pdfShared:
        return s.copyWith(pdfShares: s.pdfShares + 1);
    }
  }

  /// Whether to show the prompt now, right after [moment] was counted.
  bool shouldShow(StarPromptState s, StarMoment moment, DateTime now) {
    if (s.shown) return false;
    final q = s.quietSince;
    if (q != null && now.difference(q) < quiet) return false;
    return switch (moment) {
      StarMoment.doseTaken => s.dosesTaken >= dosesNeeded,
      StarMoment.pdfShared => s.pdfShares >= sharesNeeded,
    };
  }
}

/// Saves [StarPromptState] in shared_preferences.
class StarPromptStore {
  static const _shown = 'starPrompt.shown';
  static const _doses = 'starPrompt.dosesTaken';
  static const _shares = 'starPrompt.pdfShares';
  static const _quiet = 'starPrompt.quietSince';

  Future<StarPromptState> load() async {
    final p = await SharedPreferences.getInstance();
    final q = p.getInt(_quiet);
    return StarPromptState(
      shown: p.getBool(_shown) ?? false,
      dosesTaken: p.getInt(_doses) ?? 0,
      pdfShares: p.getInt(_shares) ?? 0,
      quietSince: q == null ? null : DateTime.fromMillisecondsSinceEpoch(q),
    );
  }

  Future<void> save(StarPromptState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_shown, s.shown);
    await p.setInt(_doses, s.dosesTaken);
    await p.setInt(_shares, s.pdfShares);
    final q = s.quietSince;
    if (q != null) await p.setInt(_quiet, q.millisecondsSinceEpoch);
  }
}

/// Records moments and shows the prompt when the rules allow it.
class StarPrompt {
  StarPrompt(
    this._ref, {
    this.rules = const StarPromptRules(),
    StarPromptStore? store,
  }) : _store = store ?? StarPromptStore();

  final Ref _ref;
  final StarPromptRules rules;
  final StarPromptStore _store;
  Future<void> _queue = Future.value();

  /// Never throws: a failed prompt must not break the action that caused it.
  Future<void> quiet(DateTime now) => _run(() async {
    final s = await _store.load();
    if (!s.shown) await _store.save(rules.onQuiet(s, now));
  });

  /// Counts [moment] and, if due, marks the prompt shown and shows it.
  Future<void> moment(
    BuildContext context,
    StarMoment moment,
    DateTime now, {
    DateTime? scheduled,
  }) => _run(() async {
    var s = await _store.load();
    if (s.shown) return;
    s = rules.onMoment(s, moment, now, scheduled: scheduled);
    final show = rules.shouldShow(s, moment, now);
    // Save "shown" before showing, so it can never appear twice.
    await _store.save(show ? s.copyWith(shown: true) : s);
    if (show && context.mounted) await showStarPrompt(context, _ref);
  });

  Future<void> _run(Future<void> Function() body) =>
      _queue = _queue.then((_) => body()).catchError((Object _) {});
}

final starPromptProvider = Provider<StarPrompt>((ref) => StarPrompt(ref));

/// Starts a quiet period whenever SOS opens (from any entry point) or
/// Doctor.AI spots an emergency. Called once from the router provider.
void watchQuietMoments(Ref ref, GoRouter router) {
  void quiet() => ref.read(starPromptProvider).quiet(ref.read(clockProvider)());
  void onRoute() {
    if (router.routerDelegate.currentConfiguration.uri.path.endsWith('/sos')) {
      quiet();
    }
  }

  router.routerDelegate.addListener(onRoute);
  ref.onDispose(() => router.routerDelegate.removeListener(onRoute));
  ref.listen(chatControllerProvider.select((s) => s.emergency), (_, next) {
    if (next != EmergencyKind.none) quiet();
  });
}

/// The dismissible prompt itself.
Future<void> showStarPrompt(BuildContext context, Ref ref) {
  final s = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) {
      final c = MuiedColors.of(sheet);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.screen,
            0,
            Space.screen,
            Space.l,
          ),
          child: Column(
            key: const Key('starPrompt'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.feedbackStarTitle,
                style: MuiedType.headline.copyWith(color: c.ink),
              ),
              const SizedBox(height: Space.s),
              Text(
                s.feedbackStarBody,
                style: MuiedType.body.copyWith(color: c.ink, height: 1.6),
              ),
              const SizedBox(height: Space.l),
              KitPrimaryButton(
                key: const Key('starPromptStar'),
                label: s.feedbackStarAction,
                icon: Icons.star_outline,
                onPressed: () {
                  Navigator.of(sheet).pop();
                  ref.read(feedbackLauncherProvider)(Uri.parse(repoUrl));
                },
              ),
              const SizedBox(height: Space.s),
              KitSecondaryButton(
                key: const Key('starPromptLater'),
                label: s.feedbackNotNow,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
