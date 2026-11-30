import 'dart:ui';

class Fx {
  const Fx(this.id, this.name, this.ff, this.m);
  final String id, name, ff;
  final List<double> m;
  ColorFilter get cf => ColorFilter.matrix(m);
}

const fxList = <Fx>[
  Fx('none', 'কোনোটি নয়', '', <double>[1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]),
  Fx('bright', 'উজ্জ্বল', 'eq=brightness=0.05:saturation=1.25:contrast=1.05',
      <double>[1.15, 0, 0, 0, 12, 0, 1.15, 0, 0, 12, 0, 0, 1.15, 0, 12, 0, 0, 0, 1, 0]),
  Fx('cine', 'সিনেমাটিক', 'eq=contrast=1.15:saturation=0.8:gamma=0.95',
      <double>[1.1, 0, 0, 0, -12, 0, 1.05, 0, 0, -8, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]),
  Fx('bw', 'সাদা-কালো', 'hue=s=0,eq=contrast=1.1',
      <double>[.33, .59, .11, 0, 0, .33, .59, .11, 0, 0, .33, .59, .11, 0, 0, 0, 0, 0, 1, 0]),
  Fx('vint', 'ভিনটেজ', 'colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131:0,eq=contrast=0.95',
      <double>[.393, .769, .189, 0, 0, .349, .686, .168, 0, 0, .272, .534, .131, 0, 0, 0, 0, 0, 1, 0]),
  Fx('cool', 'ঠান্ডা', 'colorbalance=rs=-0.1:bs=0.15,eq=saturation=0.95',
      <double>[.9, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1.15, 0, 10, 0, 0, 0, 1, 0]),
];

Fx fxOf(String id) => fxList.firstWhere((f) => f.id == id, orElse: () => fxList.first);

List<double> adjustMatrix(double b, double c, double s) {
  const lr = .2126, lg = .7152, lb = .0722;
  final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
  final t = 128 * (1 - c) + 255 * b;
  return <double>[
    c * (sr + s), c * sg, c * sb, 0, t,
    c * sr, c * (sg + s), c * sb, 0, t,
    c * sr, c * sg, c * (sb + s), 0, t,
    0, 0, 0, 1, 0,
  ];
}
