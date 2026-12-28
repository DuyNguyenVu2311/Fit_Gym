import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'fit_art.dart';
import 'fit_tokens.dart';
import 'fit_widgets.dart';

const _sky = FitColors.volt;
const _pale = FitColors.accentSoft;
const _white = FitColors.onDark;
const _steel = FitColors.onDarkMuted;
const _night = FitColors.darkInput;
const _ink = FitColors.t1;

/// Small up-and-down knock when something lands, [y] pixels deep.
double _jolt(double t, double at, double y) => artKeys(
  artStep(t, at, 0.26, Curves.easeOut),
  [(0, 0), (0.33, y), (0.67, -y * 0.4), (1, 0)],
);

// ---------- Dải đầu trang (374×176) ----------

/// Tập luyện: the bar slides in, four plates lock on one by one, the bar is lifted.
void trainHero(Canvas c, double t, double _) {
  const plates = [
    (246.0, 124.0, _sky),
    (228.0, 108.0, Color(0xFF93C5FD)),
    (211.0, 84.0, _pale),
    (196.0, 58.0, _white),
  ];
  final enter = artKeys(artStep(t, 0.2, 0.42), [(0, 260), (0.8, -10), (1, 0)]);
  var y = artKeys(artStep(t, 1.22, 0.62, Curves.easeInOut), [
    (0, 0),
    (0.25, 8),
    (0.65, -14),
    (1, 0),
  ]);
  for (var i = 0; i < 4; i++) {
    y += _jolt(t, 0.8 + i * 0.1, 3.0 + i);
  }
  artAt(c, const Offset(280, 86), shift: Offset(enter, y), turn: -9, () {
    artRect(c, 168, 80, 260, 11, 5, _steel);
    artRect(c, 264, 66, 9, 39, 3, _white);
    for (final (i, (x, h, color)) in plates.indexed) {
      final p = artStep(t, 0.56 + i * 0.1, 0.26, ArtCurve.fall);
      artAt(
        c,
        Offset(x, 86),
        shift: Offset(-230 * (1 - p), 0),
        opacity: (p * 5).clamp(0, 1),
        () => artRect(c, x, 85.5 - h / 2, 14, h, 4, color),
      );
    }
  });
}

/// Tiến bộ: a heartbeat runs across the band and climbs into a progress line.
void pulseHero(Canvas c, double t, double _) {
  final beat = artKeys(artStep(t, 1.25, 0.36, Curves.linear), [
    (0, 8),
    (0.5, 14),
    (1, 8),
  ]);
  artTrace(
    c,
    // Starts off the board, so a wide window has no gap on the left. The beat stays
    // right of the subtitle, also on a 360 px phone.
    svgPath(
      'M-400 120H174l9-14 12 40 16-92 15 80 10-14H252l20-22 18 8 30-44 18 8L366 22',
    ),
    artStep(t, 0.05, 1.2, Curves.decelerate),
    artStroke(_sky, 4),
    onTip: (tip) => c.drawCircle(tip, beat, artFill(_white)),
  );
}

/// Dinh dưỡng: the plate rolls in, four foods drop onto it one after another.
void foodHero(Canvas c, double t, double _) {
  const hub = Offset(284, 78);
  final roll = 1 - artStep(t, 0.18, 0.56);
  var knock = 0.0;
  for (var i = 0; i < 4; i++) {
    knock += _jolt(t, 0.9 + i * 0.12, 3);
  }
  artAt(c, hub, shift: Offset(200 * roll, knock), turn: 300 * roll, () {
    c
      ..drawCircle(hub, 70, artFill(_sky))
      ..drawCircle(hub, 70, artStroke(_ink, 2));
    for (var i = 0; i < 6; i++) {
      artAt(c, hub, turn: i * 60.0, () => artRect(c, 279, 12, 10, 4, 2, _ink));
    }
    c.drawCircle(hub, 55, artFill(_white));
  });
  for (final (i, at) in _foodSpots.indexed) {
    final p = artStep(t, 0.6 + i * 0.12, 0.32, ArtCurve.fall);
    final squash = artKeys(
      artStep(t, 0.92 + i * 0.12, 0.24, Curves.easeOut),
      const [(0, 0), (0.5, 0.14), (1, 0)],
    );
    artAt(
      c,
      at,
      shift: Offset(0, -120 * (1 - p)),
      turn: (i.isOdd ? 40 : -40) * (1 - p),
      scaleX: 1.5 - 0.5 * p + squash,
      scaleY: 1.5 - 0.5 * p - squash,
      opacity: (p * 4).clamp(0, 1),
      () => _food(c, i, at.dx, at.dy),
    );
  }
}

// ---------- Hôm nay (334×148) ----------

/// Cổng vào phòng: the turnstile steps once, then the tick draws itself.
/// Drawn on a 216×216 board, without a background.
void gateScene(Canvas c, double t, double _) {
  const o = Offset(108, 108);
  final leave = artStep(t, 0.74, 0.16, Curves.easeIn);
  final arms = artKeys(artStep(t, 0.08, 0.62, Curves.easeInOut), [
    (0, -20),
    (0.2, -34),
    (0.8, 126),
    (1, 120),
  ]);
  final show = artStep(t, 0, 0.22);
  artAt(
    c,
    o,
    opacity: show * (1 - leave),
    scaleX: 0.7 + 0.3 * show,
    scaleY: 0.7 + 0.3 * show,
    () {
      artAt(c, o, turn: arms, () {
        for (final turn in const [0.0, 120.0, 240.0]) {
          artAt(c, o, turn: turn, () => artRect(c, 101, 22, 14, 86, 7, _white));
        }
      });
      c.drawCircle(o, 22, artFill(_ink));
    },
  );
  final done = artStep(t, 0.82, 0.46);
  if (done <= 0) return;
  final size = 0.2 + 0.8 * done;
  artAt(c, o, opacity: done, scaleX: size, scaleY: size, () {
    c.drawCircle(o, 62, artFill(_white));
    artTrace(
      c,
      svgPath('M78 110l22 22L140 86'),
      artStep(t, 1, 0.3, Curves.easeOut),
      artStroke(FitColors.positive, 12),
    );
  });
}

