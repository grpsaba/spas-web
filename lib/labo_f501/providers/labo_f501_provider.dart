import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/labo_records.dart';
import '../models/labo_summary.dart';
import '../services/labo_f501_service.dart';

/// State of one live collection of the lab page.
class LaboSection<T> {
  const LaboSection({
    this.items = const [],
    this.loading = true,
    this.error,
    this.limitReached = false,
  });

  final List<T> items;
  final bool loading;

  /// French message, null when the last read succeeded.
  final String? error;
  final bool limitReached;
}

/// Live, read-only state of the « Labo F501 » page: the chosen Mali day, the
/// terminal filter (client-side) and the four `labo/f501` collections.
class LaboF501Provider extends ChangeNotifier {
  LaboF501Provider({LaboF501Service? service, DateTime Function()? clock})
      : _service = service ?? LaboF501Service(),
        _clock = clock ?? DateTime.now {
    _now = _clock().toUtc();
    _day = LaboDay.today(_now);
  }

  /// How often « silencieux » and « il y a … » are re-evaluated.
  static const Duration tick = Duration(seconds: 30);

  final LaboF501Service _service;
  final DateTime Function() _clock;

  late DateTime _now;
  late DateTime _day;
  String? _terminalId;
  bool _started = false;
  bool _disposed = false;

  LaboSection<LaboPointage> _pointages = const LaboSection();
  LaboSection<LaboEchec> _echecs = const LaboSection();
  LaboSection<LaboFiche> _fiches = const LaboSection();
  LaboSection<LaboTerminal> _terminaux = const LaboSection();

  StreamSubscription<LaboSnapshot<LaboPointage>>? _pointagesSub;
  StreamSubscription<LaboSnapshot<LaboEchec>>? _echecsSub;
  StreamSubscription<LaboSnapshot<LaboFiche>>? _fichesSub;
  StreamSubscription<LaboSnapshot<LaboTerminal>>? _terminauxSub;
  Timer? _ticker;

  /// Current time (UTC), refreshed every [tick].
  DateTime get now => _now;

  /// Chosen day, midnight UTC (Mali time).
  DateTime get day => _day;
  DateTime get today => LaboDay.today(_now);
  bool get isToday => _day == today;
  String? get terminalId => _terminalId;

  LaboSection<LaboPointage> get pointagesSection => _pointages;
  LaboSection<LaboEchec> get echecsSection => _echecs;
  LaboSection<LaboFiche> get fichesSection => _fiches;
  LaboSection<LaboTerminal> get terminauxSection => _terminaux;

  List<LaboPointage> get pointages =>
      filterByTerminal(_pointages.items, _terminalId);
  List<LaboEchec> get echecs => filterByTerminal(_echecs.items, _terminalId);
  List<LaboFiche> get fiches => filterByTerminal(_fiches.items, _terminalId);
  List<LaboTerminal> get terminaux =>
      filterByTerminal(_terminaux.items, _terminalId);

  LaboDayCounters get counters => LaboDayCounters.compute(pointages, echecs);

  List<LaboTerminalOption> get terminalOptions => laboTerminalOptions(
        terminaux: _terminaux.items,
        others: <LaboRecord>[
          ..._pointages.items,
          ..._echecs.items,
          ..._fiches.items,
        ],
        selectedId: _terminalId,
      );

  /// Opens the live listeners; call once.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _listenDay();
    _listenLatest();
    _ticker = Timer.periodic(tick, (_) => _onTick());
  }

  void _onTick() {
    final followedToday = isToday;
    _now = _clock().toUtc();
    // A screen left open on « today » moves on to the new day at midnight.
    if (followedToday && !isToday) {
      setDay(today);
    } else {
      _notify();
    }
  }

  void setDay(DateTime day) {
    final next = LaboDay.of(day);
    if (next == _day) return;
    _day = next;
    if (_started) _listenDay();
    _notify();
  }

  void previousDay() => setDay(_day.subtract(const Duration(days: 1)));

  void nextDay() {
    if (!isToday) setDay(_day.add(const Duration(days: 1)));
  }

  void setTerminal(String? terminalId) {
    if (terminalId == _terminalId) return;
    _terminalId = terminalId;
    _notify();
  }

  /// Re-opens every listener (after an error, a listener stays closed).
  void refresh() {
    if (!_started || _disposed) return;
    _now = _clock().toUtc();
    _listenDay();
    _listenLatest();
    _notify();
  }

  void _listenDay() {
    final day = _day;
    _pointagesSub?.cancel();
    _echecsSub?.cancel();
    _pointages = const LaboSection();
    _echecs = const LaboSection();
    _pointagesSub = _listen<LaboPointage>(
      _service.watchPointages(day),
      'pointages',
      (section) => _pointages = section,
    );
    _echecsSub = _listen<LaboEchec>(
      _service.watchEchecs(day),
      'échecs',
      (section) => _echecs = section,
    );
  }

  void _listenLatest() {
    _fichesSub?.cancel();
    _terminauxSub?.cancel();
    _fiches = const LaboSection();
    _terminaux = const LaboSection();
    _fichesSub = _listen<LaboFiche>(
      _service.watchFiches(),
      'fiches',
      (section) => _fiches = section,
    );
    _terminauxSub = _listen<LaboTerminal>(
      _service.watchTerminaux(),
      'terminaux',
      (section) => _terminaux = section,
    );
  }

  StreamSubscription<LaboSnapshot<T>> _listen<T>(
    Stream<LaboSnapshot<T>> stream,
    String what,
    void Function(LaboSection<T> section) assign,
  ) {
    return stream.listen(
      (snapshot) {
        _now = _clock().toUtc();
        assign(LaboSection<T>(
          items: snapshot.items,
          loading: false,
          limitReached: snapshot.limitReached,
        ));
        _notify();
      },
      onError: (Object error) {
        debugPrint('LaboF501Provider: lecture des $what impossible: $error');
        assign(LaboSection<T>(
          loading: false,
          error: laboErrorMessage(error, what),
        ));
        _notify();
      },
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _pointagesSub?.cancel();
    _echecsSub?.cancel();
    _fichesSub?.cancel();
    _terminauxSub?.cancel();
    super.dispose();
  }
}
