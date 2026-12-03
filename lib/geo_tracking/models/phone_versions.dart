import 'package:spas_web/models/app_version.dart';

import 'geo_stats.dart';
import 'mobile_event.dart';

/// Latest app version (and Shorebird patch) seen for one person in
/// `mobile_events`: answers « who has the patch? ».
class PhoneVersionRow {
  PhoneVersionRow({
    required this.personKey,
    required this.personName,
    this.role,
  });

  final String personKey;
  final String personName;

  /// `supervisor` / `zone_chief` as written by the phone.
  final String? role;

  String? appVersion;
  int? patchNumber;
  String? deviceModel;

  /// Time of the event that gave [appVersion].
  DateTime? versionSeenAt;

  /// Most recent action of the person over the period.
  DateTime? lastSeen;

  /// `status` of the latest `code_push_checked`.
  String? lastCheckStatus;
  DateTime? _lastCheckAt;

  int? _downloadedPatch;
  String? _downloadedFor;
  DateTime? _downloadedAt;

  /// True when the row runs the most recent version + patch of the report.
  bool isLatest = false;

  /// « 1.8.0+18 · correctif 2 », « 1.8.0+18 », or « Version inconnue ».
  String get versionLabel =>
      AppVersionInfo.label(appVersion, patchNumber) ?? unknownVersionLabel;

  /// « 2 », or « aucun » for a version without patch.
  String get patchLabel => patchNumber == null
      ? (appVersion == null ? '—' : 'aucun')
      : '$patchNumber';

  String get roleLabel => GeoRole.label(role);

  /// Patch downloaded by the phone but not running yet (it is applied when
  /// the app restarts). Null when none.
  int? get pendingPatch {
    final downloaded = _downloadedPatch;
    if (downloaded == null) return null;
    if (_downloadedFor != null &&
        appVersion != null &&
        _downloadedFor != appVersion) {
      return null;
    }
    return downloaded > (patchNumber ?? 0) ? downloaded : null;
  }

  /// « correctif 3 téléchargé, redémarrage nécessaire », « à jour »…, or
  /// null when the phone never reported a patch check.
  String? get updateStatusLabel {
    final pending = pendingPatch;
    if (pending != null) {
      return '${AppVersionInfo.patchLabel(pending)} téléchargé, '
          'redémarrage nécessaire';
    }
    return CodePushEvents.statusLabel(lastCheckStatus);
  }

  void _add(MobileEvent event) {
    final time = event.time;
    if (_isAfter(time, lastSeen)) lastSeen = time;

    if (event.appVersion != null &&
        (appVersion == null ||
            _isAfter(time, versionSeenAt) ||
            (_sameTime(time, versionSeenAt) &&
                AppVersionInfo.compare(event.appVersion, event.patchNumber,
                        appVersion, patchNumber) >
                    0))) {
      appVersion = event.appVersion;
      patchNumber = event.patchNumber;
      versionSeenAt = time;
      deviceModel = event.device?.modelLabel ?? deviceModel;
    }

    if (event.event == CodePushEvents.checked &&
        (_lastCheckAt == null || _isAfter(time, _lastCheckAt))) {
      final status = event.data['status']?.toString().trim();
      if (status != null && status.isNotEmpty) {
        lastCheckStatus = status;
        _lastCheckAt = time;
      }
    }

    if (event.event == CodePushEvents.downloaded) {
      final patch = AppVersionInfo.parsePatchNumber(event.data['patchNumber']);
      if (patch != null &&
          (_downloadedPatch == null || _isAfter(time, _downloadedAt))) {
        _downloadedPatch = patch;
        _downloadedFor = event.appVersion;
        _downloadedAt = time;
      }
    }
  }

  /// Null times are older than any known time.
  static bool _isAfter(DateTime? a, DateTime? b) =>
      a != null && (b == null || a.isAfter(b));

  static bool _sameTime(DateTime? a, DateTime? b) =>
      a == null ? b == null : (b != null && a.isAtSameMomentAs(b));
}

class PhoneVersionsReport {
  const PhoneVersionsReport({
    required this.rows,
    this.latestAppVersion,
    this.latestPatchNumber,
  });

  /// People not on the latest version first, then by name.
  final List<PhoneVersionRow> rows;

  /// Most recent version + patch seen in the period.
  final String? latestAppVersion;
  final int? latestPatchNumber;

  String? get latestLabel =>
      AppVersionInfo.label(latestAppVersion, latestPatchNumber);

  int get upToDateCount => rows.where((r) => r.isLatest).length;

  /// One row per person (role + userId, or code / name when the id is
  /// missing); events without any person are ignored.
  static PhoneVersionsReport fromEvents(Iterable<MobileEvent> events) {
    final persons = <String, PhoneVersionRow>{};
    for (final event in events) {
      final key = event.userId ?? event.userCode ?? event.userName;
      if (key == null) continue;
      final row = persons.putIfAbsent(
        '${event.role ?? ''}:$key',
        () => PhoneVersionRow(
          personKey: key,
          personName: event.userName ?? event.userCode ?? key,
          role: event.role,
        ),
      );
      row._add(event);
    }

    PhoneVersionRow? latest;
    for (final row in persons.values) {
      if (row.appVersion == null) continue;
      if (latest == null ||
          AppVersionInfo.compare(row.appVersion, row.patchNumber,
                  latest.appVersion, latest.patchNumber) >
              0) {
        latest = row;
      }
    }
    for (final row in persons.values) {
      row.isLatest = latest != null &&
          row.appVersion != null &&
          AppVersionInfo.compare(row.appVersion, row.patchNumber,
                  latest.appVersion, latest.patchNumber) ==
              0;
    }

    final rows = persons.values.toList()
      ..sort((a, b) {
        if (a.isLatest != b.isLatest) return a.isLatest ? 1 : -1;
        final byVersion = AppVersionInfo.compare(
            a.appVersion, a.patchNumber, b.appVersion, b.patchNumber);
        if (byVersion != 0) return byVersion;
        final byName =
            a.personName.toLowerCase().compareTo(b.personName.toLowerCase());
        return byName != 0 ? byName : a.roleLabel.compareTo(b.roleLabel);
      });
    return PhoneVersionsReport(
      rows: rows,
      latestAppVersion: latest?.appVersion,
      latestPatchNumber: latest?.patchNumber,
    );
  }
}
