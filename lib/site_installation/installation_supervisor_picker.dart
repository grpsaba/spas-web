import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'installation_order.dart';
import 'installation_ui.dart';

/// Pages the authorised list already loaded with the request. Filtering the
/// whole list first keeps every supervisor reachable from any page.
class InstallationSupervisorDialog extends StatefulWidget {
  const InstallationSupervisorDialog({
    super.key,
    required this.options,
    required this.title,
    this.selected,
    this.assigned,
  });

  final List<InstallationOption> options;
  final String title;
  final String? selected;
  final String? assigned;

  @override
  State<InstallationSupervisorDialog> createState() =>
      _InstallationSupervisorDialogState();
}

class _InstallationSupervisorDialogState
    extends State<InstallationSupervisorDialog> {
  static const _pageSize = 8;
  final _search = TextEditingController();
  late int _page;
  late List<InstallationOption> _matches;
  late final _keys = {
    for (final item in widget.options)
      item.id: installationNormalize('${item.label} ${_details(item)} '
          '${_phone(item).replaceAll(RegExp(r'\D'), '')}'),
  };

  static String _phone(InstallationOption item) =>
      item.data['phone']?.toString().trim() ?? '';

  static String _details(InstallationOption item) => [
        item.data['code']?.toString().trim() ?? '',
        _phone(item),
      ].where((s) => s.isNotEmpty).join(' · ');

  @override
  void initState() {
    super.initState();
    _matches = widget.options;
    final selected = _matches.indexWhere((item) => item.id == widget.selected);
    _page = selected < 0 ? 0 : selected ~/ _pageSize;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _filter(String value) {
    final words = installationNormalize(value).split(RegExp(r'\s+'));
    setState(() {
      _page = 0;
      _matches = widget.options.where((item) {
        final key = _keys[item.id]!;
        return words.every(key.contains);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).width < InstallationStyle.compactWidth;
    final start = _page * _pageSize;
    final end = math.min(start + _pageSize, _matches.length);
    final range = start + 1 == end ? '$end' : '${start + 1}–$end';
    final content = Column(children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
          child: Row(children: [
            Expanded(
                child:
                    Text(widget.title, style: InstallationStyle.sectionTitle)),
            IconButton(
                tooltip: 'Fermer',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close)),
          ])),
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
              controller: _search,
              autofocus: !compact,
              textInputAction: TextInputAction.search,
              onChanged: _filter,
              decoration: InputDecoration(
                  hintText: 'Nom, code ou téléphone',
                  prefixIcon: const Icon(Icons.search, size: 22),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer la recherche',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () {
                            _search.clear();
                            _filter('');
                          })))),
      Expanded(
          child: _matches.isEmpty
              ? Center(
                  child: Text(
                      widget.options.isEmpty
                          ? 'Aucun superviseur disponible'
                          : 'Aucun résultat',
                      style: InstallationStyle.body))
              : ListView.builder(
                  key: ValueKey('$_page-${_search.text}'),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: end - start,
                  itemBuilder: (context, index) =>
                      _row(_matches[start + index]))),
      if (_matches.length > _pageSize) ...[
        const Divider(height: 1),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              const SizedBox(width: 8),
              Expanded(
                  child: Text('$range sur ${_matches.length}',
                      style: InstallationStyle.caption.copyWith(fontSize: 13))),
              IconButton(
                  tooltip: 'Page précédente',
                  onPressed: _page == 0 ? null : () => setState(() => _page--),
                  icon: const Icon(Icons.chevron_left)),
              IconButton(
                  tooltip: 'Page suivante',
                  onPressed: end == _matches.length
                      ? null
                      : () => setState(() => _page++),
                  icon: const Icon(Icons.chevron_right)),
            ])),
      ],
    ]);
    if (compact) {
      return Dialog.fullscreen(
          backgroundColor: Colors.white, child: SafeArea(child: content));
    }
    return Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SizedBox(
            width: 500,
            height: widget.options.length > _pageSize
                ? 650
                : 144 + 56.0 * math.max(2, widget.options.length),
            child: content));
  }

  Widget _row(InstallationOption item) {
    final assigned = item.id == widget.assigned;
    final selected = item.id == widget.selected;
    final details = _details(item);
    return ListTile(
        enabled: !assigned,
        selected: selected,
        selectedTileColor: InstallationStyle.primarySoft,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        dense: true,
        minTileHeight: 56,
        title: Text(item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        subtitle: assigned || details.isNotEmpty
            ? Text(assigned ? 'Déjà sélectionné' : details,
                maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: selected ? const Icon(Icons.check_circle, size: 20) : null,
        onTap: assigned ? null : () => Navigator.pop(context, item));
  }
}
