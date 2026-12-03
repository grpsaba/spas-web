// Preview image of « Versions des téléphones » with SYNTHETIC data only.
//
//   flutter test tool/preview_phone_versions_test.dart
//
// Writes docs/images/phone-versions.png. Not part of the default
// `flutter test` run (files under tool/ are not collected).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spas_web/geo_tracking/models/phone_versions.dart';
import 'package:spas_web/geo_tracking/widgets/phone_versions_card.dart';
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';

import '../test/geo_tracking/phone_versions_fixtures.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = await File(path).readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

String _materialIconsPath() {
  // flutter_tester lives in <flutter>/bin/cache/artifacts/engine/<host>/.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final candidates = [
    '$artifacts/material_fonts/MaterialIcons-Regular.otf',
    if (Platform.environment['FLUTTER_ROOT'] != null)
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  return candidates.firstWhere((p) => File(p).existsSync(),
      orElse: () => candidates.first);
}

void main() {
  testWidgets('preview « Versions des téléphones »', (tester) async {
    await tester.runAsync(() async {
      await _loadFont('Roboto', [
        'assets/fonts/Roboto-Regular.ttf',
        'assets/fonts/Roboto-Bold.ttf',
      ]);
      await _loadFont('MaterialIcons', [_materialIconsPath()]);
    });
    tester.view.physicalSize = const Size(1280, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true),
      builder: (context, child) => RepaintBoundary(key: key, child: child),
      home: Scaffold(
        backgroundColor: PointageColors.background,
        body: Padding(
          padding: const EdgeInsets.all(PointageSpacing.lg),
          child: Align(
            alignment: Alignment.topLeft,
            child: PhoneVersionsCard(
              report:
                  PhoneVersionsReport.fromEvents(syntheticPhoneVersionEvents()),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('docs/images/phone-versions.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('Aperçu : ${file.path} (${image.width}×${image.height})');
    });
  });
}