/// Khuôn mặt: four corners close in on the face, then the scan line passes.
void faceScene(Canvas c, double t, double _) {
  c.drawPath(
    svgPath(
      'M167 32c21 0 33 15 33 36 0 24-15 46-33 46s-33-22-33-46c0-21 12-36 33-36z',
    ),
    artFill(_night),
  );
  c.drawCircle(const Offset(154, 68), 3.5, artFill(_steel));
  c.drawCircle(const Offset(180, 68), 3.5, artFill(_steel));
  c.drawPath(svgPath('M156 92c7 5 15 5 22 0'), artStroke(_steel, 3));
  final p = artStep(t, 0.24, 0.46);
  for (final (d, dx, dy) in const [
    ('M116 40V22h18', -46.0, -26.0),
    ('M200 22h18v18', 46.0, -26.0),
    ('M218 108v18h-18', 46.0, 26.0),
    ('M134 126h-18v-18', -46.0, 26.0),
  ]) {
    artAt(
      c,
      Offset.zero,
      shift: Offset(dx, dy) * (1 - p),
      opacity: p,
      () => c.drawPath(svgPath(d), artStroke(_sky, 4)),
    );
  }
  final scan = artStep(t, 0.6, 1.2, Curves.easeInOut);
  artAt(
    c,
    Offset.zero,
    shift: Offset(0, artKeys(scan, [(0, -46), (0.55, 48), (1, 0)])),
    opacity: (scan * 10).clamp(0, 1),
    () => artRect(c, 112, 72, 110, 3, 1.5, Colors.white),
  );
}

/// Lịch sử: the clock runs backwards to the earlier visits.
void clockScene(Canvas c, double t, double _) {
  const o = Offset(167, 74);
  c.drawCircle(o, 50, artFill(_night));
  c.drawCircle(o, 50, artStroke(_sky, 5));
  for (var i = 0; i < 12; i++) {
    artAt(
      c,
      o,
      turn: i * 30,
      () => artRect(c, 165.5, 31, 3, i % 3 == 0 ? 10 : 5, 1.5, _steel),
    );
  }
  final p = artStep(t, 0.2, 1.05, const Cubic(0.3, 0, 0.1, 1));
  artAt(
    c,
    o,
    turn: 176 + 90 * (1 - p),
    () => artRect(c, 164.5, 50, 5, 26, 2.5, _white),
  );
  artAt(
    c,
    o,
    turn: 312 + 1080 * (1 - p),
    () => artRect(c, 165.5, 38, 3, 38, 1.5, _sky),
  );
  c.drawCircle(o, 5, artFill(_white));
}

/// Gia hạn: a tear-off calendar. The value counts months (year × 12 + month − 1),
/// so moving it flips one leaf per month until [day] of the new end month.
FitArtScene calendarScene(int day) => (c, t, v) {
  final month = v.floor(), turn = v - month;
  final shown = turn < 0.4 ? month : month + 1;
  final fold = turn < 0.4
      ? artKeys(turn / 0.4, [(0, 1), (1, 0.02)])
      : artKeys((turn - 0.4) / 0.6, [(0, 0.02), (0.7, 1.05), (1, 1)]);
  artRect(c, 117, 26, 100, 100, 14, _white);
  artAt(c, const Offset(167, 30), scaleY: turn == 0 ? 1 : fold, () {
    artRect(c, 117, 26, 100, 100, 14, _white);
    c.drawPath(
      svgPath('M117 54V40a14 14 0 0 1 14 -14h72a14 14 0 0 1 14 14v14z'),
      artFill(_sky),
    );
    artText(
      c,
      'Tháng ${(turn == 0 ? month : shown) % 12 + 1}',
      167,
      46,
      size: 13,
      color: FitColors.darkBg,
      weight: FontWeight.w600,
    );
    artText(
      c,
      day.toString().padLeft(2, '0'),
      167,
      108,
      size: 50,
      color: _ink,
      number: true,
    );
  });
  c.drawPath(svgPath('M141 18v16M193 18v16'), artStroke(_steel, 6));
};

/// Check-in nghỉ ngơi: more hours slept, the moon sets and the sun climbs.
/// The value is hours slept; 4 or less is night, 10 or more full day.
void sleepScene(Canvas c, double t, double hours) {
  final p = ((hours - 4) / 6).clamp(0.0, 1.0);
  c.drawRect(
    const Rect.fromLTWH(-200, -20, 734, 188),
    artFill(_sky.withValues(alpha: p * 0.9)),
  );
  for (final (x, y, r) in const [
    (58.0, 34.0, 2.0),
    (112.0, 22.0, 1.5),
    (196.0, 30.0, 2.0),
    (300.0, 24.0, 1.5),
    (150.0, 56.0, 1.5),
  ]) {
    c.drawCircle(Offset(x, y), r, artFill(_pale.withValues(alpha: 1 - p)));
  }
  artAt(
    c,
    Offset.zero,
    shift: Offset(-46 * p, 64 * p),
    () => c.drawPath(
      svgPath('M108 40a26 26 0 1 0 24 38 22 22 0 0 1 -24 -38z'),
      artFill(_white),
    ),
  );
  artAt(c, Offset.zero, shift: Offset(0, 74 * (1 - p)), () {
    const sun = Offset(240, 60);
    c.drawCircle(sun, 24, artFill(FitColors.plateYellow));
    for (var i = 0; i < 8; i++) {
      artAt(
        c,
        sun,
        turn: i * 45,
        () => artRect(c, 237.5, 22, 5, 9, 2.5, FitColors.plateYellow),
      );
    }
  });
  c.drawRect(
    const Rect.fromLTWH(-200, 116, 734, 60),
    artFill(FitColors.accent),
  );
  c.drawPath(
    svgPath('M40 116v-14h16v14M278 116v-14h16v14M56 106h222v6H56z'),
    artFill(_white),
  );
}

// ---------- Tập luyện ----------

