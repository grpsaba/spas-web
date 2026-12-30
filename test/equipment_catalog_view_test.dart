import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spas_web/categorieTools/equipment_catalog_view.dart';

void main() {
  final entries = [
    for (var i = 1; i <= 20; i++)
      EquipmentCatalogEntry.fromDocument('balai-$i', {
        'label': 'Balai $i',
        'department': {'label': 'Nettoyage'},
      }),
    EquipmentCatalogEntry.fromDocument('ancienne-lampe', {
      'label': 'Éclairage portatif',
      'departmentId': 'security',
      'department': {'label': 'Nettoyage'},
    }),
  ];

  testWidgets('search covers every page and edits by document id',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1150, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? edited;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EquipmentCatalogView(
          entries: entries,
          onEdit: (id) => edited = id,
        ),
      ),
    ));

    expect(find.text('21 équipements'), findsOneWidget);
    expect(find.text('Éclairage portatif'), findsNothing);

    await tester.enterText(find.byType(TextField), 'eclairage');
    await tester.pumpAndSettle();
    expect(find.text('1 équipement'), findsOneWidget);
    expect(find.text('Département incohérent'), findsOneWidget);
    expect(find.text('Balai 1'), findsNothing);
    await tester.tap(find.text('Modifier'));
    expect(edited, 'ancienne-lampe');
  });

  testWidgets('compact catalog filters by effective department',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? edited;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EquipmentCatalogView(
          entries: [entries.first, entries.last],
          onEdit: (id) => edited = id,
          onAdd: () {},
        ),
      ),
    ));

    expect(find.text('Ajouter un équipement'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sécurité').last);
    await tester.pumpAndSettle();

    expect(find.text('Balai 1'), findsNothing);
    expect(find.text('Éclairage portatif'), findsOneWidget);
    await tester.tap(find.byTooltip('Modifier Éclairage portatif'));
    expect(edited, 'ancienne-lampe');
    expect(tester.takeException(), isNull);
  });
}
