// Synthetic `mobile_events` for « Versions des téléphones » (tests and the
// preview image). No real names, ids or phones.
import 'package:spas_web/geo_tracking/models/mobile_event.dart';

MobileEvent phoneEvent(
  String userId,
  String event,
  DateTime at, {
  String? name,
  String role = 'supervisor',
  String? version = '1.8.0+18',
  Object? patch,
  Map<String, dynamic> data = const {},
  String model = 'KG5',
}) =>
    MobileEvent.fromMap('$userId-$event-${at.millisecondsSinceEpoch}', {
      'event': event,
      'clientTimestamp': at.toIso8601String(),
      'role': role,
      'userId': userId,
      'userName': name ?? 'Personne $userId',
      if (version != null) 'appVersion': version,
      if (patch != null) 'patchNumber': patch,
      'deviceInfo': {'brand': 'tecno', 'model': model},
      'data': data,
    });

/// Five people over a week: two on the latest patch, one with the patch
/// downloaded but not restarted, one without patch, one on an older build.
List<MobileEvent> syntheticPhoneVersionEvents() {
  DateTime day(int d, int h, [int m = 0]) => DateTime(2026, 11, d, h, m);
  return [
    // Superviseur A: patch 1 then patch 2 (latest).
    phoneEvent('sup-a', 'app_opened', day(21, 7),
        name: 'Superviseur A', patch: 1),
    phoneEvent('sup-a', 'code_push_downloaded', day(21, 7, 2),
        name: 'Superviseur A', patch: 1, data: {'patchNumber': 2}),
    phoneEvent('sup-a', 'app_opened', day(25, 7, 30),
        name: 'Superviseur A', patch: 2),
    phoneEvent('sup-a', 'code_push_checked', day(25, 7, 31),
        name: 'Superviseur A', patch: 2, data: {'status': 'upToDate'}),
    phoneEvent('sup-a', 'pointing_saved', day(26, 9, 12),
        name: 'Superviseur A', patch: 2),
    // Superviseur B: downloaded patch 2, still runs patch 1.
    phoneEvent('sup-b', 'app_opened', day(24, 8),
        name: 'Superviseur B', patch: 1, model: 'A03'),
    phoneEvent('sup-b', 'code_push_downloaded', day(24, 8, 1),
        name: 'Superviseur B',
        patch: 1,
        data: {'patchNumber': 2},
        model: 'A03'),
    phoneEvent('sup-b', 'code_push_checked', day(24, 8, 2),
        name: 'Superviseur B',
        patch: 1,
        data: {'status': 'restartRequired'},
        model: 'A03'),
    phoneEvent('sup-b', 'pointing_saved', day(26, 10, 40),
        name: 'Superviseur B', patch: 1, model: 'A03'),
    // Chef de zone C: latest patch.
    phoneEvent('chef-c', 'app_opened', day(26, 6, 50),
        name: 'Chef de zone C',
        role: 'zone_chief',
        patch: 2,
        model: 'Spark 10'),
    phoneEvent('chef-c', 'code_push_checked', day(26, 6, 51),
        name: 'Chef de zone C',
        role: 'zone_chief',
        patch: 2,
        data: {'status': 'upToDate'},
        model: 'Spark 10'),
    // Chef de zone D: no patch, phone offline when checking.
    phoneEvent('chef-d', 'app_opened', day(23, 12),
        name: 'Chef de zone D', role: 'zone_chief', model: 'A03'),
    phoneEvent('chef-d', 'code_push_checked', day(23, 12, 1),
        name: 'Chef de zone D',
        role: 'zone_chief',
        data: {'status': 'offline'},
        model: 'A03'),
    // Superviseur E: older build, never sends patchNumber.
    phoneEvent('sup-e', 'pointing_saved', day(22, 15, 5),
        name: 'Superviseur E', version: '1.7.0+16', model: 'KG5'),
  ];
}