/// Đề xuất kế hoạch mới: the seven day slots; the exercise cards are dealt on top.
void weekScene(Canvas c, double t, double _) {
  for (var day = 0; day < 7; day++) {
    artRect(c, 21.0 + day * 42, 112, 36, 24, 7, _night);
    artText(
      c,
      fitWeekdayShort(day + 1),
      39.0 + day * 42,
      128,
      size: 12,
      color: _steel,
    );
  }
}

/// The bar of a session: one pair of plates per saved set, coloured by exercise.
/// [shown] may be half-way, then the last pair is still sliding on or off.
void _barbell(Canvas c, List<int> plates, double shown, int room, double y) {
  const colors = [_sky, Color(0xFF93C5FD), _pale, FitColors.onDarkFaint];
  const heights = [88.0, 74.0, 60.0, 46.0];
  artRect(c, 8, y - 3, 342, 6, 3, _steel);
  artRect(c, 127, y - 10, 4, 20, 1.5, _white);
  artRect(c, 227, y - 10, 4, 20, 1.5, _white);
  final pitch = math.min(7.4, 118 / math.max(room, 1));
  for (var i = 0; i < plates.length && i < shown; i++) {
    final p = (shown - i).clamp(0.0, 1.0);
    final kind = plates[i] % 4;
    for (final (x, side) in [
      (129 - pitch * (i + 1), -1),
      (230 + pitch * i, 1),
    ]) {
      artAt(
        c,
        Offset.zero,
        shift: Offset(70.0 * side * (1 - p), 0),
        opacity: (p * 3).clamp(0, 1),
        () => artRect(
          c,
          x,
          y - heights[kind] / 2,
          pitch * 0.81,
          heights[kind],
          2,
          colors[kind],
        ),
      );
    }
  }
}

/// Xong một hiệp, on a 358×104 board. The value counts pairs on the bar.
FitArtScene loadBarScene(List<int> plates, int room) =>
    (c, t, v) => artAt(
      c,
      Offset.zero,
      shift: Offset(0, _jolt(t, 0.34, 4)),
      () => _barbell(c, plates, v, room, 52),
    );

/// Kết thúc buổi tập, on a 358×160 board: the loaded bar dips, goes overhead, settles.
FitArtScene liftScene(List<int> plates) => (c, t, _) {
  final p = (t / 1.25).clamp(0.0, 1.0);
  final y = p < 0.32
      ? 34 * Curves.easeInOut.transform(p / 0.32)
      : p < 0.72
      ? 34 - 56 * const Cubic(0.3, 0, 0.2, 1).transform((p - 0.32) / 0.4)
      : 22 * Curves.easeInOut.transform((p - 0.72) / 0.28) - 22;
  _barbell(c, plates, plates.length.toDouble(), plates.length, 84 + y);
};

// ---------- Tiến bộ (334×148) ----------

/// Ghi cân nặng: the needle swings and settles on the weight typed so far.
/// [last] is the middle of the dial, the value is the weight in kg.
FitArtScene scaleScene(double last) => (c, t, kg) {
  const hub = Offset(167, 92);
  final rest = ((kg - last) * 9).clamp(-80.0, 80.0);
  artRect(c, 87, 18, 160, 116, 22, _white);
  c.drawPath(svgPath('M117 92a50 50 0 0 1 100 0z'), artFill(_night));
  for (var i = 0; i < 9; i++) {
    artAt(
      c,
      hub,
      turn: -80.0 + i * 20,
      () => artRect(c, 166, 46, 2, i % 4 == 0 ? 11 : 6, 0, _steel),
    );
  }
  artAt(
    c,
    hub,
    turn: artKeys(artStep(t, 0.3, 1.1, Curves.easeInOut), [
      (0, -110),
      (0.42, rest + 26),
      (0.66, rest - 13),
      (0.85, rest + 5),
      (1, rest),
    ]),
    () => c.drawPath(svgPath('M165 92l2-40 2 40z'), artFill(_sky)),
  );
  c.drawCircle(hub, 6, artFill(_sky));
  artRect(c, 104, 106, 44, 16, 8, const Color(0xFFCBD5E1));
  artRect(c, 186, 106, 44, 16, 8, const Color(0xFFCBD5E1));
};

/// Mục tiêu mỗi tuần: the pin slides to the chosen plate and that many plates lift.
/// The value is the number of sessions, 1 to 7.
void targetScene(Canvas c, double t, double days) {
  const gold = FitColors.plateYellow;
  final up = artKeys(artStep(t, 0.3, 0.75, Curves.easeInOut), [
    (0, 0),
    (0.45, -15),
    (0.65, -15),
    (1, 0),
  ]);
  c.drawPath(svgPath('M116 4v140M218 4v140'), artStroke(_steel, 5));
  c.drawPath(svgPath('M167 4v30'), artStroke(_white, 4));
  for (var i = 0; i < 7; i++) {
    final on = i < days - 0.5;
    final y = 34.0 + i * 15 + (on ? up : 0.0);
    artRect(c, 124, y, 86, 12, 3, on ? _sky : FitColors.t2);
    c.drawCircle(Offset(167, y + 6), 2.5, artFill(_ink));
  }
  final y = 40 + 15 * (math.max(days, 1.0) - 1);
  c.drawLine(Offset(172, y), Offset(242, y), artStroke(gold, 5));
  c.drawCircle(Offset(247, y), 8, artFill(gold));
}

/// Kỷ lục cá nhân: the medal drops in on its ribbon and swings to rest.
void medalScene(Canvas c, double t, double _) {
  final p = artStep(t, 0.25, 1.35, Curves.easeInOut);
  artAt(
    c,
    const Offset(167, -40),
    shift: Offset(0, artKeys(p, [(0, -170), (0.35, 0)])),
    turn: artKeys(p, [(0, 26), (0.35, -17), (0.58, 11), (0.8, -5), (1, 0)]),
    () {
      c
        ..drawPath(
          svgPath('M143 -6l16 52h16l16-52h-14l-10 34-10-34z'),
          artFill(FitColors.accent),
        )
        ..drawPath(
          svgPath('M143 -6h14l10 34-6 18z'),
          artFill(const Color(0xFF93C5FD)),
        )
        ..drawCircle(const Offset(167, 86), 42, artFill(FitColors.plateYellow))
        ..drawCircle(const Offset(167, 86), 33, artStroke(_ink, 2));
      artRect(c, 143, 83, 48, 6, 2, _ink);
      for (final (x, y, w, h) in const [
        (148.0, 70.0, 7.0, 32.0),
        (179.0, 70.0, 7.0, 32.0),
        (141.0, 76.0, 5.0, 20.0),
        (188.0, 76.0, 5.0, 20.0),
      ]) {
        artRect(c, x, y, w, h, 2, _ink);
      }
    },
  );
}

