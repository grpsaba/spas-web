import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spas_web/labo_f501/models/labo_fields.dart';
import 'package:spas_web/labo_f501/models/labo_records.dart';
import 'package:spas_web/labo_f501/models/labo_summary.dart';
import 'package:spas_web/labo_f501/providers/labo_f501_provider.dart';
import 'package:spas_web/labo_f501/services/labo_f501_service.dart';

// Synthetic documents shaped like the lab contract (no real data).
Map<String, dynamic> _common({
  DateTime? time,
  DateTime? receivedAt,
  String terminalId = 'F501-0a1b',
  String terminalLabel = 'Entrée bureau',
}) {
  final at = time ?? DateTime.utc(2026, 12, 31, 8, 12, 3);
  return {
    'date': at.toIso8601String(),
    'time': Timestamp.fromDate(at),
    if (receivedAt != null) 'receivedAt': Timestamp.fromDate(receivedAt),
    'tenantId': 'ml',
    'departmentId': null,
    'terminalId': terminalId,
    'terminalLabel': terminalLabel,
    'supervisorId': 'uid-sup',
    'supervisorName': 'Awa Test',
    'appVersion': '0.25 AFIS',
  };
}

LaboPointage _pointage(String id,
        {String type = 'empreinte',
        String? agentCode,
        String? ficheId,
        String? name,
        String terminalId = 'F501-0a1b'}) =>
    LaboPointage.fromMap(id, {
      ..._common(terminalId: terminalId),
      'type': type,
      'agentCode': agentCode,
      'ficheId': ficheId,
      'name': name,
    });

class _FakeService extends LaboF501Service {
  final days = <DateTime>[];
  final pointages = StreamController<LaboSnapshot<LaboPointage>>.broadcast();
  final echecs = StreamController<LaboSnapshot<LaboEchec>>.broadcast();
  final fiches = StreamController<LaboSnapshot<LaboFiche>>.broadcast();
  final terminaux = StreamController<LaboSnapshot<LaboTerminal>>.broadcast();

  @override
  Stream<LaboSnapshot<LaboPointage>> watchPointages(DateTime day) {
    days.add(day);
    return pointages.stream;
  }

  @override
  Stream<LaboSnapshot<LaboEchec>> watchEchecs(DateTime day) => echecs.stream;

  @override
  Stream<LaboSnapshot<LaboFiche>> watchFiches() => fiches.stream;

  @override
  Stream<LaboSnapshot<LaboTerminal>> watchTerminaux() => terminaux.stream;
}

