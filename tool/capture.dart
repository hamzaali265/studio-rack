import 'dart:io';
import 'dart:ui' as ui;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_rack/glass.dart';
import 'package:studio_rack/hoodies.dart';
import 'package:studio_rack/main.dart';

void main() {
  testWidgets('Capture the live app interaction frames', (tester) async {
    debugDisableShadows = false;
    final width =
        double.tryParse(Platform.environment['RACK_WIDTH'] ?? '') ?? 450;
    final height =
        double.tryParse(Platform.environment['RACK_HEIGHT'] ?? '') ?? 800;
    final pixelRatio =
        double.tryParse(Platform.environment['RACK_PIXEL_RATIO'] ?? '') ??
            (1080 / 450);
    final fps = int.tryParse(Platform.environment['RACK_FPS'] ?? '') ?? 30;
    final step = Duration(microseconds: (1000000 / fps).round());

    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      await Glass.load();
      for (final entry in <String, List<String>>{
        'HostGrotesk': [
          'assets/fonts/HostGrotesk-Regular.ttf',
          'assets/fonts/HostGrotesk-Medium.ttf',
          'assets/fonts/HostGrotesk-SemiBold.ttf',
        ],
        'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final path in entry.value) {
          loader.addFont(rootBundle.load(path));
        }
        await loader.load();
      }
    });

    await tester.pumpWidget(
      const RepaintBoundary(key: ValueKey('capture'), child: StudioRackApp()),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(RackScreen));
      for (final shade in hoodies.expand((hoodie) => hoodie.shades)) {
        for (final view in shade.views) {
          await precacheImage(AssetImage(view.photo.asset), context);
        }
      }
    });
    await tester.pumpAndSettle();

    final rawOutPath = Platform.environment['RACK_RAW_OUT'];
    final rawSink = rawOutPath == null
        ? null
        : File(rawOutPath).openSync(mode: FileMode.write);
    final dir = rawOutPath != null
        ? null
        : (Directory(Platform.environment['RACK_FRAMES'] ?? '/tmp/rack-frames')
          ..createSync(recursive: true));
    addTearDown(() => rawSink?.closeSync());
    var index = 0;

    Future<void> capture({int frames = 1}) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(step);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('capture')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: pixelRatio);
          final data = await image.toByteData(
            format: rawSink != null
                ? ui.ImageByteFormat.rawRgba
                : ui.ImageByteFormat.png,
          );
          final bytes = data!.buffer.asUint8List();
          if (rawSink != null) {
            rawSink.writeFromSync(bytes);
            index++;
          } else {
            final file = File(
              '${dir!.path}/frame_${(index++).toString().padLeft(4, '0')}.png',
            );
            await file.writeAsBytes(bytes);
          }
          image.dispose();
        });
      }
    }

    Future<void> smoothDrag(double totalDx, int steps) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      final delta = totalDx / steps;
      for (var i = 0; i < steps; i++) {
        await gesture.moveBy(Offset(delta, 0));
        await capture();
      }
      await gesture.up();
    }

    int sec(double seconds) => (seconds * fps).round();

    // 1. Open on Heavyweight (Cobalt) over the warm ribbed-glass sun.
    await capture(frames: sec(0.55));

    // 2. Drag right -> Full-Zip (Graphite & amber, sun shifts to blue).
    await smoothDrag(-width * 0.56, sec(0.55));
    await capture(frames: sec(0.85));

    // 3. Drag right -> Raglan (Pine & cream, sun shifts back to orange).
    await smoothDrag(-width * 0.56, sec(0.55));
    await capture(frames: sec(0.8));

    // 4. Tap Drawstring picker -> rack glides back across with pendulum swing.
    await tester.tap(find.bySemanticsLabel('Slide rack to Drawstring'));
    await capture(frames: sec(1.05));

    // 5. Slide to Full-Zip and open its product page.
    await tester.tap(find.bySemanticsLabel('Slide rack to Full-Zip'));
    await capture(frames: sec(0.95));
    await tester.tap(find.text('View hoodie'));
    await capture(frames: sec(0.95));

    // 6. Flip Full-Zip to Back view, pick size L, add to bag.
    await tester.tap(find.text('Back'));
    await capture(frames: sec(1.15));
    await tester.tap(find.text('Front'));
    await capture(frames: sec(0.55));
    await tester.tap(find.text('L'));
    await capture(frames: sec(0.45));
    await tester.tap(find.text('Add to bag'));
    await capture(frames: sec(0.75));

    // 7. Return to rack, slide to Heavyweight, open it.
    await tester.tap(find.byTooltip('Back to rack'));
    await capture(frames: sec(0.75));
    await tester.tap(find.bySemanticsLabel('Slide rack to Heavyweight'));
    await capture(frames: sec(0.85));
    await tester.tap(find.text('View hoodie'));
    await capture(frames: sec(0.85));

    // 8. Turn Heavyweight to Side, switch swatches (Burnt clay -> Oat), pick XL.
    await tester.tap(find.text('Side'));
    await capture(frames: sec(0.9));
    await tester.tap(find.bySemanticsLabel('Burnt clay'));
    await capture(frames: sec(0.95));
    await tester.tap(find.bySemanticsLabel('Oat'));
    await capture(frames: sec(0.75));
    await tester.tap(find.text('Front'));
    await capture(frames: sec(0.55));
    await tester.tap(find.text('XL'));
    await capture(frames: sec(0.45));
    await tester.tap(find.text('Add to bag'));
    await capture(frames: sec(0.75));

    // 9. Open shopping bag and bump quantity to show live subtotal.
    await tester.tap(find.text('View bag'));
    await capture(frames: sec(1.0));
    await tester.tap(find.byTooltip('One more').last);
    await capture(frames: sec(1.2));

    expect(tester.takeException(), isNull);
    debugDisableShadows = true;
  }, timeout: const Timeout(Duration(minutes: 12)));
}
