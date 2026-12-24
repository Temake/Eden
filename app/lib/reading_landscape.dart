import 'package:material_ui/material_ui.dart';

/// The 500 x 300 landscape from the desktop preview, with a text-safe left side.
class ReadingLandscape extends CustomPainter {
  const ReadingLandscape(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final brush = Paint();
    final paper = Color(dark ? 0xff10271e : 0xfff2f9e9);
    canvas.drawRect(
        bounds,
        brush
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [
                          Color(0xff10233a),
                          Color(0xff48726c),
                          Color(0xff14392c)
                        ]
                      : const [
                          Color(0xff9ad9e1),
                          Color(0xffffefbe),
                          Color(0xff93c289)
                        ])
              .createShader(bounds));
    brush.shader = null;
    final w = size.width / 500;
    final h = size.height / 300;
    final unit = w < h ? w : h;
    final center = Offset(420 * w, 80 * h);
    final orb = Color(dark ? 0xfffff1c6 : 0xffffcf59);
    canvas.drawCircle(
        center, 56 * unit, brush..color = orb.withValues(alpha: .18));
    canvas.drawCircle(center, 41 * unit, brush..color = orb);
    if (dark) {
      for (final star in const [
        Offset(362, 40),
        Offset(453, 23),
        Offset(474, 67),
        Offset(382, 107),
        Offset(404, 18),
        Offset(331, 73)
      ]) {
        canvas.drawCircle(Offset(star.dx * w, star.dy * h), 1.25, brush);
      }
    }
    canvas.save();
    canvas.scale(w, h);
    void layer(Path path, int day, int night) {
      canvas.drawPath(path..close(), brush..color = Color(dark ? night : day));
    }

    layer(
        Path()
          ..moveTo(0, 180)
          ..lineTo(120, 80)
          ..lineTo(211, 147)
          ..lineTo(312, 105)
          ..lineTo(360, 141)
          ..lineTo(415, 120)
          ..lineTo(500, 74)
          ..lineTo(500, 300)
          ..lineTo(0, 300),
        0xff9abf92,
        0xff52756d);
    layer(
        Path()
          ..moveTo(0, 200)
          ..lineTo(159, 121)
          ..lineTo(302, 175)
          ..lineTo(376, 136)
          ..lineTo(410, 157)
          ..lineTo(500, 111)
          ..lineTo(500, 300)
          ..lineTo(0, 300),
        0xff6d9c70,
        0xff375b55);
    layer(
        Path()
          ..moveTo(0, 132)
          ..quadraticBezierTo(190, 107, 342, 205)
          ..lineTo(500, 146)
          ..lineTo(500, 300)
          ..lineTo(0, 300),
        0xff418059,
        0xff204535);
    layer(
        Path()
          ..moveTo(249, 205)
          ..lineTo(467, 205)
          ..lineTo(425, 233)
          ..lineTo(270, 233),
        0xffb5e9dc,
        0xff82aba5);
    layer(
        Path()
          ..moveTo(0, 217)
          ..quadraticBezierTo(110, 134, 319, 222)
          ..lineTo(500, 259)
          ..lineTo(500, 300)
          ..lineTo(0, 300),
        0xff366b44,
        0xff163c30);
    layer(
        Path()
          ..moveTo(0, 265)
          ..quadraticBezierTo(279, 300, 500, 180)
          ..lineTo(500, 300)
          ..lineTo(0, 300),
        0xff184b37,
        0xff091f1d);
    canvas.restore();
    for (final (x, y, s) in [
      (465, 103, 2.1),
      (420, 150, 1.6),
      (388, 190, 1.0),
      (493, 140, 1.5)
    ]) {
      canvas.save();
      canvas.translate(x * w, (y + 58 * s) * h);
      canvas.scale(s * unit);
      for (var i = 0; i < 4; i++) {
        final top = -58.0 + 10 * i;
        final span = 6.0 + i * 4;
        canvas.drawPath(
            Path()
              ..moveTo(0, top)
              ..lineTo(span, top + 22)
              ..lineTo(0, top + 18)
              ..lineTo(-span, top + 22)
              ..close(),
            brush);
      }
      canvas.drawRect(const Rect.fromLTWH(-1.5, -13, 3, 16), brush);
      canvas.restore();
    }
    canvas.drawRect(
        bounds,
        brush
          ..shader = LinearGradient(colors: [
            paper,
            paper.withValues(alpha: .94),
            paper.withValues(alpha: 0)
          ], stops: const [
            0,
            .665,
            .81
          ]).createShader(bounds));
  }

  @override
  bool shouldRepaint(ReadingLandscape oldDelegate) => oldDelegate.dark != dark;
}
