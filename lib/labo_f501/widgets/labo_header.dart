import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spas_web/geo_tracking/widgets/geo_common.dart' show GeoKpi;
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../models/labo_summary.dart';
import '../providers/labo_f501_provider.dart';

/// Day picker, terminal filter and counters of the chosen day.
class LaboF501Header extends StatelessWidget {
  const LaboF501Header({super.key});

  static final DateTime _firstDay = DateTime(2026);

  Future<void> _pickDay(BuildContext context, LaboF501Provider provider) async {
    final today = provider.today;
    final day = provider.day;
    final picked = await showDatePicker(
      context: context,
      // The picker works on local dates: same year/month/day as the Mali day.
      initialDate: DateTime(day.year, day.month, day.day),
      firstDate: _firstDay,
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: 'Jour à afficher',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (picked != null) provider.setDay(picked);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    final counters = provider.counters;
    final pointagesKnown = provider.pointagesSection.error == null &&
        !provider.pointagesSection.loading;
    final echecsKnown =
        provider.echecsSection.error == null && !provider.echecsSection.loading;
    String count(bool known, int value) => known ? '$value' : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PointageSpacing.md),
      decoration: const BoxDecoration(
        color: PointageColors.surface,
        boxShadow: PointageShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: PointageSpacing.sm,
            runSpacing: PointageSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Jour précédent',
                onPressed: provider.previousDay,
                icon: const Icon(Icons.chevron_left),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickDay(context, provider),
                icon: const Icon(Icons.event, size: 18),
                label: Text(formatLaboDay(provider.day)),
              ),
              IconButton(
                tooltip: 'Jour suivant',
                onPressed: provider.isToday ? null : provider.nextDay,
                icon: const Icon(Icons.chevron_right),
              ),
              if (!provider.isToday)
                TextButton(
                  onPressed: () => provider.setDay(provider.today),
                  child: const Text('Aujourd\'hui'),
                ),
              _TerminalFilter(provider: provider),
              IconButton(
                tooltip: 'Actualiser',
                onPressed: provider.refresh,
                icon: const Icon(Icons.refresh),
              ),
              if (provider.isToday) const _LiveChip(),
            ],
          ),
          const SizedBox(height: PointageSpacing.md),
          Wrap(
            spacing: PointageSpacing.sm,
            runSpacing: PointageSpacing.sm,
            children: [
              GeoKpi('Pointages empreinte',
                  count(pointagesKnown, counters.empreintes),
                  PointageColors.success),
              GeoKpi('Pointages manuels', count(pointagesKnown, counters.manuels),
                  PointageColors.warning),
              GeoKpi('Échecs de lecture', count(echecsKnown, counters.echecs),
                  PointageColors.error),
              GeoKpi(
                'Personnes distinctes',
                count(pointagesKnown, counters.personnes),
                PointageColors.primary,
                tooltip: 'Comptées par code agent, sinon par fiche F501, '
                    'sinon par nom',
              ),
            ],
          ),
          const SizedBox(height: PointageSpacing.sm),
          const Text(
            'Données du labo F501 (terminaux d\'empreintes), séparées des '
            'pointages des agents. Lecture seule, mise à jour en direct. '
            'Heures du Mali (UTC).',
            style: PointageTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _TerminalFilter extends StatelessWidget {
  const _TerminalFilter({required this.provider});

  final LaboF501Provider provider;

  @override
  Widget build(BuildContext context) {
    final options = provider.terminalOptions;
    return SizedBox(
      width: 300,
      child: DropdownButtonFormField<String?>(
        // The key resets the field when the selection changes elsewhere.
        key: ValueKey(provider.terminalId),
        initialValue: provider.terminalId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Terminal',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('Tous')),
          for (final option in options)
            DropdownMenuItem<String?>(
              value: option.id,
              child: Text(option.display, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: provider.setTerminal,
      ),
    );
  }
}

class _LiveChip extends StatelessWidget {
  const _LiveChip();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Les nouveaux enregistrements apparaissent sans recharger',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: PointageColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: PointageSpacing.xs),
          Text('En direct',
              style: PointageTextStyles.caption
                  .copyWith(color: PointageColors.success)),
        ],
      ),
    );
  }
}