// ---------- Dinh dưỡng (334×148) ----------

/// Which food picture stands for a food, by its category in the food table. Eggs
/// share theirs with milk and beans, so only the name tells them apart.
int foodKind(String? category, String name) => switch (category) {
  'TinhBot' => 0,
  'TrungSuaDau' when name.startsWith('Trứng') => 1,
  'RauCu' => 2,
  'ThitCa' => 3,
  _ => 4,
};

/// Middle of each food in the mock-up's own coordinates.
const _foodSpots = [
  Offset(262, 63),
  Offset(306, 60),
  Offset(260, 94),
  Offset(303, 105),
];

/// Rice, egg, greens, meat; anything else is a grocery bag. Centred on ([x], [y]).
void _food(Canvas c, int kind, double x, double y, [double scale = 1]) {
  final from = kind < 4 ? _foodSpots[kind] : Offset.zero;
  c
    ..save()
    ..translate(x, y)
    ..scale(scale)
    ..translate(-from.dx, -from.dy);
  switch (kind) {
    case 0:
      c
        ..drawPath(
          svgPath('M243 62c2-20 26-27 38-14 6 7 3 22-8 27-13 6-31 3-30-13z'),
          artFill(_pale),
        )
        ..drawPath(
          svgPath('M252 58l5 2M263 50l4 3M271 60l5-1M259 67l5 1M268 69l3-3'),
          artStroke(const Color(0xFF93C5FD), 2.5),
        );
    case 1:
      final white = svgPath(
        'M291 45c10-8 28-2 32 11 3 10-6 17-16 16-12-1-26-18-16-27z',
      );
      c
        ..drawPath(white, artFill(Colors.white))
        ..drawPath(white, artStroke(const Color(0xFFCBD5E1), 1.5))
        ..drawCircle(
          const Offset(306, 58),
          7.5,
          artFill(FitColors.plateYellow),
        );
    case 2:
      const green = Color(0xFF16A34A);
      c
        ..drawPath(
          svgPath('M262 104l9-10 5 5-9 10z'),
          artFill(const Color(0xFF86C99B)),
        )
        ..drawCircle(const Offset(255, 96), 9, artFill(green))
        ..drawCircle(const Offset(266, 88), 9, artFill(green))
        ..drawCircle(const Offset(253, 84), 7, artFill(green));
    case 3:
      c
        ..drawPath(
          svgPath('M284 92c12-10 34-12 38-3 3 8-10 24-25 25-13 1-22-14-13-22z'),
          artFill(const Color(0xFFC79A6B)),
        )
        ..drawPath(
          svgPath('M294 92l5 16M304 88l5 17M313 87l3 11'),
          artStroke(const Color(0xFF8A6238), 2.5),
        );
    default:
      artRect(c, -12, -15, 24, 32, 4, const Color(0xFF93C5FD));
      artRect(c, -12, -4, 24, 9, 0, FitColors.accent);
      c.drawPath(svgPath('M-9 -15l4 -5h10l4 5'), artStroke(_white, 2));
  }
  c.restore();
}

/// One food alone on a 44×40 board, for a row of the ingredient list.
FitArtScene foodIcon(int kind) =>
    (c, _, _) => _food(c, kind, 22, 20, 0.8);

void _plate(Canvas c, double x, double y, double r) => c
  ..drawCircle(Offset(x, y), r, artFill(_sky))
  ..drawCircle(Offset(x, y), r * 0.79, artFill(_white));

/// Đổi món: two plates trade places when the sheet opens, and again as the value
/// goes from 0 to 1 when a dish is picked. One passes in front, one behind.
void swapScene(Canvas c, double t, double picked) {
  final enter = 1 - artStep(t, 0.3, 0.62, Curves.easeInOut);
  final p = picked > 0 ? picked : enter;
  final front = picked > 0 ? 1 : 0;
  final half = 1 - (2 * p - 1).abs();
  for (final i in [1 - front, front]) {
    final ahead = i == front;
    final x = i == 0 ? 110.0 : 236.0;
    final scale = 1 + (ahead ? 0.12 : -0.2) * half;
    artAt(
      c,
      Offset(x, 74),
      shift: Offset((i == 0 ? 126 : -126) * p, (ahead ? 26 : -26) * half),
      scaleX: scale,
      scaleY: scale,
      () {
        _plate(c, x, 74, 44);
        if (i == 0) {
          _food(c, 0, 100, 66, 0.8);
          _food(c, 2, 122, 84, 0.8);
        } else {
          _food(c, 1, 226, 64, 0.8);
          _food(c, 3, 246, 86, 0.8);
        }
      },
    );
  }
}

/// How many bought foods the cart shows at once.
const cartSpots = 8;

