import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/labo_records.dart';
import '../models/labo_summary.dart';

/// One live result of a `labo/f501/*` query.
class LaboSnapshot<T> {
  const LaboSnapshot(this.items, {this.limitReached = false});

  final List<T> items;

  /// The query returned [LaboF501Service] limit documents: older ones exist.
  final bool limitReached;
}

/// Read-only access to the lab area `labo/f501` written by the
/// « SPAS Labo AFIS » app. Separate from the agents / pointings collections.
///
/// Every query uses a single range on `time` (or none) plus `orderBy('time')`
/// so it runs on Firestore's automatic single-field index: no composite index.
/// The terminal filter is applied client-side.
class LaboF501Service {
  LaboF501Service({FirebaseFirestore? firestore}) : _firestore = firestore;

  static const String rootCollection = 'labo';
  static const String rootDocument = 'f501';
  static const String pointages = 'pointages';
  static const String echecs = 'echecs';
  static const String fiches = 'fiches';
  static const String terminaux = 'terminaux';

  static const int dayLimit = 500;
  static const int fichesLimit = 500;
  static const int terminauxLimit = 100;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String name) =>
      _db.collection(rootCollection).doc(rootDocument).collection(name);

  /// Documents of the Mali day [day] (UTC), most recent first.
  Query<Map<String, dynamic>> _dayQuery(String name, DateTime day) {
    final start = LaboDay.of(day);
    return _collection(name)
        .where(
          'time',
          isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          isLessThan: Timestamp.fromDate(LaboDay.endOf(start)),
        )
        .orderBy('time', descending: true)
        .limit(dayLimit);
  }

  Query<Map<String, dynamic>> _latestQuery(String name, int limit) =>
      _collection(name).orderBy('time', descending: true).limit(limit);

  Stream<LaboSnapshot<T>> _watch<T>(
    Query<Map<String, dynamic>> query,
    int limit,
    T Function(String id, Map<String, dynamic> data) parse,
  ) {
    return query.snapshots().map((snapshot) => LaboSnapshot<T>(
          [for (final doc in snapshot.docs) parse(doc.id, doc.data())],
          limitReached: snapshot.docs.length >= limit,
        ));
  }

  Stream<LaboSnapshot<LaboPointage>> watchPointages(DateTime day) =>
      _watch(_dayQuery(pointages, day), dayLimit, LaboPointage.fromMap);

  Stream<LaboSnapshot<LaboEchec>> watchEchecs(DateTime day) =>
      _watch(_dayQuery(echecs, day), dayLimit, LaboEchec.fromMap);

  Stream<LaboSnapshot<LaboFiche>> watchFiches() =>
      _watch(_latestQuery(fiches, fichesLimit), fichesLimit, LaboFiche.fromMap);

  Stream<LaboSnapshot<LaboTerminal>> watchTerminaux() => _watch(
      _latestQuery(terminaux, terminauxLimit),
      terminauxLimit,
      LaboTerminal.fromMap);
}

/// French message for a failed `labo/f501` read (never the raw error).
String laboErrorMessage(Object error, String what) {
  final code = error is FirebaseException ? error.code : null;
  switch (code) {
    case 'permission-denied':
      return 'Accès refusé : les règles Firestore n\'autorisent pas encore la '
          'lecture des $what du labo F501 pour ce compte.';
    case 'unauthenticated':
      return 'Session expirée : reconnectez-vous pour voir les $what.';
    case 'unavailable':
    case 'deadline-exceeded':
      return 'Firestore est injoignable : impossible de charger les $what. '
          'Vérifiez la connexion puis actualisez.';
    case 'failed-precondition':
      return 'Firestore a refusé la requête des $what (index manquant).';
    default:
      return 'Impossible de charger les $what. Actualisez la page.';
  }
}
