import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/models/enums.dart';
import '../../l10n/l10n.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.profileTitle)),
      body: ProfileForm(
        onSaved: () async {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.profileSaved)));
        },
      ),
    );
  }
}

/// Edits the single profile row. Used by the profile page and onboarding.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, required this.onSaved, this.hint});

  final Future<void> Function() onSaved;
  final String? hint;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _name = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _allergies = TextEditingController();
  final _conditions = TextEditingController();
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
        _allergies.text = p.allergies;
        _conditions.text = p.chronicConditions;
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
            allergies: Value(_allergies.text.trim()),
            chronicConditions: Value(_conditions.text.trim()),
            emergencyContactName: Value(_contactName.text.trim()),
            emergencyContactPhone: Value(_contactPhone.text.trim()),
          ),
        );
    if (mounted) await widget.onSaved();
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const gap = SizedBox(height: 16);
    return ListView(
      padding: const EdgeInsetsDirectional.all(16),
      children: [
        if (widget.hint != null) ...[Text(widget.hint!), gap],
        TextField(
          key: const Key('nameField'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l.profileName),
        ),
        gap,
        OutlinedButton(
          key: const Key('birthDateButton'),
          onPressed: _pickDate,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              _birthDate == null
                  ? '${l.profileBirthDate}: ${l.profileSelectDate}'
                  : '${l.profileBirthDate}: '
                        '${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(_birthDate!)}',
            ),
          ),
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownButtonFormField<BloodType>(
                key: const Key('bloodTypeField'),
                initialValue: _blood,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.profileBloodType),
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
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<Sex>(
                key: const Key('sexField'),
                initialValue: _sex,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.profileSex),
                items: [
                  for (final s in Sex.values)
                    DropdownMenuItem(value: s, child: Text(_sexLabel(s))),
                ],
                onChanged: (v) => setState(() => _sex = v ?? _sex),
              ),
            ),
          ],
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('heightField'),
                controller: _height,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l.profileHeight),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const Key('weightField'),
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l.profileWeight),
              ),
            ),
          ],
        ),
        gap,
        TextField(
          key: const Key('allergiesField'),
          controller: _allergies,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: l.profileAllergies),
        ),
        gap,
        TextField(
          key: const Key('conditionsField'),
          controller: _conditions,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: l.profileConditions),
        ),
        gap,
        TextField(
          key: const Key('contactNameField'),
          controller: _contactName,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l.profileContactName),
        ),
        gap,
        TextField(
          key: const Key('contactPhoneField'),
          controller: _contactPhone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: l.profileContactPhone),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('saveProfileButton'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