/// Đi chợ tuần: the cart rolls in; [bought] maps a spot in the cart to its food.
/// [dropped] is the spot just filled, [taken] the food just lifted out of a spot.
/// The cart only rolls in while [arriving].
FitArtScene cartScene(
  Map<int, int> bought, {
  int? dropped,
  (int spot, int food)? taken,
  bool arriving = false,
}) => (c, t, _) {
  const spots = [
    Offset(152, 80),
    Offset(206, 76),
    Offset(178, 66),
    Offset(186, 90),
    Offset(160, 58),
    Offset(203, 56),
    Offset(181, 44),
    Offset(150, 95),
  ];
  final enter = arriving ? artStep(t, 0.2, 0.8) : 1.0;
  final knock = dropped == null ? 0.0 : _jolt(t, 0.32, 4);
  void food(int spot, int kind, {double lift = 0, double opacity = 1}) {
    final Offset(:dx, :dy) = spots[spot];
    artAt(
      c,
      Offset(dx, dy),
      shift: Offset(0, -lift),
      opacity: opacity,
      () => _food(c, kind, dx, dy, 0.82),
    );
  }

  artAt(
    c,
    Offset.zero,
    shift: Offset(artKeys(enter, const [(0, -260), (0.8, 8), (1, 0)]), knock),
    () {
      for (final MapEntry(:key, :value) in bought.entries) {
        final p = key == dropped ? artStep(t, 0, 0.32, ArtCurve.fall) : 1.0;
        food(key, value, lift: 90 * (1 - p), opacity: (p * 4).clamp(0, 1));
      }
      if (taken case (final spot, final kind)?) {
        final p = artStep(t, 0, 0.22, Curves.easeIn);
        food(spot, kind, lift: 60 * p, opacity: 1 - p);
      }
      c.drawPath(svgPath('M92 26h20l22 78h92l18-56H120'), artStroke(_white, 6));
      for (final x in const [146.0, 214.0]) {
        artAt(c, Offset(x, 124), turn: -900 * (1 - enter), () {
          c
            ..drawCircle(Offset(x, 124), 10, artFill(_sky))
            ..drawLine(Offset(x, 117), Offset(x, 131), artStroke(_ink, 2.5));
        });
      }
    },
  );
};

/// A name of more than 11 letters, cut in two at the space nearest its middle.
List<String> _twoLines(String name) {
  if (name.length <= 11 || !name.contains(' ')) return [name];
  final gaps = [
    for (var i = 0; i < name.length; i++)
      if (name[i] == ' ') i,
  ]..sort((a, b) => (a * 2 - name.length).abs() - (b * 2 - name.length).abs());
  return [name.substring(0, gaps.first), name.substring(gaps.first + 1)];
}

/// Giá thực phẩm: a hanging price tag swings to rest; it turns over once as the
/// value goes from 0 to 1 (price saved).
FitArtScene tagScene(String name, String price, int food) => (c, t, saved) {
  final lines = _twoLines(name.split(RegExp(r'[,(]')).first.trim());
  const nail = Offset(167, -20);
  final p = artStep(t, 0.25, 1.2, Curves.easeInOut);
  artAt(
    c,
    nail,
    shift: Offset(0, artKeys(p, const [(0, -150), (0.4, 0)])),
    turn: artKeys(p, const [
      (0, -16),
      (0.4, 13),
      (0.64, -8),
      (0.84, 3),
      (1, 0),
    ]),
    () {
      c.drawPath(svgPath('M167 -20v26'), artStroke(_steel, 3));
      artAt(
        c,
        const Offset(167, 60),
        scaleX: artKeys(saved, const [
          (0, 1),
          (0.35, 0.02),
          (0.8, 1.04),
          (1, 1),
        ]),
        () {
          artAt(
            c,
            Offset.zero,
            shift: const Offset(-50, 0),
            scaleX: 1.3,
            () => c.drawPath(
              svgPath(
                'M167 6l30 22v96a10 10 0 0 1-10 10h-40a10 10 0 0 1-10-10V28z',
              ),
              artFill(_white),
            ),
          );
          c.drawCircle(const Offset(167, 24), 6, artFill(_ink));
          _food(c, food, 167, 54, 0.8);
          for (final (i, line) in lines.indexed) {
            artText(
              c,
              line,
              167,
              lines.length == 1 ? 92 : 82.0 + i * 13,
              size: lines.length == 1 ? 13 : 11.5,
              color: FitColors.t2,
              maxWidth: 72,
            );
          }
          artText(
            c,
            price,
            167,
            118,
            size: 25,
            color: _ink,
            number: true,
            maxWidth: 70,
          );
        },
      );
    },
  );
};

/// Hồ sơ dinh dưỡng: food against training. The value is the tilt in degrees,
/// positive when the member eats more than they burn.
void balanceScene(Canvas c, double t, double tilt) {
  final sink = 86 * math.sin(tilt * math.pi / 180);
  c.drawPath(svgPath('M167 34v96M137 134h60'), artStroke(_steel, 6));
  artAt(
    c,
    const Offset(167, 34),
    turn: -tilt,
    () => c.drawPath(svgPath('M81 34h172'), artStroke(_white, 6)),
  );
  c.drawCircle(const Offset(167, 34), 7, artFill(_sky));
  artAt(c, Offset.zero, shift: Offset(0, sink), () {
    c.drawPath(svgPath('M81 34L57 84h48z'), artStroke(FitColors.t3, 2));
    _food(c, 1, 70, 74, 0.62);
    _food(c, 3, 92, 75, 0.62);
    c.drawPath(svgPath('M51 84h60a30 16 0 0 1-60 0z'), artFill(_sky));
  });
  artAt(c, Offset.zero, shift: Offset(0, -sink), () {
    c.drawPath(svgPath('M253 34l-24 50h48z'), artStroke(FitColors.t3, 2));
    artRect(c, 236, 70, 34, 5, 0, _white);
    artRect(c, 236, 61, 7, 23, 2, _white);
    artRect(c, 263, 61, 7, 23, 2, _white);
    c.drawPath(svgPath('M223 84h60a30 16 0 0 1-60 0z'), artFill(_sky));
  });
}

/// Swings past the new value and back before it rests, for a balance or a needle.
class SwingCurve extends Curve {
  const SwingCurve();

  @override
  double transformInternal(double t) => artKeys(
    Curves.easeInOut.transform(t),
    const [(0, 0), (0.33, 1.35), (0.67, 0.88), (1, 1)],
  );
}

// ---------- Thư viện (334×148) ----------

/// Joints of the lifter seen from the side: standing at 0, bottom of the Squat at 1.
({Offset ankle, Offset knee, Offset hip, Offset shoulder, Offset head}) _joints(
  double p,
) {
  Offset at(double x0, double y0, double x1, double y1) =>
      Offset(x0 + (x1 - x0) * p, y0 + (y1 - y0) * p);
  return (
    ankle: const Offset(158, 130),
    knee: at(159, 98, 184, 102),
    hip: at(158, 66, 138, 99),
    shoulder: at(159, 28, 170, 62),
    head: at(162, 12, 178, 46),
  );
}

