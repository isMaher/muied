import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'record_detail_page.dart';
import 'record_form_page.dart';

export 'records_page.dart' show RecordsPage;

/// Child routes of `/records`. Mount them as `GoRoute(path: '/records',
/// builder: (_, _) => const RecordsPage(), routes: recordsSubRoutes())`.
List<GoRoute> recordsSubRoutes() => [
      GoRoute(
        path: 'new',
        builder: (BuildContext _, GoRouterState _) => const RecordFormPage(),
      ),
      GoRoute(
        path: ':id',
        builder: (_, state) =>
            RecordDetailPage(recordId: int.parse(state.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) => RecordFormPage(
                recordId: int.parse(state.pathParameters['id']!)),
          ),
        ],
      ),
    ];
