import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../administration/home.dart';
import '../model.dart';
import '../services/access_control.dart';
import '../services/Categorietool.dart';
import '../site_installation/installation_errors.dart';
import '../site_installation/installation_ui.dart';
import 'equipment_catalog_view.dart';

class CatToolList extends StatefulWidget {
  const CatToolList({super.key});

  @override
  State<CatToolList> createState() => _CatToolListState();
}

class _CatToolListState extends State<CatToolList> {
  final _service = CategorieToolService();
  late Stream<List<EquipmentCatalogEntry>> _catalog = _watchCatalog();

  Stream<List<EquipmentCatalogEntry>> _watchCatalog() =>
      _service.all().map((snapshot) => [
            for (final doc in snapshot.docs)
              EquipmentCatalogEntry.fromDocument(doc.id, doc.data()),
          ]..sort((a, b) => a.searchLabel.compareTo(b.searchLabel)));

  @override
  Widget build(BuildContext context) => PageModel(
        pageIndex: 11,
        title: 'Équipements',
        child: Theme(
          data: InstallationStyle.theme(context),
          child: ColoredBox(
            color: InstallationStyle.background,
            child: StreamBuilder<List<EquipmentCatalogEntry>>(
              stream: _catalog,
              builder: (context, snapshot) => EquipmentCatalogView(
                entries: snapshot.data ?? const [],
                loading: !snapshot.hasData && !snapshot.hasError,
                error: snapshot.hasError
                    ? installationErrorMessage(snapshot.error!)
                    : null,
                onRetry: () => setState(() => _catalog = _watchCatalog()),
                onAdd: AccessControl.canAdd(ModuleName.CATEGORIE_TOOL)
                    ? () => context.goNamed('Ajoute un equipement')
                    : null,
                onEdit: (id) => context.goNamed(
                  'modifier equipement',
                  pathParameters: {'id': id},
                ),
              ),
            ),
          ),
        ),
      );
}
