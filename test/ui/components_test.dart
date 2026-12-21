import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/app/theme.dart';
import 'package:mouid/l10n/l10n.dart';
import 'package:mouid/ui/gallery_page.dart';
import 'package:mouid/ui/ui.dart';

import 'ui_harness.dart';

const _longAr =
    'متابعة عيادة القلب والأوعية الدموية في مستشفى الملك خالد الجامعي';
const _longEn =
    'Cardiology and vascular follow-up at King Khalid University Hospital';

void main() {
  group('theme', () {
    test('registers MuiedColors and has no elevation or tint', () {
      for (final b in Brightness.values) {
        final t = buildTheme(b);
        final c = t.extension<MuiedColors>()!;
        expect(c, b == Brightness.dark ? MuiedColors.dark : MuiedColors.light);
        expect(t.colorScheme.surfaceTint, Colors.transparent);
        expect(t.scaffoldBackgroundColor, c.background);
        expect(t.textTheme.bodyLarge!.fontFamily, MuiedType.family);
        expect(t.cardTheme.elevation, 0);
        expect(t.bottomSheetTheme.elevation, 0);
        expect(t.dialogTheme.elevation, 0);
        expect(t.snackBarTheme.elevation, 0);
        expect(t.appBarTheme.scrolledUnderElevation, 0);
      }
    });
  });

  group('MuiedScaffold', () {
    testMatrix('compact shows the title, body and a 28 radius sheet', (
      tester,
      c,
    ) async {
      await pumpUi(
        tester,
        MuiedScaffold(
          title: c.lang == 'ar' ? _longAr : _longEn,
          actions: [TextAction(label: 'Edit', onPressed: () {})],
          showBack: true,
          body: const Center(child: Text('body')),
          bottomBar: BottomActionBar(primaryLabel: 'Save', onPrimary: () {}),
        ),
        lang: c.lang,
        brightness: c.brightness,
        scaffold: false,
      );
      expect(find.text('body'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      final sheet = tester.widget<Material>(
        find.byKey(const ValueKey('muied-sheet')),
      );
      expect(
        (sheet.shape! as RoundedRectangleBorder).borderRadius,
        const BorderRadius.vertical(top: Radius.circular(28)),
      );
      expect(
        find.descendant(
          of: find.byType(MuiedScaffold),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is BandPatternPainter,
          ),
        ),
        findsOneWidget,
      );
    });

    testMatrix('hero puts the header in a taller band', (tester, c) async {
      await pumpUi(
        tester,
        MuiedScaffold.hero(
          header: const SizedBox(height: 120, child: Text('greeting')),
          body: const Text('body'),
        ),
        lang: c.lang,
        brightness: c.brightness,
        scaffold: false,
      );
      expect(find.text('greeting'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      final top = tester
          .getTopLeft(find.byKey(const ValueKey('muied-sheet')))
          .dy;
      expect(top, greaterThanOrEqualTo(120));
    });

    testWidgets('back button pops the route', (tester) async {
      await pumpUi(
        tester,
        Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const MuiedScaffold(title: 'Inner', body: SizedBox()),
                ),
              ),
              child: const Text('open'),
            );
          },
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Inner'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('Inner'), findsNothing);
    });
  });

  group('SectionHeader', () {
    testMatrix('shows the title and fires the action', (tester, c) async {
      var taps = 0;
      await pumpUi(
        tester,
        SectionHeader(
          title: c.lang == 'ar' ? _longAr : _longEn,
          actionLabel: 'Show all',
          onAction: () => taps++,
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      await tester.tap(find.text('Show all'));
      expect(taps, 1);
    });

    testWidgets('has no action without a label', (tester) async {
      await pumpUi(tester, const SectionHeader(title: 'My records'));
      expect(find.byType(TextAction), findsNothing);
    });
  });

  group('MuiedTile', () {
    testMatrix('long text ellipsizes next to a trailing pill', (
      tester,
      c,
    ) async {
      var taps = 0;
      final long = c.lang == 'ar' ? _longAr : _longEn;
      await pumpUi(
        tester,
        Column(
          children: [
            MuiedTile(
              icon: Icons.description_outlined,
              title: long,
              subtitle: long,
              trailing: const CountdownPill(label: '2h 13m'),
              showChevron: true,
              onTap: () => taps++,
            ),
            MuiedTile(title: long, meta: '12 Dec'),
            MuiedGroup(
              children: [InfoRow(label: long, value: long)],
            ),
          ],
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(find.byType(MuiedGlyph), findsOneWidget);
      expect(tester.getSize(find.byType(MuiedGlyph)), const Size(40, 40));
      await tester.tap(find.byType(MuiedTile).first);
      expect(taps, 1);
    });

    testWidgets('glyph leads in the reading direction', (tester) async {
      await pumpUi(
        tester,
        const MuiedTile(icon: Icons.event_outlined, title: 'موعد'),
        lang: 'ar',
      );
      final glyph = tester.getCenter(find.byType(MuiedGlyph)).dx;
      final title = tester.getCenter(find.text('موعد')).dx;
      expect(glyph, greaterThan(title));
    });
  });

  group('CountdownPill', () {
    testMatrix('renders every tone with tabular figures', (tester, c) async {
      await pumpUi(
        tester,
        Wrap(
          children: [
            for (final t in CountdownTone.values)
              CountdownPill(
                label: '2h 13m ${t.name}',
                tone: t,
                icon: Icons.schedule,
              ),
          ],
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      final text = tester.widget<Text>(find.text('2h 13m urgent'));
      expect(
        text.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(text.style!.fontWeight, FontWeight.w600);
    });
  });

  group('buttons', () {
    testMatrix('are 44 high, semibold, and never overflow', (tester, c) async {
      final long = c.lang == 'ar' ? _longAr : _longEn;
      await pumpUi(
        tester,
        Column(
          children: [
            PrimaryButton(
              key: const ValueKey('p'),
              label: 'Save',
              onPressed: () {},
            ),
            SecondaryButton(
              key: const ValueKey('s'),
              label: 'Cancel',
              onPressed: () {},
            ),
            PrimaryButton(
              label: long * 2,
              icon: Icons.check,
              expand: true,
              onPressed: () {},
            ),
            SecondaryButton(
              label: long * 2,
              expand: true,
              danger: true,
              onPressed: () {},
            ),
            TextAction(label: 'Show all', onPressed: () {}),
          ],
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      for (final k in ['p', 's']) {
        final box = find.descendant(
          of: find.byKey(ValueKey(k)),
          matching: find.byType(Material),
        );
        expect(tester.getSize(box.first).height, 44);
      }
      final style = tester
          .widget<DefaultTextStyle>(
            find
                .ancestor(
                  of: find.text('Save'),
                  matching: find.byType(DefaultTextStyle),
                )
                .first,
          )
          .style;
      expect(style.fontWeight, FontWeight.w600);
    });

    testWidgets('loading shows a spinner and ignores taps', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        PrimaryButton(label: 'Save', loading: true, onPressed: () => taps++),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save'), findsNothing);
      await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('danger uses the coral treatment', (tester) async {
      await pumpUi(
        tester,
        PrimaryButton(label: 'SOS', danger: true, onPressed: () {}),
      );
      final m = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(FilledButton),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(m.color, MuiedColors.light.danger);
      expect(m.elevation, 0);
    });
  });

  group('BottomActionBar', () {
    testMatrix('puts the primary action at the end side', (tester, c) async {
      var saved = 0, cancelled = 0;
      await pumpUi(
        tester,
        Align(
          alignment: Alignment.bottomCenter,
          child: BottomActionBar(
            primaryLabel: 'Save',
            onPrimary: () => saved++,
            secondaryLabel: 'Cancel',
            onSecondary: () => cancelled++,
          ),
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      final save = tester.getCenter(find.text('Save')).dx;
      final cancel = tester.getCenter(find.text('Cancel')).dx;
      expect(c.lang == 'ar' ? save < cancel : save > cancel, isTrue);
      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Cancel'));
      expect((saved, cancelled), (1, 1));
    });

    testWidgets('a single action fills the width', (tester) async {
      await pumpUi(
        tester,
        BottomActionBar(primaryLabel: 'Create PDF', onPrimary: () {}),
      );
      expect(tester.getSize(find.byType(FilledButton)).width, 360 - 40);
    });
  });

  group('fields', () {
    testMatrix('all variants share the look and fit side by side', (
      tester,
      c,
    ) async {
      await pumpUi(
        tester,
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const LabeledField(
                label: 'Title',
                hint: 'Hint',
                helper: 'Helper',
              ),
              const LabeledField(
                label: 'Phone',
                errorText: 'Enter a phone number',
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LabeledDateField(
                      label: 'Date',
                      value: DateTime(2026, 12, 20),
                      onChanged: (_) {},
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledTimeField(
                      label: 'Time',
                      value: const TimeOfDay(hour: 8, minute: 30),
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
              LabeledDateField(
                label: 'Empty date',
                value: null,
                onChanged: (_) {},
              ),
              LabeledDropdownField<int>(
                label: 'Type',
                value: null,
                onChanged: (_) {},
                items: const [DropdownMenuItem(value: 1, child: Text('One'))],
              ),
            ],
          ),
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Enter a phone number'), findsOneWidget);
      final l = await AppLocalizations.delegate.load(Locale(c.lang));
      expect(find.text(l.uiSelectDate), findsOneWidget);
      expect(find.text(l.uiSelect), findsOneWidget);
      // The label is above the input, never floating inside it.
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.decoration!.labelText, isNull);
      expect(field.decoration!.label, isNull);
      expect(
        tester.getBottomLeft(find.text('Title')).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField).first).dy),
      );
    });

    testWidgets('LabeledField validates inside a Form and reports changes', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      String? typed;
      await pumpUi(
        tester,
        Form(
          key: form,
          child: LabeledField(
            label: 'Name',
            fieldKey: const ValueKey('name'),
            onChanged: (v) => typed = v,
            validator: (v) => (v ?? '').isEmpty ? 'Required' : null,
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Required'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('name')), 'Sara');
      expect(typed, 'Sara');
      expect(form.currentState!.validate(), isTrue);
    });

    testWidgets('date field opens the picker and returns the date', (
      tester,
    ) async {
      DateTime? picked;
      await pumpUi(
        tester,
        LabeledDateField(
          label: 'Date',
          value: DateTime(2026, 12, 20),
          onChanged: (v) => picked = v,
        ),
      );
      expect(find.text('Dec 20, 2026'), findsOneWidget);
      await tester.tap(find.byType(LabeledTapField));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(picked, DateTime(2026, 12, 15));
    });

    testWidgets('time field opens the picker', (tester) async {
      TimeOfDay? picked;
      await pumpUi(
        tester,
        LabeledTimeField(
          label: 'Time',
          value: const TimeOfDay(hour: 8, minute: 30),
          onChanged: (v) => picked = v,
        ),
      );
      expect(find.text('8:30 AM'), findsOneWidget);
      await tester.tap(find.byType(LabeledTapField));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(picked, const TimeOfDay(hour: 8, minute: 30));
    });

    testWidgets('dropdown reports the chosen value', (tester) async {
      String? value;
      await pumpUi(
        tester,
        StatefulBuilder(
          builder: (context, setState) => LabeledDropdownField<String>(
            label: 'Blood type',
            value: value,
            onChanged: (v) => setState(() => value = v),
            items: const [
              DropdownMenuItem(value: 'A+', child: Text('A+')),
              DropdownMenuItem(value: 'O+', child: Text('O+')),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('O+').last);
      await tester.pumpAndSettle();
      expect(value, 'O+');
      expect(find.text('O+'), findsOneWidget);
    });
  });

  group('MoreDetails', () {
    testMatrix('expands and collapses with a localized label', (
      tester,
      c,
    ) async {
      final l = await AppLocalizations.delegate.load(Locale(c.lang));
      await pumpUi(
        tester,
        const MoreDetails(
          children: [
            LabeledField(label: 'Diagnosis'),
            LabeledField(label: 'Notes'),
          ],
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(find.text('Diagnosis'), findsNothing);
      await tester.tap(find.text(l.uiMoreDetails));
      await tester.pumpAndSettle();
      expect(find.text('Diagnosis'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      await tester.tap(find.text(l.uiLessDetails));
      await tester.pumpAndSettle();
      expect(find.text('Diagnosis'), findsNothing);
    });

    testWidgets('collapsed children keep their state and stay in the form', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      await pumpUi(
        tester,
        Form(
          key: form,
          child: MoreDetails(
            initiallyExpanded: true,
            children: [
              LabeledField(
                label: 'Notes',
                fieldKey: const ValueKey('notes'),
                validator: (v) => (v ?? '').isEmpty ? 'Required' : null,
              ),
            ],
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.enterText(find.byKey(const ValueKey('notes')), 'kept');
      await tester.tap(find.text('Fewer details'));
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isTrue);
      await tester.tap(find.text('More details'));
      await tester.pumpAndSettle();
      expect(find.text('kept'), findsOneWidget);
    });
  });

  group('EmptyState', () {
    testMatrix('shows art, one sentence and one action', (tester, c) async {
      var taps = 0;
      await pumpUi(
        tester,
        SingleChildScrollView(
          child: Column(
            children: [
              for (final art in EmptyArt.values)
                EmptyState(
                  art: art,
                  compact: art != EmptyArt.records,
                  message: '${c.lang == 'ar' ? _longAr : _longEn} ${art.name}',
                  actionLabel: 'Add ${art.name}',
                  onAction: () => taps++,
                ),
            ],
          ),
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is EmptyArtPainter,
        ),
        findsNWidgets(3),
      );
      await tester.tap(find.text('Add records'));
      expect(taps, 1);
    });

    testWidgets('has no button without an action', (tester) async {
      await pumpUi(tester, const EmptyState(message: 'Nothing yet.'));
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(SecondaryButton), findsNothing);
    });
  });

  group('SegmentedFilter', () {
    testMatrix('selects, in fixed and scrollable modes', (tester, c) async {
      var value = 'all';
      await pumpUi(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              SegmentedFilter<String>(
                key: const ValueKey('fixed'),
                selected: value,
                onChanged: (v) => setState(() => value = v),
                segments: const [
                  FilterSegment(value: 'all', label: 'All'),
                  FilterSegment(value: 'med', label: 'Medicines'),
                  FilterSegment(value: 'appt', label: 'Appointments'),
                ],
              ),
              SegmentedFilter<int>(
                scrollable: true,
                selected: 0,
                onChanged: (_) {},
                segments: [
                  for (var i = 0; i < 8; i++)
                    FilterSegment(value: i, label: 'Prescriptions $i'),
                ],
              ),
            ],
          ),
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();
      expect(value, 'med');
      expect(
        tester.widget<Text>(find.text('Medicines')).style!.fontWeight,
        FontWeight.w600,
      );
      expect(
        tester.widget<Text>(find.text('All')).style!.fontWeight,
        FontWeight.w500,
      );
      // First segment sits at the start side.
      final all = tester.getCenter(find.text('All')).dx;
      final appt = tester.getCenter(find.text('Appointments')).dx;
      expect(c.lang == 'ar' ? all > appt : all < appt, isTrue);
    });
  });

  group('AddSheet', () {
    Future<GoRouter> pumpSheetHost(WidgetTester tester, UiCase c) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => showAddSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
          for (final p in [
            AddRoutes.record,
            AddRoutes.medicine,
            AddRoutes.appointment,
          ])
            GoRoute(
              path: p,
              builder: (_, s) => Scaffold(body: Text('at ${s.uri}')),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: buildTheme(c.brightness),
          locale: Locale(c.lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return router;
    }

    testMatrix('lists three labeled choices and no plus icon', (
      tester,
      c,
    ) async {
      final l = await AppLocalizations.delegate.load(Locale(c.lang));
      await pumpSheetHost(tester, c);
      expect(find.text(l.uiAddRecord), findsOneWidget);
      expect(find.text(l.uiAddMedicine), findsOneWidget);
      expect(find.text(l.uiAddAppointment), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
    });

    for (final (key, route) in [
      ('add-record', AddRoutes.record),
      ('add-medicine', AddRoutes.medicine),
      ('add-appointment', AddRoutes.appointment),
    ]) {
      testWidgets('$key opens $route', (tester) async {
        await pumpSheetHost(tester, uiCases.first);
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(find.text('at $route'), findsOneWidget);
        expect(find.byType(AddSheet), findsNothing);
      });
    }

    testWidgets('dismissing the sheet stays on the page', (tester) async {
      await pumpSheetHost(tester, uiCases.first);
      await tester.tapAt(const Offset(180, 40));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });
  });

  group('MuiedMark', () {
    testMatrix('paints at the requested size', (tester, c) async {
      await pumpUi(
        tester,
        const Row(
          children: [MuiedMark(size: 64), MuiedMark(size: 32, badge: false)],
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(tester.getSize(find.byType(MuiedMark).first), const Size(64, 64));
      expect(tester.getSize(find.byType(MuiedMark).last), const Size(32, 32));
    });
  });

  group('MuiedBottomNav', () {
    const items = [
      MuiedNavDestination(icon: Icons.home_outlined, label: 'Home'),
      MuiedNavDestination(icon: Icons.folder_outlined, label: 'Records'),
      MuiedNavDestination(icon: Icons.alarm_outlined, label: 'Reminders'),
      MuiedNavDestination(icon: Icons.chat_bubble_outline, label: 'Doctor.AI'),
      MuiedNavDestination(icon: Icons.more_horiz, label: 'More'),
    ];

    testMatrix('marks the active item with a teal pill', (tester, c) async {
      var index = 0;
      await pumpUi(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.bottomCenter,
            child: MuiedBottomNav(
              destinations: items,
              currentIndex: index,
              onSelected: (i) => setState(() => index = i),
            ),
          ),
        ),
        lang: c.lang,
        brightness: c.brightness,
      );
      expect(find.byType(MuiedNavItem), findsNWidgets(5));
      await tester.tap(find.byKey(const ValueKey('nav-2')));
      await tester.pumpAndSettle();
      expect(index, 2);
      final colors = c.brightness == Brightness.dark
          ? MuiedColors.dark
          : MuiedColors.light;
      Color? pill(int i) =>
          (tester
                      .widget<AnimatedContainer>(
                        find.descendant(
                          of: find.byKey(ValueKey('nav-$i')),
                          matching: find.byType(AnimatedContainer),
                        ),
                      )
                      .decoration!
                  as BoxDecoration)
              .color;
      expect(pill(2), colors.primary);
      expect(pill(0)!.a, 0);
      // The first destination sits at the start side.
      final first = tester.getCenter(find.byKey(const ValueKey('nav-0'))).dx;
      final last = tester.getCenter(find.byKey(const ValueKey('nav-4'))).dx;
      expect(c.lang == 'ar' ? first > last : first < last, isTrue);
    });

    testWidgets('survives large text', (tester) async {
      await pumpUi(
        tester,
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MuiedBottomNav(
            destinations: items,
            currentIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('gallery', () {
    testMatrix('every component renders in one scroll without overflow', (
      tester,
      c,
    ) async {
      await pumpUi(
        tester,
        const GalleryPage(),
        lang: c.lang,
        brightness: c.brightness,
        scaffold: false,
      );
      final list = find.byType(Scrollable).first;
      for (var i = 0; i < 12; i++) {
        await tester.drag(list, const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: 'scroll step $i');
      }
      expect(find.byType(MuiedBottomNav), findsWidgets);
    });
  });
}
