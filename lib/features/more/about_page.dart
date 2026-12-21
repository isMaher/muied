import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import 'more_kit.dart';

/// The installed build's version, e.g. "1.0.0 (1)"; null when the platform
/// cannot tell (widget tests without a mock).
final appVersionProvider = FutureProvider<String?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty) return null;
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version} (${info.buildNumber})';
  } on Object {
    return null;
  }
});

/// SIL OFL notices for the bundled fonts, shipped as assets.
const fontLicences = {
  'IBM Plex Sans Arabic': 'assets/fonts/IBMPlexSansArabic-OFL.txt',
  'Noto Naskh Arabic': 'assets/fonts/OFL-NotoNaskhArabic.txt',
  'Noto Sans': 'assets/fonts/OFL-NotoSans.txt',
};

/// One licence entry per bundled font, read from [bundle].
Stream<LicenseEntry> fontLicenceEntries(AssetBundle bundle) async* {
  for (final e in fontLicences.entries) {
    yield LicenseEntryWithLineBreaks([e.key], await bundle.loadString(e.value));
  }
}

bool _fontLicencesAdded = false;

/// Adds the font notices to [LicenseRegistry] once.
void registerFontLicences() {
  if (_fontLicencesAdded) return;
  _fontLicencesAdded = true;
  LicenseRegistry.addLicense(() => fontLicenceEntries(rootBundle));
}

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = MuiedColors.of(context);
    final version = ref.watch(appVersionProvider).value;
    return KitPage(
      title: l.moreAbout,
      child: KitList(
        children: [
          const SizedBox(height: Space.s),
          const Center(child: _AppMark(size: 88)),
          const SizedBox(height: Space.l),
          Text(
            l.appName,
            textAlign: TextAlign.center,
            style: MuiedType.display.copyWith(color: c.ink),
          ),
          if (version != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              l.aboutVersion(version),
              key: const Key('aboutVersion'),
              textAlign: TextAlign.center,
              style: MuiedType.label.copyWith(color: c.inkMuted),
            ),
          ],
          const SizedBox(height: Space.x3),
          Text(
            l.aboutPurpose,
            style: MuiedType.body.copyWith(color: c.ink, height: 1.6),
          ),
          const SizedBox(height: Space.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, size: 20, color: c.primary),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(
                  l.aboutPrivacy,
                  style: MuiedType.body.copyWith(color: c.ink, height: 1.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(Radii.section),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.aboutCredit,
                    style: MuiedType.label.copyWith(
                      color: c.inkMuted,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  Text(
                    l.aboutNotAffiliated,
                    style: MuiedType.label.copyWith(
                      color: c.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xxl),
          KitGroup(
            children: [
              KitRow(
                key: const Key('aboutLicences'),
                icon: Icons.description_outlined,
                title: l.aboutLicences,
                trailing: const KitChevron(),
                onTap: () {
                  registerFontLicences();
                  showLicensePage(
                    context: context,
                    applicationName: l.appName,
                    applicationVersion: version,
                    applicationIcon: const Padding(
                      padding: EdgeInsetsDirectional.all(Space.m),
                      child: _AppMark(size: 48),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The mark: a rounded document with two lines and a paperclip, white on teal.
class _AppMark extends StatelessWidget {
  const _AppMark({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Semantics(
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MarkPainter(c.primary)),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.bg);
  final Color bg;

  @override
  void paint(Canvas canvas, Size s) {
    final u = s.width / 100;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(24 * u)),
      Paint()..color = bg,
    );
    final white = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(28 * u, 22 * u, 44 * u, 58 * u),
        Radius.circular(8 * u),
      ),
      white,
    );
    final line = Paint()
      ..color = bg
      ..strokeWidth = 4 * u
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(36 * u, 50 * u), Offset(58 * u, 50 * u), line);
    canvas.drawLine(Offset(36 * u, 62 * u), Offset(52 * u, 62 * u), line);
    final clip = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF4FB6D2)
      ..strokeWidth = 4 * u
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(62 * u, 36 * u)
      ..lineTo(62 * u, 20 * u)
      ..arcToPoint(
        Offset(52 * u, 20 * u),
        radius: Radius.circular(5 * u),
        clockwise: false,
      )
      ..lineTo(52 * u, 38 * u)
      ..arcToPoint(
        Offset(62 * u, 38 * u),
        radius: Radius.circular(5 * u),
        clockwise: true,
      );
    canvas.drawPath(path, clip);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.bg != bg;
}
