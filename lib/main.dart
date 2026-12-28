import 'dart:math' as math;
import 'dart:ui' show ClipOp, ImageFilter;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'glass.dart';
import 'glyphs.dart';
import 'hoodies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Glass.load();
  runApp(const StudioRackApp());
}

// Same names and values as the portfolio.
const ink = Color(0xff171a21);
const blue = Color(0xff1d4bff);
const haze = Color(0xffdce6fa);
const mist = Color(0xfff0f2f4);
const surface = Color(0xffffffff);

/// Shared by both screens so the rail holds still between them.
const railTop = 14.0;

const sizes = ['XS', 'S', 'M', 'L', 'XL'];

/// The glass at a fractional rack position. [cool] is how blue the sun is.
Glass glassAt(double page, double cool, {Offset sun = const Offset(.5, .34)}) =>
    Glass(drift: page * .9, cool: cool, sun: sun);

class BagItem {
  final Hoodie hoodie;
  final Shade shade;
  final String size;
  final int quantity;
  const BagItem(this.hoodie, this.shade, this.size, [this.quantity = 1]);

  int get total => quantity * hoodie.price;
}

class Bag extends ChangeNotifier {
  final _items = <BagItem>[];

  List<BagItem> get items => List.unmodifiable(_items);
  int get count => _items.fold(0, (sum, item) => sum + item.quantity);
  int get subtotal => _items.fold(0, (sum, item) => sum + item.total);

  void add(Hoodie hoodie, Shade shade, String size) =>
      _change(BagItem(hoodie, shade, size), 1);

  void removeOne(BagItem item) => _change(item, -1);

  void _change(BagItem item, int by) {
    final at =
        _items.indexWhere((e) => e.shade == item.shade && e.size == item.size);
    final quantity = (at < 0 ? 0 : _items[at].quantity) + by;
    final changed = BagItem(item.hoodie, item.shade, item.size, quantity);
    if (at < 0) {
      _items.add(changed);
    } else if (quantity > 0) {
      _items[at] = changed;
    } else {
      _items.removeAt(at);
    }
    notifyListeners();
  }
}

class StudioRackApp extends StatefulWidget {
  const StudioRackApp({super.key});
  @override
  State<StudioRackApp> createState() => _StudioRackAppState();
}

class _StudioRackAppState extends State<StudioRackApp> {
  final bag = Bag();

  @override
  void dispose() {
    bag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Studio Rack',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'HostGrotesk',
          colorScheme: const ColorScheme.light(
            primary: blue,
            onPrimary: surface,
            surface: surface,
            onSurface: ink,
          ),
          textTheme: ThemeData.light()
              .textTheme
              .apply(
                fontFamily: 'HostGrotesk',
                bodyColor: ink,
                displayColor: ink,
              )
              .copyWith(
                // Material tracks small text out; the portfolio does not.
                bodyMedium: const TextStyle(
                  fontFamily: 'HostGrotesk',
                  color: ink,
                  letterSpacing: 0,
                ),
              ),
        ),
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: child!,
        ),
        home: RackScreen(bag: bag),
      );
}

// ---------------------------------------------------------------- Rack

class RackScreen extends StatefulWidget {
  final Bag bag;
  const RackScreen({super.key, required this.bag});
  @override
  State<RackScreen> createState() => _RackScreenState();
}

