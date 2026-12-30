import 'package:flutter/material.dart';

import '../model.dart';
import '../site_installation/installation_ui.dart';

class EquipmentCatalogEntry {
  EquipmentCatalogEntry.fromDocument(this.id, Map<String, dynamic> data)
      : label = (data['label'] as String?)?.trim() ?? id,
        departmentId = departmentIdFromJson(data) ?? '',
        department = data['department'] is Map
            ? Department.fromJson(Map<String, dynamic>.from(data['department']))
            : null,
        active = data['active'] != false;

  final String id;
  final String label;
  final String departmentId;
  final Department? department;
  final bool active;

  late final String searchLabel = installationNormalize(label);
  bool get isActive => active && department?.active != false;
  bool get departmentMismatch =>
      departmentId.isNotEmpty &&
      department != null &&
      department!.id.isNotEmpty &&
      department!.id != departmentId;

  String get departmentLabel {
    switch (departmentId) {
      case '':
        return 'Non renseigné';
      case 'security':
        return 'Sécurité';
      case 'cleaning':
        return 'Nettoyage';
      case 'direction':
        return 'Direction';
      default:
        return department?.id == departmentId && department!.label.isNotEmpty
            ? department!.label
            : departmentId;
    }
  }
}

class EquipmentCatalogView extends StatefulWidget {
  const EquipmentCatalogView({
    super.key,
    required this.entries,
    required this.onEdit,
    this.onAdd,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  final List<EquipmentCatalogEntry> entries;
  final ValueChanged<String> onEdit;
  final VoidCallback? onAdd;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  @override
  State<EquipmentCatalogView> createState() => _EquipmentCatalogViewState();
}

class _EquipmentCatalogViewState extends State<EquipmentCatalogView> {
  static const _pageSize = 20;
  final _search = TextEditingController();
  String _query = '';
  String? _department;
  int _page = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final departments = {
      for (final entry in widget.entries)
        entry.departmentId: entry.departmentLabel,
    };
    final department =
        departments.containsKey(_department) ? _department : null;
    final matches = widget.entries.where((entry) {
      return (department == null || entry.departmentId == department) &&
          entry.searchLabel.contains(_query);
    }).toList();
    final lastPage = matches.isEmpty ? 0 : (matches.length - 1) ~/ _pageSize;
    final page = _page.clamp(0, lastPage);
    final start = page * _pageSize;
    final rows = matches.skip(start).take(_pageSize).toList();

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 600;
      return SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 12 : 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 14,
                  spacing: 18,
                  children: [
                    const Text('Catalogue des équipements',
                        style: InstallationStyle.pageTitle),
                    if (widget.onAdd != null)
                      FilledButton.icon(
                        onPressed: widget.onAdd,
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter un équipement'),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                if (widget.loading || widget.error != null)
                  InstallationPanel(
                    child: widget.loading
                        ? const InstallationStateMessage(
                            loading: true, title: 'Chargement du catalogue…')
                        : InstallationStateMessage(
                            title: 'Catalogue indisponible',
                            message: widget.error,
                            icon: Icons.error_outline,
                            tone: InstallationTone.error,
                            action: OutlinedButton.icon(
                              onPressed: widget.onRetry,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Réessayer'),
                            ),
                          ),
                  )
                else
                  InstallationPanel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.all(compact ? 12 : 18),
                          child: _filters(
                              context, departments, department, compact),
                        ),
                        if (rows.isEmpty)
                          InstallationStateMessage(
                            icon: Icons.inventory_2_outlined,
                            title: widget.entries.isEmpty
                                ? 'Catalogue vide'
                                : 'Aucun équipement trouvé',
                          )
                        else ...[
                          if (!compact)
                            const ColoredBox(
                              color: InstallationStyle.background,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                child: Row(children: [
                                  SizedBox(width: 46),
                                  Expanded(flex: 3, child: Text('Équipement')),
                                  SizedBox(width: 12),
                                  Expanded(flex: 2, child: Text('Département')),
                                  SizedBox(width: 100),
                                ]),
                              ),
                            ),
                          for (final row in rows) _equipmentRow(row, compact),
                        ],
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  matches.length == 1
                                      ? '1 équipement'
                                      : '${matches.length} équipements',
                                  style: InstallationStyle.caption,
                                ),
                              ),
                              if (lastPage > 0) ...[
                                IconButton(
                                  onPressed: page == 0
                                      ? null
                                      : () => setState(() => _page = page - 1),
                                  tooltip: 'Page précédente',
                                  icon: const Icon(Icons.chevron_left),
                                ),
                                Text('${start + 1}–${start + rows.length}',
                                    style: InstallationStyle.caption),
                                IconButton(
                                  onPressed: page == lastPage
                                      ? null
                                      : () => setState(() => _page = page + 1),
                                  tooltip: 'Page suivante',
                                  icon: const Icon(Icons.chevron_right),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _filters(BuildContext context, Map<String, String> departments,
      String? department, bool compact) {
    final search = TextField(
      controller: _search,
      onChanged: _searchFor,
      decoration: InputDecoration(
        hintText: 'Rechercher un équipement',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _search.clear();
                  _searchFor('');
                },
              ),
      ),
    );
    final ids = departments.keys.toList()
      ..sort((a, b) => departments[a]!.compareTo(departments[b]!));
    final select = InputDecorator(
      decoration: const InputDecoration(labelText: 'Département'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: department,
          isExpanded: true,
          isDense: true,
          items: [
            const DropdownMenuItem(value: null, child: Text('Tous')),
            for (final id in ids)
              DropdownMenuItem(value: id, child: Text(departments[id]!)),
          ],
          onChanged: (value) => setState(() {
            _department = value;
            _page = 0;
          }),
        ),
      ),
    );
    return compact
        ? Column(children: [search, const SizedBox(height: 12), select])
        : Row(children: [
            Expanded(child: search),
            const SizedBox(width: 14),
            SizedBox(width: 230, child: select),
          ]);
  }

  void _searchFor(String input) {
    setState(() {
      _query = installationNormalize(input);
      _page = 0;
    });
  }

  Widget _equipmentRow(EquipmentCatalogEntry entry, bool compact) {
    final department = Text(entry.departmentLabel,
        style: InstallationStyle.body.copyWith(color: InstallationStyle.muted));
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(entry.label,
            style:
                InstallationStyle.body.copyWith(fontWeight: FontWeight.w600)),
        if (compact) department,
        if (entry.departmentMismatch)
          const Text('Département incohérent',
              style: TextStyle(fontSize: 12, color: InstallationStyle.warning)),
        if (!entry.isActive)
          const Text('Inactif', style: InstallationStyle.caption),
      ],
    );
    return Column(
      children: [
        const Divider(height: 1),
        Padding(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 20, vertical: compact ? 5 : 6),
          child: Row(
            children: [
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: InstallationStyle.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.inventory_2_outlined,
                        color: InstallationStyle.primary, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: label),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(flex: 2, child: department),
              ],
              const SizedBox(width: 4),
              if (compact)
                IconButton(
                  tooltip: 'Modifier ${entry.label}',
                  onPressed: () => widget.onEdit(entry.id),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                )
              else
                SizedBox(
                  width: 96,
                  child: TextButton(
                    onPressed: () => widget.onEdit(entry.id),
                    child: const Text('Modifier'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
