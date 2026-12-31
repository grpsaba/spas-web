import 'package:flutter/material.dart';
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../models/labo_records.dart';
import 'labo_common.dart';

const double _rowMaxHeight = 64;

/// Punches of the day: time, person, type, motive or score, terminal.
class LaboPointagesTable extends StatelessWidget {
  const LaboPointagesTable({super.key, required this.pointages});

  final List<LaboPointage> pointages;

  @override
  Widget build(BuildContext context) {
    return DataTable(
      columnSpacing: 20,
      dataRowMinHeight: 40,
      dataRowMaxHeight: _rowMaxHeight,
      columns: const [
        DataColumn(label: Text('Heure')),
        DataColumn(label: Text('Nom')),
        DataColumn(label: Text('Code')),
        DataColumn(label: Text('Type')),
        DataColumn(label: Text('Motif / score')),
        DataColumn(label: Text('Terminal')),
        DataColumn(label: Text('Superviseur')),
      ],
      rows: [
        for (final p in pointages)
          DataRow(cells: [
            DataCell(LaboTimeCell(meta: p.meta)),
            DataCell(_PersonCell(pointage: p)),
            DataCell(Text(laboOrDash(p.agentCode))),
            DataCell(LaboBadge(
              p.typeLabel,
              p.isEmpreinte
                  ? PointageColors.success
                  : p.isManuel
                      ? PointageColors.warning
                      : PointageColors.textSecondary,
            )),
            DataCell(ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(p.detail, style: PointageTextStyles.caption),
            )),
            DataCell(Text(p.meta.terminalDisplay)),
            DataCell(Text(p.meta.supervisorDisplay)),
          ]),
      ],
    );
  }
}

class _PersonCell extends StatelessWidget {
  const _PersonCell({required this.pointage});

  final LaboPointage pointage;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (pointage.phone != null) 'Téléphone : ${pointage.phone}',
      if (pointage.ficheId != null) 'Fiche : ${pointage.ficheId}',
      if (pointage.meta.appVersion != null)
        'App : ${pointage.meta.appVersion}',
    ];
    final name = Text(laboOrDash(pointage.name));
    if (details.isEmpty) return name;
    return Tooltip(message: details.join('\n'), child: name);
  }
}

/// Readings of the day that ended without a punch (no identity).
class LaboEchecsTable extends StatelessWidget {
  const LaboEchecsTable({super.key, required this.echecs});

  final List<LaboEchec> echecs;

  @override
  Widget build(BuildContext context) {
    return DataTable(
      columnSpacing: 20,
      dataRowMinHeight: 40,
      dataRowMaxHeight: _rowMaxHeight,
      columns: const [
        DataColumn(label: Text('Heure')),
        DataColumn(label: Text('Raison')),
        DataColumn(label: Text('Essais'), numeric: true),
        DataColumn(
          label: Tooltip(
            message: 'Meilleur score obtenu, puis celui du candidat suivant',
            child: Text('Meilleur score'),
          ),
        ),
        DataColumn(label: Text('Terminal')),
        DataColumn(label: Text('Superviseur')),
      ],
      rows: [
        for (final e in echecs)
          DataRow(cells: [
            DataCell(LaboTimeCell(meta: e.meta)),
            DataCell(LaboBadge(e.reasonLabel, PointageColors.error)),
            DataCell(Text(laboOrDash(e.attempts))),
            DataCell(Text(e.scoresLabel)),
            DataCell(Text(e.meta.terminalDisplay)),
            DataCell(Text(e.meta.supervisorDisplay)),
          ]),
      ],
    );
  }
}
