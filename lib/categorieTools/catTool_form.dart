import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../administration/home.dart';
import '../model.dart';
import '../services/access_control.dart';
import '../services/Categorietool.dart';
import '../services/department.dart';
import '../site_installation/installation_errors.dart';
import '../site_installation/installation_ui.dart';

class AddCatTool extends StatefulWidget {
  const AddCatTool({super.key, this.documentId});

  final String? documentId;

  @override
  State<AddCatTool> createState() => _AddCatToolState();
}

class _AddCatToolState extends State<AddCatTool> {
  final _service = CategorieToolService();
  final _label = TextEditingController();
  final _form = GlobalKey<FormState>();
  late Future<List<Department>> _departments = _load();
  String? _departmentId;
  bool _busy = false;

  bool get _editing => widget.documentId != null;

  Future<List<Department>> _load() async {
    final departments = await DepartmentService().allFuture();
    if (_editing) {
      final tool = await _service.one(widget.documentId!);
      if (mounted) {
        _label.text = tool.label;
        _departmentId =
            departments.any((department) => department.id == tool.departmentId)
                ? tool.departmentId
                : null;
      }
    }
    return departments;
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _returnToCatalog() => context.goNamed('liste des equipements');

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
      _returnToCatalog();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(installationErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _save(Map<String, Department> departments) {
    if (!_form.currentState!.validate()) return;
    final tool = CategorieTool(
      label: _label.text,
      department: departments[_departmentId],
    );
    _run(
      () => _editing
          ? _service.update(widget.documentId!, tool)
          : _service.add(tool),
      _editing ? 'Équipement modifié' : 'Équipement ajouté',
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cet équipement ?'),
        content: Text(_label.text),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
        () => _service.delete(widget.documentId!), 'Équipement supprimé');
  }

  @override
  Widget build(BuildContext context) => PageModel(
        pageIndex: 11,
        title: 'Équipements',
        child: Theme(
          data: InstallationStyle.theme(context),
          child: ColoredBox(
            color: InstallationStyle.background,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _busy ? null : _returnToCatalog,
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Catalogue'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      InstallationPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _editing
                                  ? 'Modifier l’équipement'
                                  : 'Ajouter un équipement',
                              style: InstallationStyle.pageTitle,
                            ),
                            const SizedBox(height: 20),
                            FutureBuilder<List<Department>>(
                              future: _departments,
                              builder: (context, snapshot) {
                                if (snapshot.hasError) {
                                  return InstallationStateMessage(
                                    title: 'Chargement impossible',
                                    message: installationErrorMessage(
                                        snapshot.error!),
                                    tone: InstallationTone.error,
                                    icon: Icons.error_outline,
                                    action: OutlinedButton.icon(
                                      onPressed: () => setState(
                                          () => _departments = _load()),
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('Réessayer'),
                                    ),
                                  );
                                }
                                if (!snapshot.hasData) {
                                  return const InstallationStateMessage(
                                      loading: true, title: 'Chargement…');
                                }
                                return _fields(snapshot.data!);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _fields(List<Department> departments) {
    final byId = {
      for (final department in departments)
        if (department.id.isNotEmpty) department.id: department,
    };
    final canDelete =
        _editing && AccessControl.canDelete(ModuleName.CATEGORIE_TOOL);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _label,
            enabled: !_busy,
            decoration: const InputDecoration(labelText: 'Libellé'),
            validator: (value) {
              final label = (value ?? '').trim();
              if (label.isEmpty) return 'Libellé obligatoire';
              if (label.length > 120 || label.contains('/')) {
                return '120 caractères maximum, sans /';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _departmentId,
            decoration: const InputDecoration(labelText: 'Département'),
            isExpanded: true,
            items: [
              for (final department in byId.values)
                DropdownMenuItem(
                  value: department.id,
                  child: Text(department.label),
                ),
            ],
            onChanged: _busy ? null : (value) => _departmentId = value,
            validator: (value) =>
                value == null ? 'Département obligatoire' : null,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : () => _save(byId),
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Enregistrer'),
              ),
              if (canDelete)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: InstallationStyle.danger),
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Supprimer'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
