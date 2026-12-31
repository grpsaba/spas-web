import 'package:flutter/material.dart';
import 'package:spas_web/geo_tracking/widgets/geo_common.dart' show GeoNotice;
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../models/labo_fields.dart';
import '../models/labo_summary.dart';
import '../providers/labo_f501_provider.dart';

/// Loading / error / empty states around the table of one collection.
class LaboSectionView<T> extends StatelessWidget {
  const LaboSectionView({
    super.key,
    required this.section,
    required this.items,
    required this.emptyText,
    required this.limitText,
    required this.onRetry,
    required this.tableBuilder,
    this.header,
  });

  final LaboSection<T> section;

  /// [section] items after the terminal filter.
  final List<T> items;
  final String emptyText;
  final String limitText;
  final VoidCallback onRetry;
  final Widget Function(List<T> items) tableBuilder;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(PointageSpacing.lg),
      children: [
        if (header != null) ...[
          header!,
          const SizedBox(height: PointageSpacing.sm),
        ],
        if (section.error != null)
          LaboErrorBox(message: section.error!, onRetry: onRetry)
        else if (section.loading)
          const Padding(
            padding: EdgeInsets.all(PointageSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (items.isEmpty)
          Container(
            decoration: PointageCardDecorations.standard,
            padding: const EdgeInsets.all(PointageSpacing.lg),
            child: Text(emptyText, style: PointageTextStyles.body2),
          )
        else ...[
          if (section.limitReached) GeoNotice(limitText),
          Container(
            decoration: PointageCardDecorations.standard,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: tableBuilder(items),
            ),
          ),
        ],
      ],
    );
  }
}

class LaboErrorBox extends StatelessWidget {
  const LaboErrorBox({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PointageSpacing.md),
      decoration: BoxDecoration(
        color: PointageColors.error.withValues(alpha: 0.06),
        borderRadius: PointageBorderRadius.medium,
        border: Border.all(color: PointageColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: PointageColors.error),
          const SizedBox(width: PointageSpacing.sm),
          Expanded(
            child: Text(message,
                style: PointageTextStyles.body2
                    .copyWith(color: PointageColors.textPrimary)),
          ),
          const SizedBox(width: PointageSpacing.sm),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

/// Small coloured label (type of punch, state of a fiche, « silencieux »).
class LaboBadge extends StatelessWidget {
  const LaboBadge(this.text, this.color, {super.key, this.tooltip});

  final String text;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: PointageBorderRadius.small,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: PointageTextStyles.caption
            .copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
    return tooltip == null ? badge : Tooltip(message: tooltip!, child: badge);
  }
}

/// Time of a punch / failure, with the « envoyé en différé » or « horloge du
/// F501 à vérifier » hint when `receivedAt` is far from `time`.
class LaboTimeCell extends StatelessWidget {
  const LaboTimeCell({super.key, required this.meta});

  final LaboMeta meta;

  @override
  Widget build(BuildContext context) {
    final hint = meta.timingHint;
    final time = Text(formatLaboTime(meta.time),
        style: const TextStyle(fontWeight: FontWeight.w600));
    if (hint == null) return time;
    final color = hint.kind == LaboTimingKind.clockSuspect
        ? PointageColors.error
        : PointageColors.textSecondary;
    return Tooltip(
      message: 'Heure du F501 : ${formatLaboDateTime(meta.time)}\n'
          'Reçu par SPAS : ${formatLaboDateTime(meta.receivedAt)}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          time,
          Text(
            hint.label,
            style: PointageTextStyles.caption.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// « — » for missing values in table cells.
String laboOrDash(Object? value) {
  if (value == null) return '—';
  final text = value.toString();
  return text.isEmpty ? '—' : text;
}
