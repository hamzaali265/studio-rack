// Visual snapshots rendered with real bundled fonts and image assets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_rack/glass.dart';
import 'package:studio_rack/hoodies.dart';
import 'package:studio_rack/main.dart';

void main() {
  testWidgets('Render mobile rack and product detail', (tester) async {
    // Tests draw box shadows as hard bars by default.
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await Glass.load();
      final sans = FontLoader('HostGrotesk');
      for (final weight in ['Regular', 'Medium', 'SemiBold']) {
        sans.addFont(rootBundle.load('assets/fonts/HostGrotesk-$weight.ttf'));
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      await sans.load();
    });
    await tester.pumpWidget(const RepaintBoundary(
        key: ValueKey('preview'), child: StudioRackApp()));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(RackScreen));
      for (final shade in hoodies.expand((hoodie) => hoodie.shades)) {
        for (final view in shade.views) {
          await precacheImage(AssetImage(view.photo.asset), context);
        }
      }
    });
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('preview')),
        matchesGoldenFile('goldens/rack.png'));
    await tester.tap(find.text('View hoodie'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('preview')),
        matchesGoldenFile('goldens/product.png'));
    await tester.tap(find.text('L'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to bag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View bag'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('preview')),
        matchesGoldenFile('goldens/bag.png'));
    debugDisableShadows = true;
  });
}
