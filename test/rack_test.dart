import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_rack/hoodies.dart';
import 'package:studio_rack/main.dart';

void main() {
  // Layout depends on real glyph widths.
  setUpAll(() async {
    final sans = FontLoader('HostGrotesk');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      sans.addFont(rootBundle.load('assets/fonts/HostGrotesk-$weight.ttf'));
    }
    await sans.load();
  });

  testWidgets('Rack swipe, product options and bag work end to end', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const StudioRackApp());
    await tester.pumpAndSettle();
    expect(find.text('Form'), findsNothing);
    expect(find.text('Heavyweight'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-155, 0));
    await tester.pumpAndSettle();
    expect(find.text('Full-Zip'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Slide rack to Heavyweight'));
    await tester.pumpAndSettle();
    expect(find.text('Heavyweight'), findsOneWidget);
    await tester.tap(find.text('View hoodie'));
    await tester.pumpAndSettle();
    expect(find.text('Heavyweight'), findsOneWidget);
    expect(find.text('Cobalt'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Oat'));
    await tester.pumpAndSettle();

    // Nothing can be added until a size is chosen.
    await tester.tap(find.text('Choose a size'));
    await tester.pumpAndSettle();
    expect(find.text('Added to bag'), findsNothing);
    await tester.tap(find.text('XL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to bag'));
    await tester.pumpAndSettle();
    expect(find.text('Added to bag'), findsOneWidget);

    await tester.tap(find.byTooltip('Shopping bag'));
    await tester.pumpAndSettle();
    expect(find.text('Your bag'), findsOneWidget);
    expect(find.text('Oat, size XL'), findsOneWidget);
    await tester.tap(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    expect(find.text('\$158'), findsNWidgets(2));
    await tester.tap(find.byTooltip('One less'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Oat, size XL'), findsNothing);
    await tester.tap(find.byTooltip('Close bag'));
    await tester.pumpAndSettle();

    // The rack shows the color chosen on the product page.
    await tester.tap(find.byTooltip('Back to rack'));
    await tester.pumpAndSettle();
    expect(find.text('Heavyweight'), findsOneWidget);
    expect(
      tester
          .widgetList<GarmentImage>(find.byType(GarmentImage))
          .map((image) => image.photo.asset),
      contains('assets/garments/oat_front.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Every hoodie opens, and the bag adds up their prices', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const StudioRackApp());
    await tester.pumpAndSettle();
    for (final hoodie in hoodies) {
      await tester.tap(find.bySemanticsLabel('Slide rack to ${hoodie.name}'));
      await tester.pumpAndSettle();
      expect(find.text(hoodie.type), findsOneWidget);
      await tester.tap(find.text('View hoodie'));
      await tester.pumpAndSettle();
      expect(find.text(hoodie.about), findsOneWidget);
      // Every hoodie on the rack can be turned to its back or side view.
      final shade = hoodie.shades.first;
      expect(shade.views.length, greaterThan(1));
      final alternate = shade.views[1];
      expect(find.text(alternate.label), findsOneWidget);
      await tester.tap(find.text(alternate.label));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<GarmentImage>(find.byType(GarmentImage))
            .map((image) => image.photo.asset),
        contains(alternate.photo.asset),
      );
      await tester.tap(find.text('M'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to bag'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back to rack'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Shopping bag'));
    await tester.pumpAndSettle();
    final total = hoodies.fold(0, (sum, hoodie) => sum + hoodie.price);
    expect(find.text('\$$total'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Photo sizes match the files', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final hoodie in hoodies) {
      for (final shade in hoodie.shades) {
        for (final view in shade.views) {
          final photo = view.photo;
          final image =
              await decodeImageFromList(File(photo.asset).readAsBytesSync());
          expect(
            Size(image.width.toDouble(), image.height.toDouble()),
            photo.size,
            reason: photo.asset,
          );
        }
      }
    }
  });

  for (final window in const [
    Size(320, 568),
    Size(844, 390),
    Size(1280, 800),
  ]) {
    testWidgets('Rack and product fit a $window window', (tester) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const StudioRackApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('View hoodie'));
      await tester.pumpAndSettle();
      expect(find.text('Heavyweight'), findsOneWidget);
      // The button brings the sizes into reach even when they start hidden.
      await tester.tap(find.text('Choose a size'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('S'));
      await tester.pumpAndSettle();
      expect(find.text('Add to bag'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Rack survives rotating and resizing', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(const StudioRackApp());
    await tester.pumpAndSettle();
    for (final window in const [
      Size(844, 390),
      Size(1280, 800),
      Size(390, 844),
    ]) {
      tester.view.physicalSize = window;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Heavyweight'), findsOneWidget);
    }
  });

  testWidgets('Hoodie picker and button share a row on a 360 px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const StudioRackApp());
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('View hoodie')).dy,
      closeTo(tester.getCenter(find.byType(StyleRow)).dy, 1),
    );
  });
}
