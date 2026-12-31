// Redraws the Android launcher icons from the in-app mascot:
//   flutter test tool/generate_app_icon.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dude/core/widgets/dude_mascot.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _res = 'android/app/src/main/res';
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};
const _background = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC9BCFF), Color(0xFFFFC4E1), Color(0xFFFFD9B8)],
  ),
);

/// Android keeps the central 66 of 108 dp visible under every mask.
const _foreground = Center(child: DudeMascot.logo(size: 60));

void main() {
  testWidgets('writes launcher icons', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(512, 512);
    addTearDown(tester.view.reset);

    Future<void> save(
      Widget child,
      double logicalSize,
      double scale,
      String path,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.square(dimension: logicalSize, child: child),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: scale);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path)
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Widget tile(double size) => DecoratedBox(
      decoration: _background.copyWith(
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: Center(child: DudeMascot.logo(size: size * 0.8)),
    );

    for (final MapEntry(key: name, value: scale) in _densities.entries) {
      await save(tile(48), 48, scale, '$_res/mipmap-$name/ic_launcher.png');
      await save(
        _foreground,
        108,
        scale,
        '$_res/mipmap-$name/ic_launcher_foreground.png',
      );
    }
    await save(tile(512), 512, 1, 'assets/branding/logo.png');

    // The otters on the home screen widget; names match DudeWidget.kt.
    for (final (name, look) in const [
      ('ready', MascotLook.cheerful),
      ('excited', MascotLook.delighted),
      ('relaxed', MascotLook.relaxed),
    ]) {
      await save(
        Center(child: DudeMascot(look: look, size: 90)),
        96,
        3,
        '$_res/drawable-nodpi/widget_otter_$name.png',
      );
    }
  });
}
