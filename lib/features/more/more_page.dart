import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/settings.dart';
import '../../core/db/database.dart';
import '../../core/text/split_items.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../backup/backup_ui.dart';
import '../profile/data/profile_repository.dart';
import 'more_kit.dart';

final _moreProfileProvider = StreamProvider<Profile?>(
  (ref) => ref.watch(profileRepositoryProvider).watch(),
);

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final m = context.l10n;
    final profile = ref.watch(_moreProfileProvider).value;
    final lock = ref.watch(settingsProvider).value?.lockEnabled ?? false;
    void go(String p) => context.push(p);

    return KitPage(
      title: l.tabMore,
      showBack: false,
      child: KitList(
        children: [
          _ProfileSummaryCard(
            profile: profile,
            onTap: () => go('/more/profile'),
          ),
          const SizedBox(height: Space.xxl),
          KitGroup(
            title: m.moreHealth,
            children: [
              KitRow(
                icon: Icons.person_outline,
                title: l.moreProfile,
                trailing: const KitChevron(),
                onTap: () => go('/more/profile'),
              ),
              KitRow(
                icon: Icons.description_outlined,
                title: l.moreShare,
                trailing: const KitChevron(),
                onTap: () => go('/more/share'),
              ),
              KitRow(
                icon: Icons.notifications_active_outlined,
                title: context.l10n.reminderHealthTitle,
                trailing: const KitChevron(),
                onTap: () => go('/more/reminder-check'),
              ),
            ],
          ),
          KitGroup(
            title: m.moreSafety,
            children: [
              KitRow(
                icon: Icons.emergency_outlined,
                title: l.moreSos,
                danger: true,
                trailing: const KitChevron(),
                onTap: () => go('/more/sos'),
              ),
              KitRow(
                icon: Icons.badge_outlined,
                title: context.l10n.emergencyCardTitle,
                subtitle: context.l10n.emergencyCardMoreRowHint,
                trailing: const KitChevron(),
                onTap: () => go('/more/emergency-card'),
              ),
              KitRow(
                icon: Icons.lock_outline,
                title: m.moreAppLock,
                trailing: _Value(lock ? m.moreOn : m.moreOff),
                onTap: () => go('/more/settings'),
              ),
            ],
          ),
          KitGroup(
            title: m.moreApp,
            children: [
              KitRow(
                icon: Icons.language,
                title: m.moreLanguage,
                trailing: const KitChevron(),
                onTap: () => go('/more/settings'),
              ),
              KitRow(
                icon: Icons.contrast,
                title: m.moreTheme,
                trailing: const KitChevron(),
                onTap: () => go('/more/settings'),
              ),
              KitRow(
                icon: Icons.auto_awesome_outlined,
                title: m.moreAiSettings,
                trailing: const KitChevron(),
                onTap: () => go('/more/settings'),
              ),
              KitRow(
                icon: Icons.info_outline,
                title: l.moreAbout,
                trailing: const KitChevron(),
                onTap: () => go('/more/about'),
              ),
              KitRow(
                icon: Icons.help_outline,
                title: context.l10n.helpMoreRow,
                trailing: const KitChevron(),
                onTap: () => go('/more/help'),
              ),
              KitRow(
                key: const Key('moreFeedback'),
                icon: Icons.feedback_outlined,
                title: context.l10n.feedbackTitle,
                trailing: const KitChevron(),
                onTap: () => go('/more/feedback'),
              ),
            ],
          ),
          const BackupGroup(),
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        text,
        style: MuiedType.label.copyWith(
          color: MuiedColors.of(context).inkMuted,
        ),
      ),
      const SizedBox(width: Space.xs),
      const KitChevron(),
    ],
  );
}

int? _ageOf(DateTime? birth, DateTime now) {
  if (birth == null) return null;
  var a = now.year - birth.year;
  if (now.month < birth.month ||
      (now.month == birth.month && now.day < birth.day)) {
    a--;
  }
  return a < 0 ? null : a;
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({required this.profile, required this.onTap});
  final Profile? profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    final m = context.l10n;
    final p = profile;
    final name = p?.name.trim() ?? '';
    final hasProfile = p != null && name.isNotEmpty;
    final age = _ageOf(p?.birthDate, DateTime.now());
    final blood = p == null || p.bloodType.name == 'unknown'
        ? '-'
        : p.bloodType.label;
    final allergies = p == null ? 0 : splitItems(p.allergies).length;

    // One button node: name, age, blood type and allergies read together.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(Radii.section),
          child: InkWell(
            key: const Key('profileSummaryCard'),
            borderRadius: BorderRadius.circular(Radii.section),
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.section),
                border: Border.all(color: c.line),
              ),
              padding: const EdgeInsetsDirectional.all(Space.l),
              child: Column(
                children: [
                  Row(
                    children: [
                      // The initial only decorates; the name follows.
                      ExcludeSemantics(
                        child: Container(
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            shape: BoxShape.circle,
                          ),
                          child: hasProfile
                              ? Text(
                                  name.characters.first.toUpperCase(),
                                  style: MuiedType.headline.copyWith(
                                    color: c.primary,
                                  ),
                                )
                              : Icon(
                                  Icons.person_outline,
                                  color: c.primary,
                                  size: 26,
                                ),
                        ),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasProfile ? name : m.moreSetUpProfile,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MuiedType.headline.copyWith(color: c.ink),
                            ),
                            if (!hasProfile)
                              Text(
                                m.moreSetUpProfileHint,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: MuiedType.label.copyWith(
                                  color: c.inkMuted,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const KitChevron(),
                    ],
                  ),
                  if (hasProfile) ...[
                    const SizedBox(height: Space.l),
                    Divider(height: 1, color: c.line),
                    const SizedBox(height: Space.m),
                    Row(
                      children: [
                        _Stat(m.moreAge, age?.toString() ?? '-'),
                        _Stat(m.moreBloodType, blood),
                        _Stat(m.moreAllergies, m.moreAllergyCount(allergies)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    // Read label first: "Blood type: O+".
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MuiedType.number.copyWith(fontSize: 18, color: c.ink),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MuiedType.caption.copyWith(color: c.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
