import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';

/// Everything printed on the card. Empty strings mean "not set".
class EmergencyCardData {
  const EmergencyCardData({
    this.name = '',
    this.bloodType = '',
    this.allergies = const [],
    this.conditions = const [],
    this.medicines = const [],
    this.contactName = '',
    this.contactPhone = '',
    required this.callNumber,
  });

  final String name, bloodType, contactName, contactPhone, callNumber;
  final List<String> allergies, conditions, medicines;
}

/// Logical size of the card. Rendered at [cardPixelRatio] it gives a
/// 1080 x 2340 PNG, a common phone lock screen size.
const cardLogicalSize = Size(360, 780);
const cardPixelRatio = 3.0;

const _bg = Color(0xFF000000);
const _fg = Color(0xFFFFFFFF);
const _muted = Color(0xFFD6D6D6);
const _red = Color(0xFFC62828);

/// High-contrast card laid out for a lock screen: the top quarter stays
/// empty for the clock, the facts fill the middle and shrink to fit, and
/// the call line sits in a red band at the bottom.
class EmergencyCardView extends StatelessWidget {
  const EmergencyCardView({super.key, required this.data, required this.ar});
  final EmergencyCardData data;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final t = l10nFor(ar ? 'ar' : 'en');
    String list(List<String> items) =>
        items.isEmpty ? t.emergencyCardNone : items.join(ar ? '، ' : ', ');
    const base = TextStyle(
      fontFamily: MuiedType.family,
      color: _fg,
      decoration: TextDecoration.none,
    );
    final contact = [
      data.contactName,
      data.contactPhone,
    ].where((e) => e.trim().isNotEmpty).join('  ');

    Widget field(String label, String value, {int maxLines = 3}) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: base.copyWith(
              fontSize: 13,
              color: _muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: base.copyWith(
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: SizedBox.fromSize(
        size: cardLogicalSize,
        child: ColoredBox(
          color: _bg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Room for the lock screen clock.
              const SizedBox(height: 190),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: LayoutBuilder(
                    builder: (context, box) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.topStart,
                      child: SizedBox(
                        width: box.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.emergencyCardHeading,
                              style: base.copyWith(
                                fontSize: 14,
                                color: _red,
                                letterSpacing: ar ? 0 : 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(
                                    data.name.trim().isEmpty
                                        ? ' '
                                        : data.name.trim(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: base.copyWith(
                                      fontSize: 28,
                                      height: 1.2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                _BloodBadge(
                                  value: data.bloodType.isEmpty
                                      ? '?'
                                      : data.bloodType,
                                  label: t.emergencyCardBloodType,
                                  base: base,
                                ),
                              ],
                            ),
                            field(
                              t.emergencyCardAllergies,
                              list(data.allergies),
                              maxLines: 4,
                            ),
                            field(
                              t.emergencyCardConditions,
                              list(data.conditions),
                            ),
                            field(
                              t.emergencyCardMedicines,
                              list(data.medicines),
                            ),
                            if (contact.isNotEmpty)
                              field(
                                t.emergencyCardContact,
                                contact,
                                maxLines: 2,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                color: _red,
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 34),
                child: Text(
                  t.emergencyCardCall(data.callNumber),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: base.copyWith(
                    fontSize: 24,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BloodBadge extends StatelessWidget {
  const _BloodBadge({
    required this.value,
    required this.label,
    required this.base,
  });
  final String value, label;
  final TextStyle base;

  @override
  Widget build(BuildContext context) => Container(
    width: 92,
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      color: _red,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          value,
          maxLines: 1,
          style: base.copyWith(
            fontSize: 30,
            height: 1.1,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: base.copyWith(fontSize: 11),
        ),
      ],
    ),
  );
}

/// Renders the card inside [boundaryKey] to PNG bytes (1080 x 2340).
Future<Uint8List> renderCardPng(GlobalKey boundaryKey) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: cardPixelRatio);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