class _RackScreenState extends State<RackScreen>
    with SingleTickerProviderStateMixin {
  PageController? _controller;
  PageController get controller => _controller!;
  int selected = _first;

  /// Starts with a neighbor on either side.
  static const _first = 1;

  /// The color each hoodie is shown in, remembered from its page.
  final _shades = [for (final hoodie in hoodies) hoodie.shades.first];

  /// The rack position the backdrop follows.
  final _position = ValueNotifier<double>(_first.toDouble());

  /// Hoodies hang straight at rest and swing like pendulums when the rack is
  /// pushed. The page velocity drives a damped spring.
  late final Ticker _ticker = createTicker(_swingTick);
  final _swing = ValueNotifier<double>(0);
  double _swingVelocity = 0;
  double _lastPage = _first.toDouble();
  Duration _lastTick = Duration.zero;

  double get _page => _controller != null &&
          controller.hasClients &&
          controller.position.haveDimensions
      ? controller.page ?? selected.toDouble()
      : selected.toDouble();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final shade in _shades) {
      precacheImage(AssetImage(shade.front.asset), context);
    }
    // Hoodies keep a sensible size on wide windows; more of the rail shows.
    final window = MediaQuery.sizeOf(context);
    final cell = math.min(window.width * .62, window.height * .3);
    final fraction = window.width == 0 ? .62 : cell / window.width;
    final old = _controller;
    if (old != null && (old.viewportFraction - fraction).abs() < .001) return;
    _controller =
        PageController(initialPage: selected, viewportFraction: fraction)
          ..addListener(_onScroll);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _swing.dispose();
    _position.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Resizing or rotating moves the page during layout, when nothing may
    // rebuild yet.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onScroll();
      });
      return;
    }
    _position.value = _page;
    if (_ticker.isActive || MediaQuery.disableAnimationsOf(context)) return;
    _lastPage = _page;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _swingTick(Duration elapsed) {
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, .05);
    _lastTick = elapsed;
    if (dt == 0) return;
    final page = _page;
    final push = (-(page - _lastPage) / dt * .05).clamp(-.24, .24);
    _lastPage = page;
    _swingVelocity += (-85 * (_swing.value - push) - 5.5 * _swingVelocity) * dt;
    _swing.value += _swingVelocity * dt;
    if (push == 0 && _swing.value.abs() < .001 && _swingVelocity.abs() < .01) {
      _swing.value = 0;
      _swingVelocity = 0;
      _ticker.stop();
    }
  }

  void _slideTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToPage(index);
    } else {
      controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  /// The sun behind the rack, blended between the two nearest hoodies.
  double _cool(double page) {
    final p = page.clamp(0.0, _shades.length - 1.0);
    final a = _shades[p.floor()].cool;
    return a + (_shades[p.ceil()].cool - a) * (p - p.floor());
  }

  void openProduct(int index) {
    if (index != selected) controller.jumpToPage(index);
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: ProductScreen(
            index: index,
            initialShade: _shades[index],
            bag: widget.bag,
            // Going back returns to the color you ended up on.
            onShadeChanged: (shade) => setState(() => _shades[index] = shade),
          ),
        ),
      ),
    );
  }

  Widget _hanger(int i) => Semantics(
        button: true,
        label: '${hoodies[i].name}, view details',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openProduct(i),
          child: ValueListenableBuilder<double>(
            valueListenable: _swing,
            builder: (_, swing, child) => Transform.rotate(
              // Neighbors differ slightly so the rack never moves as one.
              angle: swing * (1 + (i.isEven ? .14 : -.14)),
              // Pivot where the hook rests on the rail.
              alignment: const Alignment(.06, -1),
              origin: const Offset(0, GarmentImage.hangInset),
              child: child,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: GarmentHero(shade: _shades[i]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _position,
        builder: (context, child) => Scaffold(
          backgroundColor: haze,
          body: Stack(
            fit: StackFit.expand,
            children: [
              glassAt(_position.value, _cool(_position.value)),
              child!
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 20, 0),
                child: Row(
                  children: [
                    const Spacer(),
                    BagButton(bag: widget.bag),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    const Positioned(
                      top: railTop,
                      left: 0,
                      right: 0,
                      child: Rail(),
                    ),
                    Positioned.fill(
                      top: railTop - GarmentImage.hangInset,
                      child: PageView.builder(
                        controller: controller,
                        clipBehavior: Clip.none,
                        itemCount: hoodies.length,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (i) => setState(() => selected = i),
                        itemBuilder: (_, i) => _hanger(i),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          hoodies[selected].name,
                          style: const TextStyle(
                            fontSize: 76,
                            height: 1,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -3.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              hoodies[selected].type,
                              style: const TextStyle(fontSize: 18),
                            ),
                          ),
                          Text(
                            '\$${hoodies[selected].price}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          runSpacing: 12,
                          children: [
                            StyleRow(
                              shades: _shades,
                              selected: selected,
                              onSelected: _slideTo,
                            ),
                            FilledButton(
                              onPressed: () => openProduct(selected),
                              style: primaryButton,
                              child: const Text('View hoodie'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

// ---------------------------------------------------------------- Shared

/// Buttons swap blue and ink under a pointer, as on the portfolio.
WidgetStateProperty<Color> _hover(Color rest, Color hovered) =>
    WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.hovered) ? hovered : rest,
    );

final primaryButton = FilledButton.styleFrom(
  foregroundColor: surface,
  minimumSize: const Size(0, 52),
  padding: const EdgeInsets.symmetric(horizontal: 24),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(
    fontFamily: 'HostGrotesk',
    fontSize: 17,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
  ),
).copyWith(backgroundColor: _hover(blue, ink));

final lineButton = primaryButton.copyWith(
  backgroundColor: _hover(Colors.transparent, ink),
  foregroundColor: _hover(ink, surface),
  side: const WidgetStatePropertyAll(BorderSide(color: ink, width: 1.5)),
);

/// A round ink button holding one icon.
class RoundButton extends StatelessWidget {
  final Glyph glyph;
  final String tooltip;
  final VoidCallback onPressed;
  const RoundButton({
    super.key,
    required this.glyph,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          foregroundColor: surface,
          fixedSize: const Size.square(46),
        ).copyWith(backgroundColor: _hover(ink, blue)),
        icon: GlyphIcon(glyph),
      );
}

/// The frosted white pill that groups related choices.
class Dock extends StatelessWidget {
  final Widget child;
  const Dock({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: surface.withValues(alpha: .76),
          shape: StadiumBorder(
            side: BorderSide(color: ink.withValues(alpha: .06)),
          ),
        ),
        child: Padding(padding: const EdgeInsets.all(5), child: child),
      );
}

/// One choice inside a [Dock].
class DockOption extends StatelessWidget {
  final String label;
  final bool selected;
  final bool strong;
  final double height;
  final VoidCallback onTap;
  const DockOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.strong = false,
    this.height = 38,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: height,
          decoration: ShapeDecoration(
            color: ink.withValues(alpha: !selected ? 0 : (strong ? 1 : .1)),
            shape: const StadiumBorder(),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: selected && strong ? surface : ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// A steel clothes rail. The hanger hooks paint over it.
class Rail extends StatelessWidget {
  static const height = 8.0;

  const Rail({super.key});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xff8d9195),
              Color(0xfff6f7f8),
              Color(0xffb3b7ba),
              Color(0xff5b5f63),
            ],
            stops: [0, .28, .6, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: ink.withValues(alpha: .18),
              offset: const Offset(0, 16),
              blurRadius: 7,
            ),
          ],
        ),
      );
}

/// A garment photo. When [hung], the photographed hook is replaced by one that
/// loops around the [Rail], and the garment throws a shadow on the wall. The
/// top of a hung garment sits [hangInset] above the rail.
class GarmentImage extends StatelessWidget {
  static const hangInset = 3.0;

  final Photo photo;
  final bool hung;
  const GarmentImage({
    super.key,
    required this.photo,
    this.hung = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!hung) return _image();
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (_, box) => _image(
          // The hook waits for the photo so it never hangs there empty.
          frameBuilder: (_, image, frame, loaded) => loaded || frame != null
              ? _hang(image, box.biggest)
              : const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _image({ImageFrameBuilder? frameBuilder}) => Image.asset(
        photo.asset,
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: frameBuilder,
      );

  Widget _hang(Widget image, Size box) {
    final scale = math.min(
      box.width / photo.size.width,
      box.height / photo.size.height,
    );
    final collar = Offset(
      (box.width - photo.size.width * scale) / 2 + photo.collar.dx * scale,
      photo.collar.dy * scale,
    );
    final garment = CustomPaint(
      foregroundPainter: HookPainter(collar),
      child: ClipPath(
        clipper: _WithoutPhotoHook(collar, photo.hookReach * scale),
        child: image,
      ),
    );
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(13, 17),
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(
              ink.withValues(alpha: .2),
              BlendMode.srcIn,
            ),
            child: ImageFiltered(imageFilter: _shadowBlur, child: garment),
          ),
        ),
        garment,
      ],
    );
  }
}

final _shadowBlur = ImageFilter.blur(sigmaX: 7, sigmaY: 7);

class _WithoutPhotoHook extends CustomClipper<Path> {
  final Offset collar;
  final double reach;
  const _WithoutPhotoHook(this.collar, this.reach);

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(
      Rect.fromLTRB(collar.dx - reach, 0, collar.dx + reach, collar.dy),
    );

  @override
  bool shouldReclip(_WithoutPhotoHook old) =>
      collar != old.collar || reach != old.reach;
}

/// A swivel hook seen at an angle: up in front of the rail, over the top, and
/// down behind it. The loop is sized to the rail; only the stem stretches.
class HookPainter extends CustomPainter {
  final Offset collar;
  const HookPainter(this.collar);

  static const _dark = Color(0xff3c3f42);
  static const _mid = Color(0xff989da1);
  static const _light = Color(0xfff7f8f8);

  void _wire(Canvas canvas, Path path) {
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawPath(path, stroke(_dark, 3.6));
    canvas.drawPath(path, stroke(_mid, 2.2));
    canvas.drawPath(path.shift(const Offset(-.4, -.3)), stroke(_light, .8));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const half = Rail.height / 2;
    const top = -half - 1.6;
    final stem = collar.dy - GarmentImage.hangInset - half;
    canvas.save();
    canvas.translate(collar.dx, GarmentImage.hangInset + half);

    // One continuous wire, from the tip behind the rail to the wood.
    final neck = math.min(stem - 5, half + 15);
    final wire = Path()
      ..moveTo(-8.5, half + 5)
      ..lineTo(-7.5, 3)
      ..cubicTo(-7.5, -2, -5, top, 0, top)
      ..cubicTo(5, top, 7.5, -2, 7.5, 3)
      ..cubicTo(7.5, half + 6, 0, half + 6, 0, neck)
      ..lineTo(0, stem);
    canvas.save();
    canvas.clipRect(
      const Rect.fromLTRB(-30, -half, 30, half),
      clipOp: ClipOp.difference,
    );
    _wire(canvas, wire);
    canvas.restore();

    // Only the right-hand side crosses in front of the rail.
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(0, -half, 30, half));
    canvas.drawPath(
      wire.shift(const Offset(2.5, 1)),
      Paint()
        ..color = ink.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
    _wire(canvas, wire);
    canvas.restore();

    // Metal collar where the hook screws into the wood.
    final ferrule = RRect.fromRectAndRadius(
      Rect.fromLTRB(-4, stem - 3, 4, stem + 1.5),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(
      ferrule,
      Paint()
        ..shader = const LinearGradient(
          colors: [_mid, _light, _mid, _dark],
          stops: [0, .3, .65, 1],
        ).createShader(ferrule.outerRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(HookPainter old) => collar != old.collar;
}

/// Carries a hoodie between the rack and its page.
class GarmentHero extends StatelessWidget {
  final Shade shade;
  final Widget? child;
  const GarmentHero({super.key, required this.shade, this.child});

  @override
  Widget build(BuildContext context) => Hero(
        tag: shade,
        child: child ?? GarmentImage(photo: shade.front),
      );
}

/// Picks a hoodie on the rack by its picture.
class StyleRow extends StatelessWidget {
  final List<Shade> shades;
  final int selected;
  final ValueChanged<int> onSelected;
  const StyleRow({
    super.key,
    required this.shades,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, shade) in shades.indexed)
            Semantics(
              label: 'Slide rack to ${hoodies[i].name}',
              selected: selected == i,
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  // Four share a 360 px row with the button.
                  width: 41,
                  height: 52,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: surface.withValues(alpha: selected == i ? .76 : 0),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected == i ? ink : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Image.asset(
                    shade.front.asset,
                    cacheWidth: 120,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
        ],
      );
}

class SwatchRow extends StatelessWidget {
  final List<Shade> shades;
  final Shade selected;
  final ValueChanged<Shade> onSelected;
  const SwatchRow({
    super.key,
    required this.shades,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Transform.translate(
        // Aligns the swatch, not its larger tap area, with the text edge.
        offset: const Offset(-7, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final shade in shades)
              Semantics(
                label: shade.name,
                selected: selected == shade,
                button: true,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onSelected(shade),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 36,
                      height: 36,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected == shade ? ink : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: shade.fabric,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

class BagButton extends StatelessWidget {
  final Bag bag;
  const BagButton({super.key, required this.bag});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: bag,
        builder: (context, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            RoundButton(
              glyph: Glyph.bag,
              tooltip: 'Shopping bag',
              onPressed: () => showBagSheet(context, bag),
            ),
            if (bag.count > 0)
              Positioned(
                right: -3,
                top: -3,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    height: 22,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: const ShapeDecoration(
                      color: blue,
                      shape: StadiumBorder(),
                    ),
                    child: Text(
                      '${bag.count}',
                      semanticsLabel: '${bag.count} in bag',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        color: surface,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

// ---------------------------------------------------------------- Product

class ProductScreen extends StatefulWidget {
  /// Where the hoodie hangs on the rack.
  final int index;
  final Shade initialShade;
  final Bag bag;
  final ValueChanged<Shade>? onShadeChanged;
  const ProductScreen({
    super.key,
    required this.index,
    required this.initialShade,
    required this.bag,
    this.onShadeChanged,
  });
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late Shade shade = widget.initialShade;
  Hoodie get hoodie => hoodies[widget.index];
  List<({String label, Photo photo})> get views => shade.views;
  ({String label, Photo photo}) get currentView =>
      views[viewIndex.clamp(0, views.length - 1)];
  Photo get photo => currentView.photo;
  bool get canTurn => views.length > 1;
  final _sizesKey = GlobalKey();
  String? size;
  double drag = 0;
  int viewIndex = 0;
  bool added = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final view in views) {
      precacheImage(AssetImage(view.photo.asset), context);
    }
  }

  void _turn() => setState(() => viewIndex = (viewIndex + 1) % views.length);

  void _pickShade(Shade picked) {
    setState(() {
      shade = picked;
      viewIndex = viewIndex.clamp(0, picked.views.length - 1);
      added = false;
    });
    for (final view in picked.views) {
      precacheImage(AssetImage(view.photo.asset), context);
    }
    widget.onShadeChanged?.call(picked);
  }

  void _addToBag() {
    widget.bag.add(hoodie, shade, size!);
    setState(() => added = true);
  }

  static const _wideAt = 760.0;
  static const _detailsWidth = 440.0;

  static const _rail =
      Positioned(top: railTop, left: 0, right: 0, child: Rail());

  /// On short screens the sizes can be below the fold.
  void _showSizes() => Scrollable.ensureVisible(
        _sizesKey.currentContext!,
        alignment: 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );

  Widget _garment() => Stack(
        children: [
          Positioned.fill(
            top: railTop - GarmentImage.hangInset,
            left: 24,
            right: 24,
            bottom: 12,
            child: Semantics(
              label: '${hoodie.name} in ${shade.name}, '
                  '${currentView.label.toLowerCase()} view.'
                  '${canTurn ? ' Tap to turn.' : ''}',
              button: canTurn,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => setState(
                  () => drag = (drag + d.delta.dx / 180).clamp(-.4, .4),
                ),
                onHorizontalDragEnd: (_) => setState(() {
                  if (canTurn && drag.abs() > .18) {
                    viewIndex = (viewIndex + 1) % views.length;
                  }
                  drag = 0;
                }),
                onTap: canTurn ? _turn : null,
                child: AnimatedRotation(
                  turns: -drag * .07,
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.topCenter,
                  child: GarmentHero(
                    shade: shade,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      layoutBuilder: (current, previous) => Stack(
                        fit: StackFit.expand,
                        children: [...previous, if (current != null) current],
                      ),
                      child: GarmentImage(
                        key: ValueKey(photo.asset),
                        photo: photo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  Widget _sizePicker() => Dock(
        key: _sizesKey,
        child: Row(
          children: [
            for (final s in sizes)
              Expanded(
                child: DockOption(
                  label: s,
                  selected: s == size,
                  strong: true,
                  height: 46,
                  onTap: () => setState(() {
                    size = s;
                    added = false;
                  }),
                ),
              ),
          ],
        ),
      );

  Widget _details() => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    hoodie.name,
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.05,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '\$${hoodie.price}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hoodie.about,
              style: const TextStyle(fontSize: 16, height: 1.35),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (hoodie.shades.length > 1) ...[
                  SwatchRow(
                    shades: hoodie.shades,
                    selected: shade,
                    onSelected: _pickShade,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    shade.name,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sizePicker(),
          ],
        ),
      );

  Widget _action() => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        child: SizedBox(
          width: double.infinity,
          child: added
              ? FilledButton(
                  onPressed: () => showBagSheet(context, widget.bag),
                  style: primaryButton.copyWith(
                    backgroundColor: _hover(surface, ink),
                    foregroundColor: _hover(ink, surface),
                  ),
                  child: const Row(
                    children: [
                      GlyphIcon(Glyph.check),
                      SizedBox(width: 8),
                      Expanded(child: Text('Added to bag')),
                      Text(
                        'View bag',
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
                    ],
                  ),
                )
              : FilledButton(
                  onPressed: size == null ? _showSizes : _addToBag,
                  style: size == null ? lineButton : primaryButton,
                  child: size == null
                      ? const Text('Choose a size')
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlyphIcon(Glyph.bag, size: 20),
                            SizedBox(width: 9),
                            Text('Add to bag'),
                          ],
                        ),
                ),
        ),
      );

  Widget _viewToggles() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Dock(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, view) in views.indexed)
                DockOption(
                  label: view.label,
                  selected: viewIndex == i,
                  onTap: () => setState(() => viewIndex = i),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: shade.cool),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
        builder: (context, cool, child) {
          final page = widget.index.toDouble();
          final width = MediaQuery.sizeOf(context).width;
          return Scaffold(
            backgroundColor: haze,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // The sun sits behind the hoodie in either layout.
                width >= _wideAt
                    ? glassAt(
                        page,
                        cool,
                        sun: Offset((width - _detailsWidth) / 2 / width, .5),
                      )
                    : glassAt(page, cool),
                child!,
              ],
            ),
          );
        },
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    RoundButton(
                      glyph: Glyph.back,
                      tooltip: 'Back to rack',
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    BagButton(bag: widget.bag),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, box) => box.maxWidth >= _wideAt
                      ? Stack(children: [_rail, _wide()])
                      : _narrow(box.maxHeight),
                ),
              ),
            ],
          ),
        ),
      );

  /// The hoodie takes whatever the details leave. On short screens the details
  /// scroll while the bag button stays in reach.
  Widget _narrow(double height) => Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: math.max(250, height - (canTurn ? 364 : 292)),
                    child: Stack(children: [_rail, _garment()]),
                  ),
                  if (canTurn) _viewToggles(),
                  _details(),
                ],
              ),
            ),
          ),
          _action(),
        ],
      );

  Widget _wide() => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(child: _garment()),
                if (canTurn) _viewToggles(),
                const SizedBox(height: 16),
              ],
            ),
          ),
          SizedBox(
            width: _detailsWidth,
            child: Center(
              child: SingleChildScrollView(
                child: Column(children: [_details(), _action()]),
              ),
            ),
          ),
        ],
      );
}

