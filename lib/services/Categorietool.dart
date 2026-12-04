import 'package:cloud_firestore/cloud_firestore.dart';

import '../model.dart';
import 'department_scope.dart';
import 'tenant_scope.dart';

class CategorieToolService {
  static const collectionName = 'categorieTools';
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collectionReference =>
      _db.collection(collectionName);

  Query<Map<String, dynamic>> get _scopedQuery =>
      DepartmentScope.applyToDepartmentQuery(
        _collectionReference,
      );

  Future<void> add(CategorieTool tool) async {
    final data = _writeData(tool);
    final ref = _collectionReference.doc(tool.label);
    await _db.runTransaction((transaction) async {
      if ((await transaction.get(ref)).exists) {
        throw StateError('Ce libellé est déjà utilisé dans le catalogue.');
      }
      transaction.set(ref, data);
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> all() {
    return TenantScope.watchQuery(
      'CategorieToolService.all',
      _scopedQuery,
    );
  }

  Future<void> delete(String id) {
    return _collectionReference.doc(id).delete();
  }

  Future<CategorieTool> one(String id) async {
    final snapshot = await _collectionReference.doc(id).get();
    final json = snapshot.data();
    if (json == null) throw StateError('Équipement introuvable.');
    if (!DepartmentScope.matchesDepartment(departmentIdFromJson(json))) {
      throw StateError('Équipement hors de votre périmètre.');
    }
    return CategorieTool.fromJson({...json, 'label': json['label'] ?? id});
  }

  Future<void> update(String id, CategorieTool tool) {
    return _collectionReference.doc(id).update(_writeData(tool));
  }

  Map<String, dynamic> _writeData(CategorieTool tool) {
    tool.label = tool.label.trim();
    if (tool.label.isEmpty ||
        tool.label.length > 120 ||
        tool.label.contains('/')) {
      throw StateError(
          'Saisissez un libellé de 120 caractères maximum, sans /.');
    }
    tool.departmentId = tool.department?.id;
    TenantScope.applyTenantIdForWrite(tool);
    return tool.toJson();
  }
}
