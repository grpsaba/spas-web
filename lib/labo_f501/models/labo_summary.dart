import 'labo_records.dart';

/// Mali is UTC+0 all year (no daylight saving): a day is a UTC day.
class LaboDay {
  LaboDay._();

  /// Midnight UTC of the Mali day containing [now] (default: current time).
  static DateTime today([DateTime? now]) => of((now ?? DateTime.now()).toUtc());

  /// Midnight UTC of the calendar day of [day] (its year/month/day as given,
  /// so a date picked in the browser keeps the day shown in the picker).
  static DateTime of(DateTime day) => DateTime.utc(day.year, day.month, day.day);

  /// End (exclusive) of the day starting at [start].
  static DateTime endOf(DateTime start) => of(start).add(const Duration(days: 1));
}

String _two(int value) => value.toString().padLeft(2, '0');

const List<String> _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

/// « mercredi 31/12/2026 ».
String formatLaboDay(DateTime day) =>
    '${_weekdays[day.weekday - 1]} ${_two(day.day)}/${_two(day.month)}/${day.year}';

/// « 08:12:03 » (Mali time), « — » when unknown.
String formatLaboTime(DateTime? time) {
  if (time == null) return '—';
  final t = time.toUtc();
  return '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

/// « 31/12/2026 08:12 » (Mali time), « — » when unknown.
String formatLaboDateTime(DateTime? time) {
  if (time == null) return '—';
  final t = time.toUtc();
  return '${_two(t.day)}/${_two(t.month)}/${t.year} ${_two(t.hour)}:${_two(t.minute)}';
}

/// « il y a 3 min », « il y a 2 h », « il y a 4 j ».
String formatLaboAgo(DateTime? time, DateTime now) {
  if (time == null) return 'jamais';
  final elapsed = now.toUtc().difference(time.toUtc());
  if (elapsed.inMinutes < 1) return 'à l\'instant';
  if (elapsed.inHours < 1) return 'il y a ${elapsed.inMinutes} min';
  if (elapsed.inDays < 1) return 'il y a ${elapsed.inHours} h';
  return 'il y a ${elapsed.inDays} j';
}

/// Records of [terminalId] only; every record when [terminalId] is null.
List<T> filterByTerminal<T extends LaboRecord>(
    List<T> records, String? terminalId) {
  if (terminalId == null) return records;
  return records.where((r) => r.terminalId == terminalId).toList();
}

/// Counters of the chosen day (after the terminal filter).
class LaboDayCounters {
  const LaboDayCounters({
    this.empreintes = 0,
    this.manuels = 0,
    this.echecs = 0,
    this.personnes = 0,
  });

  final int empreintes;
  final int manuels;
  final int echecs;

  /// Distinct people who punched (see [LaboPointage.personKey]).
  final int personnes;

  factory LaboDayCounters.compute(
      List<LaboPointage> pointages, List<LaboEchec> echecs) {
    var empreintes = 0;
    var manuels = 0;
    final people = <String>{};
    for (final p in pointages) {
      if (p.isEmpreinte) empreintes++;
      if (p.isManuel) manuels++;
      final key = p.personKey;
      if (key != null) people.add(key);
    }
    return LaboDayCounters(
      empreintes: empreintes,
      manuels: manuels,
      echecs: echecs.length,
      personnes: people.length,
    );
  }
}

class LaboTerminalOption {
  const LaboTerminalOption(this.id, this.label);

  final String id;
  final String label;

  /// « Entrée bureau (F501-1a2b) », or the id alone when no label is known.
  String get display => label == id ? id : '$label ($id)';
}

/// Terminals seen in any loaded record, labelled by their heartbeat when
/// present, else by the most recent record naming them; sorted by label.
/// [selectedId] stays in the list even when nothing loaded mentions it.
List<LaboTerminalOption> laboTerminalOptions({
  List<LaboTerminal> terminaux = const [],
  List<LaboRecord> others = const [],
  String? selectedId,
}) {
  final labels = <String, String>{};
  for (final t in terminaux) {
    labels.putIfAbsent(t.terminalId, () => t.label);
  }
  for (final record in others) {
    final id = record.terminalId;
    if (id == null) continue;
    labels.putIfAbsent(id, () => record.meta.terminalLabel ?? id);
  }
  if (selectedId != null) labels.putIfAbsent(selectedId, () => selectedId);
  final options = [
    for (final entry in labels.entries) LaboTerminalOption(entry.key, entry.value),
  ];
  options.sort((a, b) {
    final byLabel = a.label.toLowerCase().compareTo(b.label.toLowerCase());
    return byLabel != 0 ? byLabel : a.id.compareTo(b.id);
  });
  return options;
}
