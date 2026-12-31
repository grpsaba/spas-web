import 'package:flutter/material.dart';
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../models/labo_records.dart';
import '../models/labo_summary.dart';
import 'labo_common.dart';

/// People enrolled on the F501s (latest changes first).
class LaboFichesTable extends StatelessWidget {
  const LaboFichesTable({super.key, required this.fiches});

  final List<LaboFiche> fiches;

  Color _statusColor(LaboFiche fiche) {
    if (fiche.isDeleted) return PointageColors.textSecondary;
    if (fiche.validated == true) return PointageColors.success;
    if (fiche.validated == false) return PointageColors.warning;
    return PointageColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return DataTable(
      columnSpacing: 20,
      dataRowMinHeight: 40,
      dataRowMaxHeight: 56,
      columns: const [
        DataColumn(label: Text('Nom')),
        DataColumn(label: Text('Code')),
        DataColumn(label: Text('Téléphone')),
        DataColumn(label: Text('État')),
        DataColumn(label: Text('Poses')),
        DataColumn(label: Text('Terminal')),
        DataColumn(label: Text('Dernier envoi')),
      ],
      rows: [
        for (final f in fiches)
          DataRow(cells: [
            DataCell(Tooltip(
              message: 'Fiche : ${f.ficheId}',
              child: Text(
                laboOrDash(f.name),
                style: f.isDeleted
                    ? const TextStyle(
                        color: PointageColors.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      )
                    : null,
              ),
            )),
            DataCell(Text(laboOrDash(f.agentCode))),
            DataCell(Text(laboOrDash(f.phone))),
            DataCell(LaboBadge(f.statusLabel, _statusColor(f))),
            DataCell(Text(laboOrDash(f.poses))),
            DataCell(Text(f.meta.terminalDisplay)),
            DataCell(Text(formatLaboDateTime(f.meta.time))),
          ]),
      ],
    );
  }
}

/// Heartbeats of the F501s, with « silencieux » after 15 minutes without one.
class LaboTerminauxTable extends StatelessWidget {
  const LaboTerminauxTable({
    super.key,
    required this.terminaux,
    required this.now,
  });

  final List<LaboTerminal> terminaux;
  final DateTime now;

  static String _charging(bool? charging) {
    if (charging == null) return '—';
    return charging ? 'Oui' : 'Non';
  }

  @override
  Widget build(BuildContext context) {
    return DataTable(
      columnSpacing: 20,
      dataRowMinHeight: 40,
      dataRowMaxHeight: 64,
      columns: const [
        DataColumn(label: Text('Terminal')),
        DataColumn(label: Text('Identifiant')),
        DataColumn(label: Text('Dernier signal')),
        DataColumn(label: Text('Batterie'), numeric: true),
        DataColumn(label: Text('En charge')),
        DataColumn(
          label: Tooltip(
            message: 'Enregistrements en attente d\'envoi sur le F501',
            child: Text('En attente'),
          ),
          numeric: true,
        ),
        DataColumn(label: Text('Fiches'), numeric: true),
        DataColumn(label: Text('Version')),
        DataColumn(label: Text('Superviseur')),
      ],
      rows: [
        for (final t in terminaux)
          DataRow(cells: [
            DataCell(Text(t.label,
                style: const TextStyle(fontWeight: FontWeight.w600))),
            DataCell(Text(t.terminalId, style: PointageTextStyles.caption)),
            DataCell(_LastSeenCell(terminal: t, now: now)),
            DataCell(Text(t.battery == null ? '—' : '${t.battery} %')),
            DataCell(Text(_charging(t.charging))),
            DataCell(Text(
              laboOrDash(t.pending),
              style: (t.pending ?? 0) > 0
                  ? const TextStyle(
                      color: PointageColors.warning,
                      fontWeight: FontWeight.w600,
                    )
                  : null,
            )),
            DataCell(Text(laboOrDash(t.fiches))),
            DataCell(Text(laboOrDash(t.meta.appVersion))),
            DataCell(Text(t.meta.supervisorDisplay)),
          ]),
      ],
    );
  }
}

class _LastSeenCell extends StatelessWidget {
  const _LastSeenCell({required this.terminal, required this.now});

  final LaboTerminal terminal;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final seen = terminal.lastSeen;
    final silent = terminal.isSilent(now);
    return Tooltip(
      message: 'Heure du F501 : ${formatLaboDateTime(terminal.meta.time)}\n'
          'Reçu par SPAS : ${formatLaboDateTime(terminal.meta.receivedAt)}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatLaboDateTime(seen)),
              Text(formatLaboAgo(seen, now),
                  style: PointageTextStyles.caption),
            ],
          ),
          const SizedBox(width: PointageSpacing.sm),
          silent
              ? const LaboBadge('silencieux', PointageColors.error)
              : const LaboBadge('actif', PointageColors.success),
        ],
      ),
    );
  }
}