void main() {
  group('parsing', () {
    test('fingerprint punch with every field', () {
      final p = LaboPointage.fromMap('u1', {
        ..._common(),
        'ficheId': 'f-1',
        'name': ' Moussa Diarra ',
        'agentCode': 'A123',
        'phone': '+22370000000',
        'type': 'empreinte',
        'score': 87,
        'quality': 60,
        'engine': 'AFIS',
        'threshold': 40,
        'attempts': 2,
        'delayMs': 850,
      });
      expect(p.isEmpreinte, isTrue);
      expect(p.name, 'Moussa Diarra');
      expect(p.meta.time, DateTime.utc(2026, 12, 31, 8, 12, 3));
      expect(p.meta.time!.isUtc, isTrue);
      expect(p.meta.terminalDisplay, 'Entrée bureau');
      expect(p.meta.departmentId, isNull);
      expect(p.detail, 'Score 87 (seuil 40) · 2 essais · qualité 60 · 850 ms · AFIS');
      expect(formatLaboTime(p.meta.time), '08:12:03');
    });

    test('manual punch shows its motive', () {
      final p = _pointage('u2', type: 'manuel');
      expect(p.isManuel, isTrue);
      expect(p.typeLabel, 'Manuel');
      expect(p.detail, 'Motif non précisé');
      final withMotive = LaboPointage.fromMap('u3', {
        ..._common(),
        'type': 'MANUEL',
        'motive': 'Lecteur en panne',
      });
      expect(withMotive.isManuel, isTrue);
      expect(withMotive.detail, 'Lecteur en panne');
    });

    test('missing, null or wrong types never throw', () {
      final p = LaboPointage.fromMap('bad', {
        'time': 'pas une date',
        'name': 42,
        'agentCode': {'nested': true},
        'score': 'abc',
        'attempts': '3',
        'delayMs': 12.6,
        'type': null,
        'terminalId': ['x'],
      });
      expect(p.meta.time, isNull);
      expect(p.name, '42');
      expect(p.agentCode, isNull);
      expect(p.score, isNull);
      expect(p.attempts, 3);
      expect(p.delayMs, 13);
      expect(p.typeLabel, 'Inconnu');
      expect(p.terminalId, isNull);
      expect(p.meta.terminalDisplay, '—');

      expect(() => LaboEchec.fromMap('e', const {}), returnsNormally);
      expect(() => LaboFiche.fromMap('f', const {}), returnsNormally);
      expect(() => LaboTerminal.fromMap('t', const {}), returnsNormally);
    });

    test('ISO date is used when time is missing', () {
      final p = LaboPointage.fromMap('u', {'date': '2026-12-31T08:12:03.123Z'});
      expect(p.meta.time, DateTime.utc(2026, 12, 31, 8, 12, 3, 123));
    });

    test('failure: -1 means no score', () {
      final e = LaboEchec.fromMap('e1', {
        ..._common(),
        'reason': 'non reconnu',
        'attempts': 3,
        'bestScore': -1,
        'otherBest': -1,
      });
      expect(e.reasonLabel, 'Non reconnu');
      expect(e.bestScore, isNull);
      expect(e.scoresLabel, '—');
      final ambigu = LaboEchec.fromMap('e2',
          {'reason': 'ambigu', 'bestScore': 41, 'otherBest': 39});
      expect(ambigu.scoresLabel, '41 (suivant : 39)');
    });

    test('fiche: id fallback and state', () {
      final f = LaboFiche.fromMap('doc-id', {
        ..._common(),
        'validated': true,
        'deleted': 'true',
        'poses': '3+3',
      });
      expect(f.ficheId, 'doc-id');
      expect(f.isDeleted, isTrue);
      expect(f.statusLabel, 'Supprimée');
      expect(LaboFiche.fromMap('x', {'validated': false}).statusLabel,
          'Non validée');
    });
  });

  group('timing', () {
    final time = DateTime.utc(2026, 12, 31, 8);

    test('hints from receivedAt', () {
      expect(LaboTimingHint.of(time, null), isNull);
      expect(LaboTimingHint.of(time, time.add(const Duration(minutes: 2))),
          isNull);
      final delayed = LaboTimingHint.of(time, time.add(const Duration(minutes: 7)))!;
      expect(delayed.kind, LaboTimingKind.delayed);
      expect(delayed.label, 'envoyé en différé (+7 min)');
      expect(
          LaboTimingHint.of(time, time.add(const Duration(minutes: 65)))!.label,
          'envoyé en différé (+1 h 05)');
      final ahead =
          LaboTimingHint.of(time, time.subtract(const Duration(minutes: 3)))!;
      expect(ahead.kind, LaboTimingKind.clockSuspect);
      expect(ahead.label, 'horloge du F501 à vérifier');
      expect(
          LaboTimingHint.of(time, time.add(const Duration(days: 1, minutes: 1)))!
              .kind,
          LaboTimingKind.clockSuspect);
    });

    test('silencieux uses receivedAt when present', () {
      final now = DateTime.utc(2026, 12, 31, 9);
      final byServer = LaboTerminal.fromMap('F501-1', _common(
        time: now.subtract(const Duration(hours: 2)), // F501 clock is late
        receivedAt: now.subtract(const Duration(minutes: 4)),
      ));
      expect(byServer.isSilent(now), isFalse);
      final byClock = LaboTerminal.fromMap('F501-2',
          _common(time: now.subtract(const Duration(minutes: 16))));
      expect(byClock.isSilent(now), isTrue);
      expect(LaboTerminal.fromMap('F501-3', const {}).isSilent(now), isTrue);
      expect(LaboTerminal.fromMap('F501-3', const {}).terminalId, 'F501-3');
    });

    test('Mali day is the UTC day', () {
      expect(LaboDay.today(DateTime.utc(2026, 12, 31, 23, 59)),
          DateTime.utc(2026, 12, 31));
      expect(LaboDay.of(DateTime(2026, 12, 31)), DateTime.utc(2026, 12, 31));
      expect(LaboDay.endOf(DateTime.utc(2026, 12, 31)), DateTime.utc(2027));
      expect(formatLaboDay(DateTime.utc(2026, 12, 31)), 'jeudi 31/12/2026');
    });
  });

  group('summary', () {
    test('counters and distinct people', () {
      final pointages = [
        _pointage('1', agentCode: 'A1', ficheId: 'f1'),
        _pointage('2', agentCode: 'a1', ficheId: 'f9'), // same code
        _pointage('3', type: 'manuel', ficheId: 'f2'),
        _pointage('4', type: 'manuel', name: 'Awa'),
        _pointage('5'), // no identity: not counted as a person
      ];
      final counters = LaboDayCounters.compute(
          pointages, [LaboEchec.fromMap('e', _common())]);
      expect(counters.empreintes, 3);
      expect(counters.manuels, 2);
      expect(counters.echecs, 1);
      expect(counters.personnes, 3);
    });

    test('terminal filter and options', () {
      final records = [
        _pointage('1', terminalId: 'F501-b'),
        _pointage('2', terminalId: 'F501-a'),
      ];
      expect(filterByTerminal(records, null), hasLength(2));
      expect(filterByTerminal(records, 'F501-a').single.id, '2');
      final options = laboTerminalOptions(
        terminaux: [
          LaboTerminal.fromMap('F501-b', {'terminalLabel': 'Superviseur terrain'}),
        ],
        others: records,
        selectedId: 'F501-z',
      );
      expect(options.map((o) => o.display), [
        'Entrée bureau (F501-a)',
        'F501-z',
        'Superviseur terrain (F501-b)',
      ]);
    });

    test('errors are French, never raw', () {
      final denied = laboErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
          'pointages');
      expect(denied, startsWith('Accès refusé'));
      expect(denied, isNot(contains('permission-denied')));
      expect(laboErrorMessage(StateError('boom'), 'fiches'),
          'Impossible de charger les fiches. Actualisez la page.');
    });
  });

  group('provider', () {
    test('live sections, terminal filter, day change and errors', () async {
      final service = _FakeService();
      final provider = LaboF501Provider(
        service: service,
        clock: () => DateTime.utc(2026, 12, 31, 9),
      )..start();
      expect(provider.day, DateTime.utc(2026, 12, 31));
      expect(provider.isToday, isTrue);
      expect(provider.pointagesSection.loading, isTrue);

      service.pointages.add(LaboSnapshot([
        _pointage('1', agentCode: 'A1'),
        _pointage('2', type: 'manuel', name: 'Awa', terminalId: 'F501-c'),
      ]));
      service.terminaux.addError(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.pointagesSection.loading, isFalse);
      expect(provider.counters.empreintes, 1);
      expect(provider.counters.manuels, 1);
      expect(provider.terminauxSection.error, startsWith('Accès refusé'));
      expect(provider.terminalOptions.map((o) => o.id),
          containsAll(<String>['F501-0a1b', 'F501-c']));

      provider.setTerminal('F501-c');
      expect(provider.pointages.single.id, '2');
      expect(provider.counters.empreintes, 0);

      provider.previousDay();
      expect(provider.day, DateTime.utc(2026, 12, 30));
      expect(provider.isToday, isFalse);
      expect(provider.pointagesSection.loading, isTrue);
      expect(service.days.last, DateTime.utc(2026, 12, 30));

      provider.nextDay();
      provider.nextDay(); // cannot go after today
      expect(provider.day, DateTime.utc(2026, 12, 31));

      provider.dispose();
    });

    testWidgets('a screen following today moves on at midnight',
        (tester) async {
      final service = _FakeService();
      var clock = DateTime.utc(2026, 12, 31, 23, 59, 50);
      final provider = LaboF501Provider(service: service, clock: () => clock)
        ..start();
      expect(provider.day, DateTime.utc(2026, 12, 31));

      clock = DateTime.utc(2027, 1, 1, 0, 0, 20);
      await tester.pump(LaboF501Provider.tick);
      expect(provider.day, DateTime.utc(2027));
      expect(service.days.last, DateTime.utc(2027));
      expect(provider.isToday, isTrue);

      // A day chosen by hand stays chosen.
      provider.previousDay();
      clock = DateTime.utc(2027, 1, 2, 0, 0, 20);
      await tester.pump(LaboF501Provider.tick);
      expect(provider.day, DateTime.utc(2026, 12, 31));

      provider.dispose();
    });
  });
}
