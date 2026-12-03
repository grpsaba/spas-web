import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spas_web/error_logs/models/error_log_model.dart';
import 'package:spas_web/error_logs/widgets/geo_attempt_sections.dart';
import 'package:spas_web/geo_tracking/geo_tracking_page.dart';
import 'package:spas_web/geo_tracking/models/geo_stats.dart';
import 'package:spas_web/geo_tracking/models/mobile_event.dart';
import 'package:spas_web/geo_tracking/models/phone_versions.dart';
import 'package:spas_web/geo_tracking/services/geo_tracking_service.dart';
import 'package:spas_web/geo_tracking/widgets/phone_versions_card.dart';
import 'package:spas_web/models/app_version.dart';

import 'phone_versions_fixtures.dart';

// Synthetic data only.
Map<String, dynamic> _errorLog({Object? patch}) => {
      'type': 'pointing_site',
      'errorType': 'gpsTimeoutError',
      'timestamp': Timestamp.fromDate(DateTime(2026, 11, 26, 8)),
      'supervisor': {'UID': 'sup1', 'firstName': 'Test', 'lastName': 'A'},
      'appVersion': '1.8.0+18',
      if (patch != null) 'patchNumber': patch,
      'deviceInfo': {'brand': 'tecno', 'model': 'KG5'},
      'attemptOutcome': 'timeout',
    };

