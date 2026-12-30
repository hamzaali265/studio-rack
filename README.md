# Studio Rack

An original Flutter concept for a tactile apparel shop, inspired by the physical-rack interaction shown by @zain_dev_ in [this Instagram reel](https://www.instagram.com/reel/DgMj4A2O1BL/). Uses its own code and bundled photos (see Photos), not the creator's code, brands or assets.

## Demo
- Swipe the rack, or tap a picture, to move between four different hoodies. Hoodies swing on their hangers and the light behind the glass drifts as you move.
- Tap a hoodie to open it. Every hoodie can be turned by tapping it, dragging it or using Front/Back (or Front/Side on the Heavyweight, which also comes in four colors).
- Choose a size, then add it to a local demo bag. Quantities can be changed or removed there.
- No network, authentication or real payment/checkout.

## Design
- Colors follow the hero of hamza-ali-portfolio: ink `#171A21`, blue `#1D4BFF` for actions, and its ribbed-glass sun ported to `shaders/glass.frag`. The sun turns blue behind warm-colored hoodies so they stand out.
- Host Grotesk (OFL, bundled), pill buttons and round-capped line icons (`lib/glyphs.dart`) match the portfolio too.

## Photos
Hoodies, prices and photo details live in `lib/hoodies.dart`. The Heavyweight photos are generated. The other three hoodies (front and back views) are rendered blank from free layered PSD mockups with wooden hangers composited onto them:

- Drawstring: [Rebrandy Free Hoodie Mockup](https://www.free-mockup.com/mockups/hoodie-mockup-psd-3/) (front and back, on wooden hanger)
- Full-Zip: [MockupNest Free Zipper Hoodie Mockup](https://mockupnest.com/free-zipper-hoodie-mockup/) (front) and [MockupNest Free Black Hoodie Back Side](https://mockupnest.com/free-black-hoodie-mockup-back-side/) (back), free personal & commercial license
- Raglan: [GraphicGoogle Free Front and Back Hoodie Mockup](https://graphicgoogle.com/free-front-and-back-hoodie-mockup/) (front and back, tinted pine green & cream)

Names, prices and fabric descriptions are made up for the demo.

## Run
Requires Flutter 3.27+ (tested version is documented in final verification). From this folder:

```sh
flutter pub get
flutter run
```

If platform folders aren't included, generate them once with `flutter create --platforms=android,ios,web .` before these commands. For a web preview, `flutter run -d chrome`.

Record a native device at 9:16, starting mid-swipe, then tap the Heavyweight, turn it, select oat, select XL and add to bag. Avoid attributing the original reference's design or code to yourself. This is a 2.5D sprite-based rendering prototype, not a simulated cloth mesh.

## Tests
`flutter analyze` and `flutter test`. The screenshots in `test/goldens` vary slightly between Flutter versions; refresh them with `flutter test --update-goldens`. Last checked with Flutter 3.47.6. Native device builds have not been run.

To regenerate the silent actual-render demonstration frames: `RACK_FRAMES=/tmp/rack-frames flutter test tool/capture.dart`. The regular tests are under `test/`.