/// Knee angle of that figure, in degrees.
double squatKneeAngle(double p) {
  final (:ankle, :knee, :hip, shoulder: _, head: _) = _joints(p);
  final a = ankle - knee, b = hip - knee;
  final cos = (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
  return math.acos(cos.clamp(-1.0, 1.0)) * 180 / math.pi;
}

void _lifter(Canvas c, double p) {
  final (:ankle, :knee, :hip, :shoulder, :head) = _joints(p);
  final bones = Path()..addPolygon([ankle, knee, hip, shoulder], false);
  c
    ..drawPath(bones, artStroke(_white, 5))
    ..drawPath(svgPath('M150 132h26'), artStroke(_white, 5))
    ..drawCircle(head, 9, artFill(_white))
    ..drawCircle(shoulder + const Offset(-6, -2), 15, artStroke(_sky, 5));
  for (final joint in [knee, hip, shoulder]) {
    c.drawCircle(joint, 5, artFill(_sky));
  }
}

/// Kiểm tra tư thế bằng AI: one Squat, with the knee angle read off the drawing.
void poseScene(Canvas c, double t, double _) {
  final p =
      artStep(t, 0.35, 0.75, Curves.easeInOut) -
      artStep(t, 1.1, 0.75, Curves.easeInOut);
  _lifter(c, p);
  c.drawPath(svgPath('M60 134h214'), artStroke(_steel, 2));
  final angle = squatKneeAngle(p).round();
  artText(c, '$angle', 44, 104, size: 36, color: _sky, number: true);
  artText(c, 'độ gối', 44, 121, size: 12, color: _steel);
}

/// Lịch sử AI: a strip of film with one Squat runs past and stops.
void filmScene(Canvas c, double t, double _) {
  const frame = 132.0;
  final x = artKeys(artStep(t, 0.2, 1.3, const Cubic(0.3, 0, 0.2, 1)), const [
    (0, 300),
    (0.85, -150),
    (1, -138),
  ]);
  artAt(c, Offset.zero, shift: Offset(x, 0), () {
    for (final (i, p) in const [0.0, 0.3, 0.65, 1.0, 0.65, 0.3, 0.0].indexed) {
      artAt(
        c,
        Offset.zero,
        shift: Offset(i * frame - 100, 0),
        () => _lifter(c, p),
      );
      artRect(c, (i + 1) * frame - 2, 0, 2, 148, 0, _night);
    }
    for (var hole = 0.0; hole < 7 * frame; hole += 18) {
      artRect(c, hole, 4, 8, 8, 1, _steel);
      artRect(c, hole, 136, 8, 8, 1, _steel);
    }
  });
}

// ---------- Tôi (334×148) ----------

void _flake(Canvas c, Offset at, double scale, Color color, double turn) =>
    artAt(c, at, turn: turn, scaleX: scale, scaleY: scale, () {
      for (final spoke in const [0.0, 60.0, 120.0]) {
        artAt(
          c,
          at,
          shift: Offset.zero,
          turn: spoke,
          () => c.drawPath(
            svgPath('M0 -20V20M-6 -15L0 -9L6 -15M-6 15L0 9L6 15').shift(at),
            artStroke(color, 3),
          ),
        );
      }
    });

/// Bảo lưu: ice climbs over the package card. The value is the days asked for,
/// out of [most]; the flakes turn a sixth with every day.
FitArtScene freezeScene(String package, int daysLeft, int most) =>
    (c, t, days) {
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(77, 24, 180, 104),
        const Radius.circular(14),
      );
      final ice =
          svgPath(
            'M77 24l22 9 20 -7 26 10 22 -9 26 8 22 -10 22 9 20 -7v104H77z',
          ).transform(
            Matrix4.diagonal3Values(
              1,
              (days / most).clamp(0.0, 1.0),
              1,
            ).storage,
          );
      final cover = ice.shift(Offset(0, 128 - ice.getBounds().bottom));
      void label(Color small, Color big) {
        artText(c, package, 167, 52, size: 13, color: small, maxWidth: 156);
        artText(
          c,
          '$daysLeft ngày',
          167,
          90,
          size: 34,
          color: big,
          number: true,
          maxWidth: 156,
        );
      }

      c.drawRRect(card, artFill(_night));
      label(_steel, _white);
      // Light words sink in the ice, so the part it covers is drawn dark.
      c
        ..save()
        ..clipRRect(card)
        ..clipPath(cover)
        ..drawRRect(card, artFill(_pale));
      label(FitColors.t2, _ink);
      c.restore();
      const blue = Color(0xFF0284C7);
      for (final (i, (at, scale, color)) in const [
        (Offset(240, 58), 1.0, blue),
        (Offset(98, 40), 0.6, blue),
        (Offset(282, 36), 0.8, _white),
        (Offset(48, 104), 0.8, _white),
      ].indexed) {
        final p = artStep(t, 0.2 + i * 0.1, 0.9);
        artAt(
          c,
          Offset.zero,
          shift: Offset(0, -120 * (1 - p)),
          opacity: (p / 0.3).clamp(0, 1),
          () => _flake(c, at, scale, color, -200 * (1 - p) + 60 * days),
        );
      }
    };

/// Thanh toán: the receipt of the latest payment prints out in jerks.
FitArtScene receiptScene(String amount) => (c, t, _) {
  final y = artKeys(artStep(t, 0.3, 1, Curves.linear), const [
    (0, -126),
    (0.24, -84),
    (0.34, -80),
    (0.58, -40),
    (0.68, -36),
    (1, 0),
  ]);
  artAt(c, Offset.zero, shift: Offset(0, y), () {
    c
      ..drawPath(
        svgPath(
          'M117 20h100v116l-10 -7 -10 7 -10 -7 -10 7 -10 -7 -10 7 -10 -7 -10 7 '
          '-10 -7 -10 7z',
        ),
        artFill(_white),
      )
      ..drawPath(
        svgPath('M131 44h40M131 58h54M131 72h30'),
        artStroke(_steel, 4),
      );
    artText(
      c,
      amount,
      167,
      106,
      size: 22,
      color: _ink,
      number: true,
      maxWidth: 88,
    );
  });
  c.drawRect(const Rect.fromLTWH(-400, -200, 1134, 220), artFill(_ink));
  artRect(c, 97, 8, 140, 13, 6.5, _sky);
};

