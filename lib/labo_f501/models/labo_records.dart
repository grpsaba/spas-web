import 'labo_fields.dart';

/// A document of one of the `labo/f501/*` sub-collections.
abstract class LaboRecord {
  const LaboRecord();

  String get id;
  LaboMeta get meta;

  /// F501 the record comes from (used by the client-side terminal filter).
  String? get terminalId => meta.terminalId;
}

/// `labo/f501/pointages/{uuid}`: a punch, by fingerprint or manual.
class LaboPointage extends LaboRecord {
  const LaboPointage({
    required this.id,
    required this.meta,
    this.ficheId,
    this.name,
    this.agentCode,
    this.phone,
    this.type,
    this.score,
    this.quality,
    this.engine,
    this.threshold,
    this.attempts,
    this.delayMs,
    this.motive,
  });

  static const String typeEmpreinte = 'empreinte';
  static const String typeManuel = 'manuel';

  @override
  final String id;
  @override
  final LaboMeta meta;
  final String? ficheId;
  final String? name;
  final String? agentCode;
  final String? phone;

  /// Lower-cased `type` ("empreinte" or "manuel"), null when missing.
  final String? type;
  final int? score;
  final int? quality;
  final String? engine;
  final int? threshold;
  final int? attempts;
  final int? delayMs;
  final String? motive;

  factory LaboPointage.fromMap(String id, Map<String, dynamic> json) {
    final fields = LaboFields(json);
    return LaboPointage(
      id: id,
      meta: LaboMeta.fromMap(json),
      ficheId: fields.text('ficheId'),
      name: fields.text('name'),
      agentCode: fields.text('agentCode'),
      phone: fields.text('phone'),
      type: fields.text('type')?.toLowerCase(),
      score: fields.integer('score'),
      quality: fields.integer('quality'),
      engine: fields.text('engine'),
      threshold: fields.integer('threshold'),
      attempts: fields.integer('attempts'),
      delayMs: fields.integer('delayMs'),
      motive: fields.text('motive'),
    );
  }

  bool get isEmpreinte => type == typeEmpreinte;
  bool get isManuel => type == typeManuel;

  String get typeLabel {
    if (isEmpreinte) return 'Empreinte';
    if (isManuel) return 'Manuel';
    return type ?? 'Inconnu';
  }

  /// Same person across punches: agent code, else F501 fiche, else name.
  String? get personKey {
    if (agentCode != null) return 'code:${agentCode!.toLowerCase()}';
    if (ficheId != null) return 'fiche:$ficheId';
    if (name != null) return 'nom:${name!.toLowerCase()}';
    return null;
  }

  /// Motive of a manual punch, or score / attempts of a fingerprint punch.
  String get detail {
    if (isManuel) return motive ?? 'Motif non précisé';
    final parts = <String>[
      if (score != null)
        threshold != null ? 'Score $score (seuil $threshold)' : 'Score $score',
      if (attempts != null) attempts == 1 ? '1 essai' : '$attempts essais',
      if (quality != null) 'qualité $quality',
      if (delayMs != null) '$delayMs ms',
      if (engine != null) engine!,
    ];
    if (parts.isEmpty) return motive ?? '—';
    return parts.join(' · ');
  }
}

/// `labo/f501/echecs/{uuid}`: a reading that ended without a punch.
class LaboEchec extends LaboRecord {
  const LaboEchec({
    required this.id,
    required this.meta,
    this.reason,
    this.attempts,
    this.bestScore,
    this.otherBest,
  });

  @override
  final String id;
  @override
  final LaboMeta meta;
  final String? reason;
  final int? attempts;

  /// Best candidate score, null when none (-1 in the document).
  final int? bestScore;

  /// Best score of the other candidates, null when none (-1).
  final int? otherBest;

  factory LaboEchec.fromMap(String id, Map<String, dynamic> json) {
    final fields = LaboFields(json);
    int? score(String key) {
      final value = fields.integer(key);
      return value == null || value < 0 ? null : value;
    }

    return LaboEchec(
      id: id,
      meta: LaboMeta.fromMap(json),
      reason: fields.text('reason')?.toLowerCase(),
      attempts: fields.integer('attempts'),
      bestScore: score('bestScore'),
      otherBest: score('otherBest'),
    );
  }

  String get reasonLabel {
    switch (reason) {
      case 'non reconnu':
        return 'Non reconnu';
      case 'illisible':
        return 'Illisible';
      case 'ambigu':
        return 'Ambigu';
      case null:
        return '—';
      default:
        return reason!;
    }
  }

  String get scoresLabel {
    if (bestScore == null && otherBest == null) return '—';
    final best = bestScore?.toString() ?? '—';
    return otherBest == null ? best : '$best (suivant : $otherBest)';
  }
}

/// `labo/f501/fiches/{ficheId}`: a person as enrolled on one F501.
class LaboFiche extends LaboRecord {
  const LaboFiche({
    required this.id,
    required this.meta,
    required this.ficheId,
    this.name,
    this.agentCode,
    this.phone,
    this.validated,
    this.deleted,
    this.poses,
  });

  @override
  final String id;
  @override
  final LaboMeta meta;
  final String ficheId;
  final String? name;
  final String? agentCode;
  final String? phone;
  final bool? validated;
  final bool? deleted;

  /// Enrolled poses, like "3+3".
  final String? poses;

  factory LaboFiche.fromMap(String id, Map<String, dynamic> json) {
    final fields = LaboFields(json);
    return LaboFiche(
      id: id,
      meta: LaboMeta.fromMap(json),
      ficheId: fields.text('ficheId') ?? id,
      name: fields.text('name'),
      agentCode: fields.text('agentCode'),
      phone: fields.text('phone'),
      validated: fields.flag('validated'),
      deleted: fields.flag('deleted'),
      poses: fields.text('poses'),
    );
  }

  bool get isDeleted => deleted == true;

  String get statusLabel {
    if (isDeleted) return 'Supprimée';
    if (validated == true) return 'Validée';
    if (validated == false) return 'Non validée';
    return '—';
  }
}

/// `labo/f501/terminaux/{terminalId}`: heartbeat of an F501 (every 5 min
/// while a supervisor is signed in).
class LaboTerminal extends LaboRecord {
  const LaboTerminal({
    required this.id,
    required this.meta,
    this.fiches,
    this.pending,
    this.battery,
    this.charging,
  });

  /// No heartbeat for longer than this: the F501 is « silencieux ».
  static const Duration silentAfter = Duration(minutes: 15);

  @override
  final String id;
  @override
  final LaboMeta meta;
  final int? fiches;

  /// Records waiting on the F501 to be sent.
  final int? pending;
  final int? battery;
  final bool? charging;

  factory LaboTerminal.fromMap(String id, Map<String, dynamic> json) {
    final fields = LaboFields(json);
    return LaboTerminal(
      id: id,
      meta: LaboMeta.fromMap(json),
      fiches: fields.integer('fiches'),
      pending: fields.integer('pending'),
      battery: fields.integer('battery'),
      charging: fields.flag('charging'),
    );
  }

  @override
  String get terminalId => meta.terminalId ?? id;

  String get label => meta.terminalLabel ?? terminalId;

  /// Last heartbeat: server reception when known (reliable), else F501 time.
  DateTime? get lastSeen => meta.receivedAt ?? meta.time;

  bool isSilent(DateTime now) {
    final seen = lastSeen;
    return seen == null || now.toUtc().difference(seen) > silentAfter;
  }
}
