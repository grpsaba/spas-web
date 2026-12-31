import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:spas_web/labo_f501/models/labo_records.dart';
import 'package:spas_web/labo_f501/pages/labo_f501_page.dart';
import 'package:spas_web/labo_f501/providers/labo_f501_provider.dart';
import 'package:spas_web/labo_f501/services/labo_f501_service.dart';

// Synthetic records (no real data), as the lab app writes them.
final DateTime _now = DateTime.utc(2026, 12, 31, 9);

Map<String, dynamic> _common(DateTime time, {DateTime? receivedAt}) => {
      'time': Timestamp.fromDate(time),
      if (receivedAt != null) 'receivedAt': Timestamp.fromDate(receivedAt),
      'terminalId': 'F501-0a1b',
      'terminalLabel': 'Entrée bureau',
      'supervisorName': 'Awa Test',
      'appVersion': '0.25 AFIS',
    };

class _FakeService extends LaboF501Service {
  final pointages = StreamController<LaboSnapshot<LaboPointage>>.broadcast();
  final echecs = StreamController<LaboSnapshot<LaboEchec>>.broadcast();
  final fiches = StreamController<LaboSnapshot<LaboFiche>>.broadcast();
  final terminaux = StreamController<LaboSnapshot<LaboTerminal>>.broadcast();

  @override
  Stream<LaboSnapshot<LaboPointage>> watchPointages(DateTime day) =>
      pointages.stream;

  @override
  Stream<LaboSnapshot<LaboEchec>> watchEchecs(DateTime day) => echecs.stream;

  @override
  Stream<LaboSnapshot<LaboFiche>> watchFiches() => fiches.stream;

  @override
  Stream<LaboSnapshot<LaboTerminal>> watchTerminaux() => terminaux.stream;
}

void main() {
  testWidgets('header, tabs, hints, silencieux and French errors',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final service = _FakeService();
    final provider = LaboF501Provider(service: service, clock: () => _now)
      ..start();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ChangeNotifierProvider<LaboF501Provider>.value(
          value: provider,
          child: const LaboF501View(),
        ),
      ),
    ));

    final punchTime = DateTime.utc(2026, 12, 31, 8, 12, 3);
    service.pointages.add(LaboSnapshot([
      LaboPointage.fromMap('p1', {
        ..._common(punchTime,
            receivedAt: punchTime.add(const Duration(minutes: 7))),
        'name': 'Moussa Diarra',
        'agentCode': 'A123',
        'type': 'empreinte',
        'score': 87,
        'attempts': 1,
      }),
      LaboPointage.fromMap('p2', {
        ..._common(punchTime,
            receivedAt: punchTime.subtract(const Duration(minutes: 5))),
        'name': 'Awa Traoré',
        'type': 'manuel',
        'motive': 'Doigt blessé ou abîmé',
      }),
    ]));
    service.echecs.add(const LaboSnapshot([]));
    service.fiches.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
    service.terminaux.add(LaboSnapshot([
      LaboTerminal.fromMap('F501-0a1b', {
        ..._common(_now.subtract(const Duration(minutes: 20))),
        'battery': 80,
        'charging': true,
        'pending': 2,
        'fiches': 12,
      }),
    ]));
    await tester.pumpAndSettle();

    expect(find.text('jeudi 31/12/2026'), findsOneWidget);
    expect(find.text('En direct'), findsOneWidget);
    expect(find.text('Pointages (2)'), findsOneWidget);
    expect(find.text('Moussa Diarra'), findsOneWidget);
    expect(find.text('envoyé en différé (+7 min)'), findsOneWidget);
    expect(find.text('horloge du F501 à vérifier'), findsOneWidget);
    expect(find.text('Doigt blessé ou abîmé'), findsOneWidget);

    await tester.tap(find.text('Échecs (0)'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun échec de lecture ce jour.'), findsOneWidget);

    await tester.tap(find.text('Fiches'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Accès refusé'), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsNothing);

    await tester.tap(find.text('Terminaux (1)'));
    await tester.pumpAndSettle();
    expect(find.text('silencieux'), findsOneWidget);
    expect(find.text('80 %'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Unmount, then stop the listeners and the 30 s ticker.
    await tester.pumpWidget(const SizedBox());
    provider.dispose();
  });
}