/// Mục tiêu tập: the target pops up ring by ring, then the arrow hits the middle.
void aimScene(Canvas c, double t, double _) {
  const middle = Offset(190, 76);
  for (final (i, (radius, color)) in const [
    (58.0, _white),
    (45.0, _sky),
    (31.0, _white),
    (17.0, FitColors.accent),
  ].indexed) {
    final size = artKeys(artStep(t, i * 0.05, 0.3), const [
      (0, 0),
      (0.7, 1.06),
      (1, 1),
    ]);
    c
      ..drawCircle(middle, radius * size, artFill(color))
      ..drawCircle(middle, radius * size, artStroke(_ink, 1.5));
  }
  final fly = artStep(t, 0.36, 0.24, Curves.easeIn);
  final shake = artStep(t, 0.6, 0.45, Curves.easeOut);
  if (fly == 0) return;
  artAt(
    c,
    middle,
    shift: Offset(-220, -80) * (1 - fly),
    turn: artKeys(shake, const [
      (0, 0),
      (0.25, 7),
      (0.5, -5),
      (0.75, 3),
      (1, 0),
    ]),
    () {
      const gold = Color(0xFFF2B200);
      c
        ..drawPath(svgPath('M190 76L80 36'), artStroke(gold, 5))
        ..drawPath(
          svgPath('M80 36l-20 -2 12 13zM92 40l-20 -2 12 13z'),
          artFill(gold),
        );
    },
  );
}

/// Chỉ số cơ thể: a line climbs the ruler beside the body, the number follows.
FitArtScene rulerScene(double heightCm) => (c, t, _) {
  final p = artStep(t, 0.1, 0.9, ArtCurve.move);
  for (var i = 0; i < 18; i++) {
    c.drawRect(
      Rect.fromLTWH(44, 14 + i * 11.0, i % 5 == 0 ? 16 : 8, 2),
      artFill(_steel),
    );
  }
  final y = 203 - 189 * p;
  c.drawLine(Offset(44, y), Offset(290, y), artStroke(_sky, 2));
  artText(
    c,
    fitKg(p == 1 ? heightCm : (heightCm * p).roundToDouble()),
    276,
    176,
    size: 36,
    color: _sky,
    number: true,
  );
  artText(c, 'cm', 276, 194, size: 12, color: _steel);
};

/// Hồ sơ tập luyện: every line of the form is written, then ticked.
void formScene(Canvas c, double t, double _) {
  artRect(c, 102, 14, 130, 150, 12, _white);
  artRect(c, 140, 6, 54, 18, 6, _sky);
  for (final (i, length) in const [72.0, 54.0, 66.0, 44.0].indexed) {
    final y = 46 + i * 26.0;
    c.drawCircle(Offset(124, y), 9, artFill(_pale));
    final line = artStep(t, 0.3 + i * 0.17, 0.3);
    if (line > 0) {
      c.drawLine(
        Offset(142, y),
        Offset(142 + length * line, y),
        artStroke(const Color(0xFFCBD5E1), 6),
      );
    }
    artTrace(
      c,
      svgPath('M119.5 ${y}l3 3.5 6 -7'),
      artStep(t, 0.48 + i * 0.17, 0.2),
      artStroke(FitColors.accent, 3),
    );
  }
}

/// Gói tập và hợp đồng: the page slides in and the pen signs it.
void contractScene(Canvas c, double t, double _) {
  final page = 1 - artStep(t, 0.12, 0.5);
  artAt(
    c,
    const Offset(167, 142),
    shift: Offset(0, 150 * page),
    turn: 8 * page,
    () {
      artRect(c, 112, 16, 110, 126, 8, _white);
      c.drawPath(
        svgPath('M128 36h48M128 52h78M128 66h78M128 80h56'),
        artStroke(const Color(0xFFCBD5E1), 5),
      );
    },
  );
  var pen = const Offset(132, 116);
  artTrace(
    c,
    svgPath(
      'M132 116c8 -22 18 -20 14 -4 -3 12 -10 8 -2 -2 8 -9 12 -4 12 4 6 -14 '
      '12 -12 14 -2 4 -6 10 -8 18 -4',
    ),
    artStep(t, 0.6, 0.9),
    artStroke(FitColors.accent, 3.5),
    onTip: (tip) => pen = tip,
  );
  if (t > 0.45) {
    artAt(c, Offset.zero, shift: pen, () {
      c
        ..drawPath(svgPath('M0 0l6 -16 28 -34 9 7 -28 34z'), artFill(_sky))
        ..drawPath(svgPath('M0 0l6 -16 9 7z'), artFill(FitColors.darkBg));
    });
  }
}

/// Size of the canvas [alarmIcon] is drawn on.
const alarmBoard = Size(132, 132);

/// Nhắc check-in: the clock rings, its hands go to the hour picked. The value is
/// the hour of the day; a clock that is switched off stays grey and quiet.
FitArtScene alarmIcon({required bool on}) => (c, t, hour) {
  final ring = on ? artStep(t, 0.3, 0.8, Curves.linear) : 1.0;
  final color = on ? FitColors.accent : FitColors.t3;
  c.translate(-101, -14);
  artAt(
    c,
    const Offset(167, 130),
    turn: artKeys(ring, [
      for (final (i, x) in const [0, 9, -9, 9, -9, 7, -5, 3, 0].indexed)
        (i / 8, x.toDouble()),
    ]),
    () {
      c
        ..drawPath(
          svgPath('M128 44a20 20 0 0 1 28 -22zM206 44a20 20 0 0 0 -28 -22z'),
          artFill(color),
        )
        ..drawPath(
          svgPath('M138 122l-10 14M196 122l10 14'),
          artStroke(FitColors.t2, 7),
        )
        ..drawCircle(const Offset(167, 80), 50, artFill(FitColors.card))
        ..drawCircle(const Offset(167, 80), 48, artStroke(FitColors.t2, 9));
      void hand(double turn, double length, double width, Color color) => artAt(
        c,
        const Offset(167, 80),
        turn: turn,
        () => c.drawLine(
          const Offset(167, 80),
          Offset(167, 80 - length),
          artStroke(color, width),
        ),
      );
      hand(hour * 30, 20, 10, FitColors.t1);
      hand(hour * 360, 31, 7, color);
    },
  );
};

