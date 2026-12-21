import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/db/database.dart';
import '../../core/models/enums.dart';
import '../../core/text/split_items.dart';
import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import '../more/more_kit.dart';
import 'data/profile_repository.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return KitPage(
      title: l.profileTitle,
      child: ProfileForm(
        onCancel: () => Navigator.maybePop(context),
        onSaved: () async {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.profileSaved)));
          await Navigator.maybePop(context);
        },
      ),
    );
  }
}

/// Edits the single profile row. Used by the profile page and onboarding.
/// With [onCancel] the actions live in a bottom bar (Cancel + Save);
/// without it a single Save button ends the form.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    super.key,
    required this.onSaved,
    this.hint,
    this.onCancel,
  });

  final Future<void> Function() onSaved;
  final String? hint;
  final VoidCallback? onCancel;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _name = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _allergies = TextEditingController();
  final _conditions = TextEditingController();
  List<String> _allergyItems = [];
  List<String> _conditionItems = [];
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  DateTime? _birthDate;
  Sex _sex = Sex.unspecified;
  BloodType _blood = BloodType.unknown;

  @override
  void initState() {
    super.initState();
    ref.read(profileRepositoryProvider).watch().first.then((p) {
      if (p == null || !mounted) return;
      setState(() {
        _name.text = p.name;
        _height.text = p.heightCm == null ? '' : _num(p.heightCm!);
        _weight.text = p.weightKg == null ? '' : _num(p.weightKg!);
        _allergyItems = splitItems(p.allergies);
        _conditionItems = splitItems(p.chronicConditions);
        _contactName.text = p.emergencyContactName;
        _contactPhone.text = p.emergencyContactPhone;
        _birthDate = p.birthDate;
        _sex = p.sex;
        _blood = p.bloodType;
      });
    });
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [
      _name,
      _height,
      _weight,
      _allergies,
      _conditions,
      _contactName,
      _contactPhone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    _commit(_allergies, _allergyItems);
    _commit(_conditions, _conditionItems);
    await ref
        .read(profileRepositoryProvider)
        .save(
          ProfilesCompanion(
            name: Value(_name.text.trim()),
            birthDate: Value(_birthDate),
            sex: Value(_sex),
            bloodType: Value(_blood),
            heightCm: Value(double.tryParse(_height.text.trim())),
            weightKg: Value(double.tryParse(_weight.text.trim())),
            allergies: Value(_allergyItems.join(', ')),
            chronicConditions: Value(_conditionItems.join(', ')),
            emergencyContactName: Value(_contactName.text.trim()),
            emergencyContactPhone: Value(_contactPhone.text.trim()),
          ),
        );
    if (mounted) await widget.onSaved();
  }

  void _commit(TextEditingController c, List<String> items) {
    for (final v in splitItems(c.text)) {
      if (!items.contains(v)) items.add(v);
    }
    c.clear();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (d != null) setState(() => _birthDate = d);
  }

  String _sexLabel(Sex s) => switch (s) {
    Sex.male => context.l10n.sexMale,
    Sex.female => context.l10n.sexFemale,
    Sex.unspecified => context.l10n.sexUnspecified,
  };

  InputDecoration _dec(BuildContext context, {String? hint}) {
    final c = MuiedColors.of(context);
    OutlineInputBorder border(Color col) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.control),
      borderSide: BorderSide(color: col),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: MuiedType.body.copyWith(color: c.inkMuted),
      filled: true,
      fillColor: c.surface,
      isDense: true,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: Space.m,
        vertical: 13,
      ),
      border: border(c.line),
      enabledBorder: border(c.line),
      focusedBorder: border(c.primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final m = context.l10n;
    final c = MuiedColors.of(context);
    final inkStyle = MuiedType.body.copyWith(color: c.ink);
    const gap = SizedBox(height: Space.l);
    const colGap = SizedBox(width: Space.m);
    final localeName = Localizations.localeOf(context).toString();

    final saveButton = KitPrimaryButton(
      key: const Key('saveProfileButton'),
      label: l.save,
      onPressed: _save,
    );

    final list = ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.screen,
        Space.xxl,
        Space.screen,
        Space.x3,
      ),
      children: [
        if (widget.hint != null) ...[
          Text(widget.hint!, style: MuiedType.body.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.xxl),
        ],
        _FormSection(
          title: m.profileBasics,
          children: [
            _Labeled(
              l.profileName,
              TextField(
                key: const Key('nameField'),
                controller: _name,
                style: inkStyle,
                textCapitalization: TextCapitalization.words,
                decoration: _dec(context),
              ),
            ),
            _Labeled(
              l.profileBirthDate,
              InkWell(
                key: const Key('birthDateButton'),
                borderRadius: BorderRadius.circular(Radii.control),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: _dec(context).copyWith(
                    suffixIcon: Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: c.inkMuted,
                    ),
                  ),
                  child: Text(
                    _birthDate == null
                        ? l.profileSelectDate
                        : DateFormat.yMMMd(localeName).format(_birthDate!),
                    style: _birthDate == null
                        ? inkStyle.copyWith(color: c.inkMuted)
                        : inkStyle,
                  ),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Labeled(
                    l.profileBloodType,
                    DropdownButtonFormField<BloodType>(
                      key: const Key('bloodTypeField'),
                      initialValue: _blood,
                      isExpanded: true,
                      style: inkStyle,
                      dropdownColor: c.surface,
                      borderRadius: BorderRadius.circular(Radii.control),
                      decoration: _dec(context),
                      items: [
                        for (final b in BloodType.values)
                          DropdownMenuItem(
                            value: b,
                            child: Text(
                              b == BloodType.unknown ? l.bloodUnknown : b.label,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _blood = v ?? _blood),
                    ),
                  ),
                ),
                colGap,
                Expanded(
                  child: _Labeled(
                    l.profileSex,
                    DropdownButtonFormField<Sex>(
                      key: const Key('sexField'),
                      initialValue: _sex,
                      isExpanded: true,
                      style: inkStyle,
                      dropdownColor: c.surface,
                      borderRadius: BorderRadius.circular(Radii.control),
                      decoration: _dec(context),
                      items: [
                        for (final s in Sex.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(
                              _sexLabel(s),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _sex = v ?? _sex),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        gap,
        _FormSection(
          title: m.profileBody,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Labeled(
                    l.profileHeight,
                    TextField(
                      key: const Key('heightField'),
                      controller: _height,
                      style: inkStyle,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _dec(context),
                    ),
                  ),
                ),
                colGap,
                Expanded(
                  child: _Labeled(
                    l.profileWeight,
                    TextField(
                      key: const Key('weightField'),
                      controller: _weight,
                      style: inkStyle,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _dec(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        gap,
        _FormSection(
          title: m.profileMedical,
          children: [
            _ChipField(
              label: l.profileAllergies,
              fieldKey: const Key('allergiesField'),
              controller: _allergies,
              items: _allergyItems,
              decoration: _dec(context, hint: m.profileTypeAndAdd),
              addLabel: m.profileAdd,
              emptyLabel: m.profileNoneYet,
              onChanged: () => setState(() {}),
              onCommit: () =>
                  setState(() => _commit(_allergies, _allergyItems)),
            ),
            _ChipField(
              label: l.profileConditions,
              fieldKey: const Key('conditionsField'),
              controller: _conditions,
              items: _conditionItems,
              decoration: _dec(context, hint: m.profileTypeAndAdd),
              addLabel: m.profileAdd,
              emptyLabel: m.profileNoneYet,
              onChanged: () => setState(() {}),
              onCommit: () =>
                  setState(() => _commit(_conditions, _conditionItems)),
            ),
          ],
        ),
        gap,
        _FormSection(
          title: m.profileEmergency,
          children: [
            _Labeled(
              l.profileContactName,
              TextField(
                key: const Key('contactNameField'),
                controller: _contactName,
                style: inkStyle,
                textCapitalization: TextCapitalization.words,
                decoration: _dec(context),
              ),
            ),
            _Labeled(
              l.profileContactPhone,
              TextField(
                key: const Key('contactPhoneField'),
                controller: _contactPhone,
                style: inkStyle,
                keyboardType: TextInputType.phone,
                // Digits and "+" read left to right even in Arabic; keep
                // the field aligned with the rest of the form.
                textDirection: TextDirection.ltr,
                textAlign: Directionality.of(context) == TextDirection.rtl
                    ? TextAlign.right
                    : TextAlign.left,
                decoration: _dec(context),
              ),
            ),
          ],
        ),
        if (widget.onCancel == null) ...[
          const SizedBox(height: Space.xxl),
          saveButton,
        ],
      ],
    );

    if (widget.onCancel == null) return list;
    return Column(
      children: [
        Expanded(child: list),
        KitBottomBar(
          children: [
            KitSecondaryButton(
              key: const Key('cancelProfileButton'),
              label: m.profileCancel,
              onPressed: widget.onCancel,
            ),
            saveButton,
          ],
        ),
      ],
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: MuiedType.headline.copyWith(color: c.ink)),
        ),
        const SizedBox(height: Space.m),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: Space.m),
          children[i],
        ],
      ],
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled(this.label, this.child);
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: Space.xs + 2),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MuiedType.label.copyWith(
              color: c.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Text input plus removable chips; the stored value is a comma list.
class _ChipField extends StatelessWidget {
  const _ChipField({
    required this.label,
    required this.fieldKey,
    required this.controller,
    required this.items,
    required this.decoration,
    required this.addLabel,
    required this.emptyLabel,
    required this.onChanged,
    required this.onCommit,
  });

  final String label, addLabel, emptyLabel;
  final Key fieldKey;
  final TextEditingController controller;
  final List<String> items;
  final InputDecoration decoration;
  final VoidCallback onChanged, onCommit;

  @override
  Widget build(BuildContext context) {
    final c = MuiedColors.of(context);
    return _Labeled(
      label,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  style: MuiedType.body.copyWith(color: c.ink),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onCommit(),
                  decoration: decoration,
                ),
              ),
              const SizedBox(width: Space.s),
              TextButton(
                onPressed: onCommit,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  foregroundColor: c.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.control),
                  ),
                  textStyle: MuiedType.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(addLabel),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          if (items.isEmpty)
            Text(emptyLabel, style: MuiedType.label.copyWith(color: c.inkMuted))
          else
            Wrap(
              spacing: Space.s,
              children: [
                for (final it in items)
                  // Tapping a chip removes it: say so, and give it a 48dp
                  // hit area around the 32dp chip.
                  Semantics(
                    container: true,
                    button: true,
                    label: context.l10n.a11yRemove(it),
                    excludeSemantics: true,
                    onTap: () {
                      items.remove(it);
                      onChanged();
                    },
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.control),
                      onTap: () {
                        items.remove(it);
                        onChanged();
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Center(
                          widthFactor: 1,
                          child: Container(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              Space.m,
                              6,
                              Space.s,
                              6,
                            ),
                            decoration: BoxDecoration(
                              color: c.accentSoft,
                              borderRadius: BorderRadius.circular(
                                Radii.control,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 220,
                                  ),
                                  child: Text(
                                    it,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MuiedType.label.copyWith(
                                      color: c.onAccentSoft,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: Space.xs),
                                Icon(
                                  Icons.close,
                                  size: 14,
                                  color: c.onAccentSoft,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
