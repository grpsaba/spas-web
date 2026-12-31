import 'package:spas_web/model.dart' show dateTimeFromJsonValue;

/// Defensive readers for the flat documents written by the « SPAS Labo AFIS »
/// app: a missing field, a null or a value of the wrong type gives null, never
/// an exception.
class LaboFields {
  const LaboFields(this._json);

  final Map<String, dynamic> _json;

  /// Trimmed text; numbers and booleans are accepted as text, empty gives null.
  String? text(String key) {
    final value = _json[key];
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is num || value is bool) return value.toString();
    return null;
  }

  int? integer(String key) {
    final value = _json[key];
    if (value is int) return value;
    if (value is num) return value.isFinite ? value.round() : null;
    if (value is String) {
      final trimmed = value.trim();
      final parsed = int.tryParse(trimmed) ?? double.tryParse(trimmed);
      if (parsed == null || !parsed.isFinite) return null;
      return parsed.round();
    }
    return null;
  }

  bool? flag(String key) {
    final value = _json[key];
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }

  /// Timestamp, DateTime or ISO string, always returned in UTC (Mali time).
  DateTime? dateTime(String key) {
    try {
      return dateTimeFromJsonValue(_json[key])?.toUtc();
    } catch (_) {
      return null;
    }
  }
}

/// Fields carried by every document under `labo/f501`.
class LaboMeta {
  const LaboMeta({
    this.time,
    this.receivedAt,
    this.tenantId,
    this.departmentId,
    this.terminalId,
    this.terminalLabel,
    this.supervisorId,
    this.supervisorName,
    this.appVersion,
  });

  /// F501 clock time of the record (`time`, else the ISO `date`), in UTC.
  final DateTime? time;

  /// Firestore server time when SPAS received the record (optional).
  final DateTime? receivedAt;
  final String? tenantId;
  final String? departmentId;
  final String? terminalId;
  final String? terminalLabel;
  final String? supervisorId;
  final String? supervisorName;
  final String? appVersion;

  factory LaboMeta.fromMap(Map<String, dynamic> json) {
    final fields = LaboFields(json);
    return LaboMeta(
      time: fields.dateTime('time') ?? fields.dateTime('date'),
      receivedAt: fields.dateTime('receivedAt'),
      tenantId: fields.text('tenantId'),
      departmentId: fields.text('departmentId'),
      terminalId: fields.text('terminalId'),
      terminalLabel: fields.text('terminalLabel'),
      supervisorId: fields.text('supervisorId'),
      supervisorName: fields.text('supervisorName'),
      appVersion: fields.text('appVersion'),
    );
  }

  String get terminalDisplay => terminalLabel ?? terminalId ?? '—';

  String get supervisorDisplay => supervisorName ?? supervisorId ?? '—';

  LaboTimingHint? get timingHint => LaboTimingHint.of(time, receivedAt);
}

enum LaboTimingKind { delayed, clockSuspect }

/// Gap between the F501 clock (`time`) and the server reception
/// (`receivedAt`): a record sent late, or an F501 clock to check.
class LaboTimingHint {
  const LaboTimingHint._(this.kind, this.gap);

  /// Below this gap the record is considered sent on time.
  static const Duration tolerance = Duration(minutes: 2);

  /// Beyond this gap (either way) the F501 clock is suspect.
  static const Duration maxPlausibleDelay = Duration(days: 1);

  final LaboTimingKind kind;

  /// receivedAt - time (negative when the F501 clock is ahead).
  final Duration gap;

  static LaboTimingHint? of(DateTime? time, DateTime? receivedAt) {
    if (time == null || receivedAt == null) return null;
    final gap = receivedAt.difference(time);
    if (gap < -tolerance || gap.abs() > maxPlausibleDelay) {
      return LaboTimingHint._(LaboTimingKind.clockSuspect, gap);
    }
    if (gap > tolerance) return LaboTimingHint._(LaboTimingKind.delayed, gap);
    return null;
  }

  String get label {
    if (kind == LaboTimingKind.clockSuspect) {
      return 'horloge du F501 à vérifier';
    }
    return 'envoyé en différé (+${formatLaboDelay(gap)})';
  }
}

/// « 7 min », « 1 h 05 ».
String formatLaboDelay(Duration gap) {
  final minutes = gap.inMinutes.abs();
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
}
