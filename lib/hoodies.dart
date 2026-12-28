import 'dart:ui';

/// A cut-out garment photo.
class Photo {
  final String asset;
  final Size size;

  /// Where the hook meets the hanger, in image pixels.
  final Offset collar;

  /// Half the width of a photographed hook to hide above the collar, if any.
  final double hookReach;

  const Photo(this.asset, this.size, this.collar, {this.hookReach = 0});
}

class Shade {
  final String name;

  /// The fabric itself, used for swatches.
  final Color fabric;

  /// How blue the sun behind it is. Warm fabrics would vanish against the
  /// orange one.
  final double cool;
  final Photo front;
  final Photo? side;
  final Photo? back;
  const Shade(
    this.name,
    this.fabric, {
    this.cool = 0,
    required this.front,
    this.side,
    this.back,
  });

  /// All available angles for this shade, in display order.
  List<({String label, Photo photo})> get views => [
        (label: 'Front', photo: front),
        if (side != null) (label: 'Side', photo: side!),
        if (back != null) (label: 'Back', photo: back!),
      ];
}

class Hoodie {
  final String name;
  final String type;
  final String about;
  final int price;
  final List<Shade> shades;
  const Hoodie({
    required this.name,
    required this.type,
    required this.about,
    required this.price,
    required this.shades,
  });
}

const _dir = 'assets/garments';

/// Everything on the rack, left to right.
const hoodies = [
  Hoodie(
    name: 'Drawstring',
    type: 'Minimal pocketless pullover',
    about: 'Clean brushed cotton pullover with flat cords and metal eyelets.',
    price: 64,
    shades: [
      Shade(
        'Heather chalk',
        Color(0xffe5e6ea),
        front: Photo(
          '$_dir/drawstring_front.webp',
          Size(801, 1260),
          Offset(401, 110),
        ),
        back: Photo(
          '$_dir/drawstring_back.webp',
          Size(801, 1260),
          Offset(400, 110),
        ),
      ),
    ],
  ),
  Hoodie(
    name: 'Heavyweight',
    type: 'Boxy pullover in thick fleece',
    about: 'Heavy 460 gsm cotton fleece, relaxed fit.',
    price: 79,
    shades: [
      Shade(
        'Cobalt',
        Color(0xff1f3f9a),
        front: Photo(
          '$_dir/cobalt_front.png',
          Size(499, 558),
          Offset(251, 57),
          hookReach: 38,
        ),
        side: Photo(
          '$_dir/cobalt_side.png',
          Size(318, 580),
          Offset(172, 54),
          hookReach: 38,
        ),
      ),
      Shade(
        'Charcoal',
        Color(0xff3a3a3a),
        front: Photo(
          '$_dir/charcoal_front.png',
          Size(489, 549),
          Offset(247, 57),
          hookReach: 38,
        ),
        side: Photo(
          '$_dir/charcoal_side.png',
          Size(310, 579),
          Offset(174, 54),
          hookReach: 38,
        ),
      ),
      Shade(
        'Oat',
        Color(0xffd5c9b6),
        front: Photo(
          '$_dir/oat_front.png',
          Size(489, 549),
          Offset(248, 57),
          hookReach: 38,
        ),
        side: Photo(
          '$_dir/oat_side.png',
          Size(310, 577),
          Offset(165, 54),
          hookReach: 38,
        ),
      ),
      Shade(
        'Burnt clay',
        Color(0xffb14a20),
        cool: 1,
        front: Photo(
          '$_dir/clay_front.png',
          Size(510, 571),
          Offset(262, 57),
          hookReach: 38,
        ),
        side: Photo(
          '$_dir/clay_side.png',
          Size(315, 578),
          Offset(163, 58),
          hookReach: 38,
        ),
      ),
    ],
  ),
  Hoodie(
    name: 'Full-Zip',
    type: 'Zip-up fleece with contrast hood',
    about:
        'Heavy full-zip hoodie with amber hood, metal zip and split pockets.',
    price: 92,
    shades: [
      Shade(
        'Graphite & amber',
        Color(0xff363a42),
        cool: 1,
        front: Photo(
          '$_dir/zip_front.webp',
          Size(1015, 1230),
          Offset(508, 112),
        ),
        back: Photo(
          '$_dir/zip_back.webp',
          Size(1015, 1230),
          Offset(508, 112),
        ),
      ),
    ],
  ),
  Hoodie(
    name: 'Raglan',
    type: 'Two-tone fleece with pocket',
    about: 'Raglan-sleeve fleece pullover with cream hood and kangaroo pocket.',
    price: 74,
    shades: [
      Shade(
        'Pine & cream',
        Color(0xff2f6c56),
        front: Photo(
          '$_dir/raglan_front.webp',
          Size(952, 1230),
          Offset(476, 112),
        ),
        back: Photo(
          '$_dir/raglan_back.webp',
          Size(952, 1230),
          Offset(476, 112),
        ),
      ),
    ],
  ),
];
