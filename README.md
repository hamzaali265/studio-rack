<div align="center">

# Studio Rack

**A tactile Flutter apparel storefront with pendulum hanger physics, front/back garment views, and a custom GLSL ribbed-glass shader.**

<p>
  <img src="https://img.shields.io/badge/Flutter-3.27%2B-1D4BFF?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.27+" />
  <img src="https://img.shields.io/badge/Dart-3.4%2B-171A21?style=flat-square&logo=dart&logoColor=white" alt="Dart 3.4+" />
  <img src="https://img.shields.io/badge/Shader-GLSL%20Fragment-171A21?style=flat-square" alt="GLSL Fragment Shader" />
  <img src="https://img.shields.io/badge/Platforms-iOS%20%C2%B7%20Android%20%C2%B7%20Web-1D4BFF?style=flat-square" alt="iOS, Android, Web" />
</p>

<br />

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/rack.gif" alt="Swiping the clothes rack with pendulum physics and ribbed-glass sun transition" width="100%" /><br />
      <sub><strong>Rack &amp; Physics</strong> — swipe &amp; swing</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/flip.gif" alt="Full-Zip hoodie front and back inspection and size selection" width="100%" /><br />
      <sub><strong>Front / Back</strong> — multi-angle inspect</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/bag.gif" alt="Heavyweight color swatches, side view, and live shopping bag" width="100%" /><br />
      <sub><strong>Swatches &amp; Bag</strong> — colors &amp; cart</sub>
    </td>
  </tr>
</table>

</div>

<br />

## Overview

Studio Rack explores how physical retail cues can translate into a responsive mobile and web UI without heavy 3D meshes. Garments hang from a brushed steel rail on aligned wooden hangers, swing under a damped spring when you swipe, and sit in front of a custom ribbed-glass sun backdrop that shifts color as you browse.

- **Pendulum hanger physics** — `PageView` velocity drives a damped spring (`Ticker`) pivoting each garment at its hook contact point, with slight phase offsets between neighbors so the rack moves naturally.
- **Custom GLSL ribbed-glass backdrop** — `shaders/glass.frag` refracts a glowing sun and drifting blue/lavender haze through vertical glass ribs, smoothly shifting from warm orange to electric blue behind warm-toned garments.
- **Interactive multi-angle inspection** — Tap, drag horizontally, or use the frosted view toggle to flip between **Front / Back** (or **Front / Side** on the Heavyweight) with preloaded assets and hero transitions.
- **Cohesive visual system** — Built with bundled **Host Grotesk** typography, pill controls, custom canvas-drawn line icons (`lib/glyphs.dart`), and a custom-painted steel swivel hook (`HookPainter`) wrapping over and behind the rail.
- **Responsive layout & local bag** — Adapts from compact phones (`320px`) to desktop split view (`>= 760px`), with size selection guards and a local demo bag supporting live quantity updates and item removal.

---

## Lineup

| Hoodie | Silhouette | Colorways | Angles | Price |
| --- | --- | --- | --- | ---: |
| **Drawstring** | Minimal pocketless brushed cotton pullover with flat cords | Heather chalk | Front · Back | $64 |
| **Heavyweight** | Boxy 460 gsm cotton fleece pullover, relaxed fit | Cobalt · Charcoal · Oat · Burnt clay | Front · Side | $79 |
| **Full-Zip** | Heavy zip-up fleece with contrast hood, metal zip & split pockets | Graphite & amber | Front · Back | $92 |
| **Raglan** | Raglan-sleeve fleece pullover with contrast hood & kangaroo pocket | Pine & cream | Front · Back | $74 |

<sub>Names, prices, and fabric copy are demo placeholders configured in <code>lib/hoodies.dart</code>. No network, authentication, or checkout is wired up.</sub>

---

## Architecture

```text
├── lib/
│   ├── main.dart        # RackScreen, pendulum physics, HookPainter, ProductScreen, BagSheet
│   ├── hoodies.dart     # Catalog data, colorway definitions, collar anchor coordinates
│   ├── glass.dart       # FragmentProgram loader & _GlassPainter with gradient fallback
│   └── glyphs.dart      # Custom rounded-cap vector icons (bag, back, close, check, +/-, trash)
├── shaders/
│   └── glass.frag       # Vertical ribbed-glass refraction & drifting sun shader
├── assets/
│   ├── fonts/           # Bundled Host Grotesk (Regular, Medium, SemiBold + OFL license)
│   └── garments/        # Cutout PNG/WebP front, side, and back garment sprites
├── test/
│   ├── rack_test.dart   # End-to-end flow, asset dimension checks, responsive & rotation tests
│   ├── preview_test.dart# Real-font golden snapshot verification
│   └── goldens/         # Reference mobile renders (rack, product, bag)
└── tool/
    └── capture.dart     # Live frame capture script for 9:16 & 4:5 demo reels
```

---

## Running Locally

Requires **Flutter 3.27+** (verified on Flutter 3.47.6).

```sh
flutter pub get
flutter run
```

To preview in Chrome:

```sh
flutter run -d chrome
```

### Tests & Verification

```sh
flutter analyze
flutter test
```

Refresh golden snapshots after intentional UI updates:

```sh
flutter test --update-goldens test/preview_test.dart
```

Capture live rendered frames for video demos:

```sh
RACK_FRAMES=/tmp/rack-frames flutter test tool/capture.dart
```

---

## Design & Credits

- **Interaction concept** — Inspired by the tactile clothing-rack interaction shared by `@zain_dev_` in [this Instagram reel](https://www.instagram.com/reel/DgMj4A2O1BL/). All code, shader work, UI, and assets in this repository are original or sourced under free licenses.
- **Visual language** — Color palette (`#171A21` ink, `#1D4BFF` electric blue, `#DCE6FA` haze), Host Grotesk typography, pill buttons, and ribbed-glass sun shader are adapted from [hamza-ali-portfolio](https://hamza-ali-portfolio-xi.vercel.app/).
- **Garment assets** — Heavyweight photos are custom 2.5D sprites; the front/back hoodies are blank renders from free layered PSD mockups with matching wooden hangers composited:
  - **Drawstring** — [Rebrandy Free Hoodie Mockup](https://www.free-mockup.com/mockups/hoodie-mockup-psd-3/)
  - **Full-Zip** — [MockupNest Free Zipper Hoodie](https://mockupnest.com/free-zipper-hoodie-mockup/) & [Free Black Hoodie Back Side](https://mockupnest.com/free-black-hoodie-mockup-back-side/)
  - **Raglan** — [GraphicGoogle Free Front & Back Hoodie Mockup](https://graphicgoogle.com/free-front-and-back-hoodie-mockup/)
