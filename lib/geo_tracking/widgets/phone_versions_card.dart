import 'package:flutter/material.dart';
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../models/phone_versions.dart';
import '../services/geo_tracking_service.dart';
import 'geo_common.dart';

/// « Versions des téléphones »: latest app version and patch (« correctif »)
/// of each person over the period, to see who received a patch.
class PhoneVersionsCard extends StatelessWidget {
  const PhoneVersionsCard({
    super.key,
    required this.report,
    this.truncated = false,
  });

  /// Null when `mobile_events` could not be read.
  final PhoneVersionsReport? report;
  final bool truncated;

  static const Color _upToDate = Color(0xFF15803D);
  static const Color _behind = Color(0xFFC2410C);

  static String formatSeen(DateTime? d) {
    if (d == null) return '—';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${formatGeoDay(d)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final report = this.report;
    final rows = report?.rows ?? const <PhoneVersionRow>[];
    final latest = report?.latestLabel;
    return Container(
      key: const ValueKey('phone-versions'),
      decoration: PointageCardDecorations.standard,
      padding: const EdgeInsets.all(PointageSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Versions des téléphones',
              style: PointageTextStyles.headline4),
          const SizedBox(height: PointageSpacing.xs),
          const Text(
            'Dernière version de l\'app et dernier correctif vus dans le '
            'journal des actions mobiles sur la période, par personne. Un '
            'correctif téléchargé ne s\'applique qu\'au redémarrage de l\'app. '
            'Les anciennes versions de l\'app n\'envoient pas le numéro de '
            'correctif.',
            style: PointageTextStyles.caption,
          ),
          if (latest != null) ...[
            const SizedBox(height: PointageSpacing.sm),
            Text(
              'Version la plus récente vue : $latest — '
              '${report!.upToDateCount} personne'
              '${report.upToDateCount > 1 ? 's' : ''} sur ${rows.length}',
              style: PointageTextStyles.body2
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (truncated)
            const Padding(
              padding: EdgeInsets.only(top: PointageSpacing.xs),
              child: GeoNotice(
                'Seules les ${GeoTrackingService.maxDocsPerCollection} '
                'actions les plus récentes sont lues : réduisez la période '
                'pour voir les personnes qui n\'ont pas utilisé l\'app '
                'depuis.',
              ),
            ),
          const SizedBox(height: PointageSpacing.sm),
          if (rows.isEmpty)
            Text(
                report == null
                    ? 'Journal des actions mobiles non chargé.'
                    : 'Aucune action mobile sur la période.',
                style: PointageTextStyles.caption)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 40,
                dataRowMinHeight: 36,
                dataRowMaxHeight: 56,
                columnSpacing: 22,
                columns: const [
                  DataColumn(label: Text('Personne')),
                  DataColumn(label: Text('Rôle')),
                  DataColumn(label: Text('Version de l\'app')),
                  DataColumn(label: Text('Correctif')),
                  DataColumn(label: Text('Téléphone')),
                  DataColumn(label: Text('Vu pour la dernière fois')),
                  DataColumn(label: Text('Mises à jour')),
                ],
                rows: [
                  for (final row in rows)
                    DataRow(cells: [
                      DataCell(Text(row.personName)),
                      DataCell(Text(row.roleLabel)),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            row.isLatest
                                ? Icons.check_circle
                                : Icons.error_outline,
                            size: 16,
                            color: row.isLatest ? _upToDate : _behind,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            row.versionLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: row.isLatest ? _upToDate : _behind,
                            ),
                          ),
                        ],
                      )),
                      DataCell(Text(row.patchLabel)),
                      DataCell(Text(row.deviceModel ?? '—',
                          style: PointageTextStyles.caption)),
                      DataCell(Text(formatSeen(row.lastSeen))),
                      DataCell(ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          _capitalize(row.updateStatusLabel) ?? '—',
                          style: PointageTextStyles.caption,
                        ),
                      )),
                    ]),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String? _capitalize(String? text) => text == null || text.isEmpty
      ? text
      : '${text[0].toUpperCase()}${text.substring(1)}';
}