// ---------------------------------------------------------------- Bag

void showBagSheet(BuildContext context, Bag bag) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: 560,
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => BagSheet(bag: bag),
    );

class BagSheet extends StatelessWidget {
  final Bag bag;
  const BagSheet({super.key, required this.bag});

  Widget _step(Glyph glyph, String tooltip, VoidCallback onPressed) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          foregroundColor: ink,
          fixedSize: const Size(42, 44),
          minimumSize: const Size(42, 44),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: GlyphIcon(glyph, size: 18),
      );

  Widget _row(BagItem item) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Container(
              width: 76,
              height: 84,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: haze,
                borderRadius: BorderRadius.circular(17),
              ),
              child: GarmentImage(photo: item.shade.front, hung: false),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.hoodie.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.shade.name}, size ${item.size}',
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '\$${item.total}',
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: const ShapeDecoration(
                color: mist,
                shape: StadiumBorder(),
              ),
              child: Row(
                children: [
                  _step(
                    item.quantity == 1 ? Glyph.trash : Glyph.minus,
                    item.quantity == 1 ? 'Remove' : 'One less',
                    () => bag.removeOne(item),
                  ),
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${item.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  _step(
                    Glyph.plus,
                    'One more',
                    () => bag.add(item.hoodie, item.shade, item.size),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListenableBuilder(
          listenable: bag,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your bag',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -1.3,
                        ),
                      ),
                    ),
                    RoundButton(
                      glyph: Glyph.close,
                      tooltip: 'Close bag',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (bag.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(right: 4, bottom: 16),
                    child: Text(
                      'Nothing here yet. Pick a hoodie from the rack and '
                      'choose a size to add it.',
                      style: TextStyle(fontSize: 16, height: 1.4),
                    ),
                  )
                else ...[
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: bag.items.map(_row).toList(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, right: 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child:
                              Text('Subtotal', style: TextStyle(fontSize: 18)),
                        ),
                        Text(
                          '\$${bag.subtotal}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'This is a demo shop, so checkout is not available.',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}