/// Thông báo: the bell swings. At value 1 the number of unread notices drops off.
FitArtScene bellScene(int unread) => (c, t, read) {
  const swing = [0, 24, -20, 14, -9, 4, 0];
  double turn(double at, double size) => artKeys(
    artStep(t, at, 1.3, Curves.easeInOut),
    [for (final (i, x) in swing.indexed) (i / 6, x * size)],
  );
  c.drawPath(svgPath('M167 -4v22'), artStroke(_steel, 4));
  artAt(c, const Offset(167, 18), turn: turn(0.35, 1), () {
    artAt(
      c,
      const Offset(167, 60),
      turn: turn(0.42, -1.1),
      () => c.drawCircle(const Offset(167, 124), 10, artFill(_sky)),
    );
    c.drawPath(
      svgPath('M127 104V74a40 40 0 0 1 80 0v30l14 14H113z'),
      artFill(_white),
    );
  });
  if (read >= 1 || unread == 0) return;
  artAt(
    c,
    const Offset(222, 44),
    shift: Offset(
      artKeys(read, const [(0, 0), (0.35, 6), (1, 14)]),
      artKeys(read, const [(0, 0), (0.35, -10), (1, 90)]),
    ),
    scaleX: artKeys(read, const [(0, 1), (0.35, 1.2), (1, 0.7)]),
    scaleY: artKeys(read, const [(0, 1), (0.35, 1.2), (1, 0.7)]),
    opacity: artKeys(read, const [(0, 1), (0.6, 1), (1, 0)]),
    () {
      c.drawCircle(const Offset(222, 44), 17, artFill(_sky));
      artText(
        c,
        unread > 99 ? '99+' : '$unread',
        222,
        51,
        size: 20,
        color: FitColors.onVolt,
        number: true,
        maxWidth: 28,
      );
    },
  );
};

/// Đổi mật khẩu: a pin drops into line for every rule met; with all of them in
/// line the lock springs open. The drawing goes from [was] to [now] while the
/// value climbs to [step].
FitArtScene lockScene(List<bool> was, List<bool> now, int step) => (c, t, v) {
  const off = [14.0, -12.0, 10.0, -14.0, 12.0];
  final p = (v - step + 1).clamp(0.0, 1.0);
  bool open(List<bool> pins) => pins.every((x) => x);
  final wasOpen = open(was), isOpen = open(now);
  final lift = wasOpen == isOpen
      ? (isOpen ? 1.0 : 0.0)
      : isOpen
      ? artStep(p, 0.33, 0.67)
      : 1 - artStep(p, 0, 0.67);
  artAt(
    c,
    const Offset(193, 72),
    shift: Offset(0, -14 * lift),
    turn: 16 * lift,
    () => c.drawPath(
      svgPath('M141 72V48a26 26 0 0 1 52 0v24'),
      artStroke(_steel, 10),
    ),
  );
  artRect(c, 111, 66, 112, 74, 14, _sky);
  for (var x = 123.0; x < 211; x += 8) {
    c.drawLine(
      Offset(x, 103),
      Offset(x + 4, 103),
      Paint()
        ..color = FitColors.darkBg
        ..strokeWidth = 2,
    );
  }
  for (final (i, y) in off.indexed) {
    // A pin that locks in passes the line a little, then settles on it.
    final move = artKeys(
      p,
      now[i]
          ? const [(0, 1), (0.35, -0.25), (0.5, 0)]
          : const [(0, 0), (0.5, 1)],
    );
    final at = was[i] == now[i] ? (now[i] ? 0.0 : 1.0) : move;
    final start = artStep(t, 0.35 + i * 0.06, 0.4);
    artAt(c, Offset.zero, shift: Offset(0, y * at * start), () {
      artRect(c, 128 + i * 17, 90, 9, 26, 4.5, FitColors.darkBg);
      c.drawCircle(Offset(132.5 + i * 17, 103), 2.5, artFill(_white));
    });
  }
};

/// Đăng xuất: the gym doors close. The value is how far they are shut.
void doorScene(Canvas c, double t, double shut) {
  const gray = Color(0xFF94A3B8);
  // The last tenth is the knock of the two doors meeting.
  final close = (shut / 0.9).clamp(0.0, 1.0);
  final knock = artKeys(((shut - 0.9) / 0.1).clamp(0.0, 1.0), const [
    (0, 0),
    (0.33, 3),
    (0.67, -1.2),
    (1, 0),
  ]);
  artAt(c, Offset.zero, shift: Offset(0, knock), () {
    artRect(c, 107, 10, 120, 132, 6, gray);
    c.drawRect(const Rect.fromLTWH(115, 18, 104, 124), artFill(_pale));
    artRect(c, 140, 92, 54, 5, 0, FitColors.accent);
    artRect(c, 146, 78, 7, 33, 2, FitColors.accent);
    artRect(c, 181, 78, 7, 33, 2, FitColors.accent);
    for (final (hinge, left, handle) in const [
      (Offset(115, 0), 115.0, 156.0),
      (Offset(219, 0), 167.0, 174.0),
    ]) {
      artAt(c, hinge, scaleX: close, () {
        c.drawRect(Rect.fromLTWH(left, 18, 52, 124), artFill(FitColors.accent));
        artRect(c, handle, 74, 4, 20, 2, _white);
      });
    }
  });
  c.drawPath(svgPath('M60 142h214'), artStroke(gray, 3));
}