void main() {
  group('AppVersionInfo', () {
    test('label adds « correctif N » only when a patch is set', () {
      expect(AppVersionInfo.label('1.8.0+18', 2), '1.8.0+18 · correctif 2');
      expect(AppVersionInfo.label('1.8.0+18', null), '1.8.0+18');
      expect(AppVersionInfo.label('1.8.0+18', 2, prefix: 'v'),
          'v1.8.0+18 · correctif 2');
      expect(AppVersionInfo.label('1.8.0+18', null, prefix: 'v'), 'v1.8.0+18');
      expect(AppVersionInfo.label(null, null), isNull);
      expect(AppVersionInfo.label(null, 3), 'correctif 3');
    });

    test('patchNumber parsing tolerates absent and odd values', () {
      expect(AppVersionInfo.parsePatchNumber(2), 2);
      expect(AppVersionInfo.parsePatchNumber(3.0), 3);
      expect(AppVersionInfo.parsePatchNumber('4'), 4);
      expect(AppVersionInfo.parsePatchNumber(null), isNull);
      expect(AppVersionInfo.parsePatchNumber(0), isNull);
      expect(AppVersionInfo.parsePatchNumber(-1), isNull);
      expect(AppVersionInfo.parsePatchNumber('abc'), isNull);
      expect(AppVersionInfo.parsePatchNumber(double.nan), isNull);
    });

    test('compare orders versions numerically, then the patch', () {
      expect(
          AppVersionInfo.compare('1.10.0+3', null, '1.8.0+18', 5) > 0, isTrue);
      expect(AppVersionInfo.compare('1.8.0+18', 2, '1.8.0+18', 1) > 0, isTrue);
      expect(
          AppVersionInfo.compare('1.8.0+18', 1, '1.8.0+18', null) > 0, isTrue);
      expect(AppVersionInfo.compare('1.8.0+18', 2, '1.8.0+18', 2), 0);
      expect(AppVersionInfo.compare(null, null, '1.0.0', null) < 0, isTrue);
    });
  });

  group('patchNumber in documents', () {
    test('mobile_events: with and without patchNumber', () {
      final patched =
          phoneEvent('u1', 'app_opened', DateTime(2026, 11, 26), patch: 2);
      expect(patched.patchNumber, 2);
      expect(patched.appVersionLabel, '1.8.0+18 · correctif 2');

      final plain = phoneEvent('u1', 'app_opened', DateTime(2026, 11, 26));
      expect(plain.patchNumber, isNull);
      expect(plain.appVersionLabel, '1.8.0+18');
    });

    test('error_logs: label, detail card and row label', () {
      final patched = ErrorLog.fromMap('l1', _errorLog(patch: 2));
      expect(patched.patchNumber, 2);
      expect(patched.appVersionLabel, '1.8.0+18 · correctif 2');
      expect(patched.appAndDeviceLabel, 'v1.8.0+18 · correctif 2 · Tecno KG5');
      expect(patched.toJson()['patchNumber'], 2);
      expect(
          patched
              .copyWithResolved(
                  resolvedBy: 'admin', resolvedAt: DateTime(2026, 11, 27))
              .patchNumber,
          2);

      final plain = ErrorLog.fromMap('l2', _errorLog());
      expect(plain.patchNumber, isNull);
      expect(plain.appVersionLabel, '1.8.0+18');
      expect(plain.appAndDeviceLabel, 'v1.8.0+18 · Tecno KG5');
    });

    testWidgets('error log detail shows the patch', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ErrorLogPhoneAttemptCard(
              log: ErrorLog.fromMap('l1', _errorLog(patch: 2))),
        ),
      ));
      expect(find.text('1.8.0+18 · correctif 2'), findsOneWidget);
    });

    test('pointings and stats group « correctif » separately', () {
      final records = [
        GeoPointingRecord.fromDocument({
          'supervisor': {'UID': 'a'},
          'pointingMethod': 'geo',
          'appVersion': '1.8.0+18',
          'patchNumber': 2,
        }, role: GeoRole.supervisor),
        GeoPointingRecord.fromDocument({
          'supervisor': {'UID': 'b'},
          'pointingMethod': 'geo',
          'appVersion': '1.8.0+18',
        }, role: GeoRole.supervisor),
      ];
      expect(records[0].patchNumber, 2);
      expect(records[1].patchNumber, isNull);
      final attempt = GeoAttemptRecord.fromErrorLog(
          ErrorLog.fromMap('l1', _errorLog(patch: 2)))!;
      expect(attempt.patchNumber, 2);

      final report =
          GeoStatsReport.aggregate(pointings: records, attempts: [attempt]);
      expect(report.byAppVersion.map((r) => r.label).toSet(),
          {'1.8.0+18 · correctif 2', '1.8.0+18'});
    });

    testWidgets('journal shows « v1.8.0+18 · correctif 2 »', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: MobileEventsTable(events: [
            phoneEvent('u1', 'app_opened', DateTime(2026, 11, 26, 8), patch: 2),
            phoneEvent('u2', 'app_opened', DateTime(2026, 11, 26, 9),
                model: 'A03'),
          ]),
        ),
      ));
      expect(find.text('Tecno KG5 · v1.8.0+18 · correctif 2'), findsOneWidget);
      expect(find.text('Tecno A03 · v1.8.0+18'), findsOneWidget);
    });
  });

  group('code push events', () {
    test('French labels, titles and details', () {
      expect(MobileEventLabels.label('code_push_checked'),
          'Recherche de correctif');
      expect(MobileEventLabels.label('code_push_downloaded'),
          'Correctif téléchargé');

      MobileEvent checked(String status) =>
          phoneEvent('u1', 'code_push_checked', DateTime(2026, 11, 26),
              data: {'status': status});
      expect(checked('upToDate').title, 'Recherche de correctif · à jour');
      expect(checked('upToDate').dataSummary,
          'Application à jour : aucun nouveau correctif');
      expect(checked('outdated').title,
          'Recherche de correctif · correctif disponible');
      expect(
          checked('restartRequired').dataSummary,
          'Correctif téléchargé : redémarrer l\'application pour '
          'l\'appliquer');
      expect(checked('unavailable').title,
          'Recherche de correctif · vérification indisponible');
      expect(checked('offline').dataSummary,
          'Hors ligne : vérification des correctifs impossible');
      expect(checked('later').title, 'Recherche de correctif · later');

      final downloaded = phoneEvent(
          'u1', 'code_push_downloaded', DateTime(2026, 11, 26),
          data: {'patchNumber': 3});
      expect(downloaded.title, 'Correctif téléchargé · correctif 3');
      expect(
          downloaded.dataSummary,
          'Correctif 3 téléchargé : il s\'appliquera au prochain '
          'redémarrage de l\'application');
    });
  });

  group('PhoneVersionsReport', () {
    test('latest version, patch and last seen per person', () {
      final report =
          PhoneVersionsReport.fromEvents(syntheticPhoneVersionEvents());
      expect(report.latestLabel, '1.8.0+18 · correctif 2');
      expect(report.upToDateCount, 2);
      expect(report.rows.map((r) => r.personKey).toList(),
          ['sup-e', 'chef-d', 'sup-b', 'chef-c', 'sup-a']);

      PhoneVersionRow row(String key) =>
          report.rows.firstWhere((r) => r.personKey == key);

      final a = row('sup-a');
      expect(a.personName, 'Superviseur A');
      expect(a.roleLabel, 'Superviseur');
      expect(a.versionLabel, '1.8.0+18 · correctif 2');
      expect(a.patchNumber, 2);
      expect(a.isLatest, isTrue);
      expect(a.lastSeen, DateTime(2026, 11, 26, 9, 12));
      expect(a.pendingPatch, isNull);
      expect(a.updateStatusLabel, 'à jour');
      expect(a.deviceModel, 'Tecno KG5');

      final b = row('sup-b');
      expect(b.versionLabel, '1.8.0+18 · correctif 1');
      expect(b.isLatest, isFalse);
      expect(b.pendingPatch, 2);
      expect(b.updateStatusLabel,
          'correctif 2 téléchargé, redémarrage nécessaire');

      final c = row('chef-c');
      expect(c.roleLabel, 'Chef de zone');
      expect(c.isLatest, isTrue);

      final d = row('chef-d');
      expect(d.versionLabel, '1.8.0+18');
      expect(d.patchLabel, 'aucun');
      expect(d.updateStatusLabel, 'hors ligne');

      final e = row('sup-e');
      expect(e.versionLabel, '1.7.0+16');
      expect(e.patchNumber, isNull);
      expect(e.updateStatusLabel, isNull);
      expect(e.lastSeen, DateTime(2026, 11, 22, 15, 5));
    });

    test('the most recent event gives the version, not the highest', () {
      final report = PhoneVersionsReport.fromEvents([
        phoneEvent('u1', 'app_opened', DateTime(2026, 11, 26, 10), patch: 2),
        // Reinstalled without the patch afterwards.
        phoneEvent('u1', 'app_opened', DateTime(2026, 11, 26, 11)),
        // Event without version: counts for « last seen » only.
        phoneEvent('u1', 'login', DateTime(2026, 11, 26, 12), version: null),
      ]);
      final row = report.rows.single;
      expect(row.versionLabel, '1.8.0+18');
      expect(row.versionSeenAt, DateTime(2026, 11, 26, 11));
      expect(row.lastSeen, DateTime(2026, 11, 26, 12));
    });

    test('events without person are ignored; empty input', () {
      final anonymous = MobileEvent.fromMap('x', {
        'event': 'app_opened',
        'appVersion': '1.8.0+18',
        'patchNumber': 1,
      });
      expect(PhoneVersionsReport.fromEvents([anonymous]).rows, isEmpty);
      final empty = PhoneVersionsReport.fromEvents(const []);
      expect(empty.rows, isEmpty);
      expect(empty.latestLabel, isNull);
    });
  });

  testWidgets('stats tab shows « Versions des téléphones »', (tester) async {
    tester.view.physicalSize = const Size(1600, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GeoStatsTab(
          loader: (start, end) async => GeoStatsLoadResult(
            report: GeoStatsReport.aggregate(pointings: [], attempts: []),
            truncatedCollections: const [],
            warnings: const [],
            phoneVersions:
                PhoneVersionsReport.fromEvents(syntheticPhoneVersionEvents()),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('phone-versions')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Versions des téléphones'), findsOneWidget);
    expect(
        find.text('Version la plus récente vue : 1.8.0+18 · correctif 2 — '
            '2 personnes sur 5'),
        findsOneWidget);
    expect(find.text('Superviseur A'), findsOneWidget);
    expect(find.text('1.8.0+18 · correctif 2'), findsNWidgets(2));
    expect(find.text('1.8.0+18 · correctif 1'), findsOneWidget);
    expect(find.text('Correctif 2 téléchargé, redémarrage nécessaire'),
        findsOneWidget);
    expect(find.text('26/11/2026 09:12'), findsOneWidget);
  });

  testWidgets('versions card when the journal is not readable', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: PhoneVersionsCard(report: null)),
    ));
    expect(
        find.text('Journal des actions mobiles non chargé.'), findsOneWidget);
  });
}
