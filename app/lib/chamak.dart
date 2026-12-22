import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'sound.dart';
import 'theme.dart';

enum Mood { idle, wave, walk, mop, sleep, cheer, sad, shy }

/// Rebuilds a painter on every frame with the time in seconds.
mixin _Clock<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  final time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((d) => onTick(d.inMicroseconds / 1e6));
  void onTick(double seconds) => time.value = seconds;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respects "remove animations" in the phone settings.
    if (MediaQuery.of(context).disableAnimations) _ticker.muted = true;
  }

  @override
  void dispose() {
    _ticker.dispose();
    time.dispose();
    super.dispose();
  }
}

/// Chamak, the MaidUp mascot: a small bucket with foam for hair.
/// Every part is drawn with code, so there is no image or video to load.
class Chamak extends StatefulWidget {
  const Chamak({super.key, this.mood = Mood.idle, this.size = 140});
  final Mood mood;
  final double size;
  @override
  State<Chamak> createState() => _ChamakState();
}

class _ChamakState extends State<Chamak> with SingleTickerProviderStateMixin, _Clock {
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Chamak the bucket, ${widget.mood.name}',
        child: RepaintBoundary(
          child: CustomPaint(size: Size(widget.size, widget.size * 240 / 220), painter: ChamakPainter(widget.mood, time)),
        ),
      );
}

class ChamakPainter extends CustomPainter {
  ChamakPainter(this.mood, this.time) : super(repaint: time);
  final Mood mood;
  final ValueNotifier<double> time;

  static const _glove = Color(0xFF15A398);
  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(double w, [Color c = ink]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  late Canvas _c;

  void _shape(Path p, Color color, double width) {
    _c.drawPath(p, _fill(color));
    _c.drawPath(p, _stroke(width));
  }

  void _ball(double x, double y, double r, Color color, double width) {
    _c.drawCircle(Offset(x, y), r, _fill(color));
    _c.drawCircle(Offset(x, y), r, _stroke(width));
  }

  void _turn(double angle, double x, double y, VoidCallback draw) {
    _c.save();
    _c.translate(x, y);
    _c.rotate(angle);
    _c.translate(-x, -y);
    draw();
    _c.restore();
  }

  void _curve(double x1, double y1, double cx, double cy, double x2, double y2, Paint paint) =>
      _c.drawPath(Path()..moveTo(x1, y1)..quadraticBezierTo(cx, cy, x2, y2), paint);

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    final t = time.value;
    final moving = mood == Mood.walk || mood == Mood.mop;
    final step = sin(t * 2 * pi / .88);
    final jump = mood == Mood.cheer ? pow(sin(t * 5).abs(), .8).toDouble() : 0.0;

    canvas.save();
    canvas.scale(size.width / 220);
    canvas.drawOval(Rect.fromCenter(center: const Offset(102, 229), width: 116 * (1 - .3 * jump), height: 14), _fill(ink.withValues(alpha: .14 - .07 * jump)));
    canvas.translate(0, -20 * jump);

    _boot(78, mood == Mood.walk ? step : 0);
    _boot(118, mood == Mood.walk ? -step : 0);

    canvas.save();
    canvas.translate(100, 194);
    if (moving) {
      canvas.translate(0, -5 * cos(t * 2 * pi / .88).abs());
      canvas.rotate(step * .06);
    } else {
      final breath = sin(t * (mood == Mood.sleep || mood == Mood.sad ? 1.6 : 2.4));
      canvas.scale(1 + .012 * breath, 1 - .014 * breath);
    }
    canvas.translate(-100, -194);
    _bucket(t);
    _face(t);
    _arms(t);
    canvas.restore();

    if (mood != Mood.sleep && mood != Mood.sad) _bubbles(t);
    if (mood == Mood.sleep) _zzz(t);
    if (mood == Mood.cheer) {
      _star(20, 63, 13, .85 + .25 * sin(t * 5));
      _star(190, 56, 16, .85 + .25 * sin(t * 5 + 2));
    }
    canvas.restore();
  }

  void _boot(double x, double step) => _turn(-step * .24, x + step * 9, 190, () {
        final dx = x + step * 9;
        _c.drawLine(Offset(dx, 188), Offset(dx, 204), _stroke(8));
        _shape(
          Path()
            ..moveTo(dx - 9, 200)..lineTo(dx + 9, 200)..lineTo(dx + 9, 214)
            ..quadraticBezierTo(dx + 21, 215, dx + 21, 226)..quadraticBezierTo(dx + 21, 230, dx + 17, 230)
            ..lineTo(dx - 5, 230)..quadraticBezierTo(dx - 9, 230, dx - 9, 226)..close(),
          lemon, 4,
        );
      });

  static const _foam = [(52.0, 74.0, 17.0), (148.0, 74.0, 17.0), (70.0, 56.0, 20.0), (130.0, 56.0, 20.0), (100.0, 46.0, 24.0), (84.0, 72.0, 18.0), (116.0, 72.0, 18.0)];

  void _bucket(double t) {
    _c.drawPath(Path()..moveTo(46, 88)..cubicTo(40, -6, 160, -6, 154, 88), _stroke(5));
    _shape(
      Path()
        ..moveTo(44, 84)..lineTo(156, 84)..lineTo(143, 184)..quadraticBezierTo(142, 194, 131, 194)
        ..lineTo(69, 194)..quadraticBezierTo(58, 194, 57, 184)..close(),
      pink, 4.5,
    );
    _c.drawPath(Path()..moveTo(56, 160)..lineTo(144, 160)..lineTo(142.5, 173)..lineTo(57.5, 173)..close(), _fill(Colors.white.withValues(alpha: .75)));
    _c.drawLine(const Offset(62, 101), const Offset(67, 143), _stroke(6, Colors.white.withValues(alpha: .65)));

    _c.save();
    _c.translate(100, 84);
    _c.scale(1 + .015 * sin(t * 2.4 + 1), 1 + .025 * sin(t * 2.4 + 1));
    _c.translate(-100, -84);
    for (final (x, y, r) in _foam) {
      _c.drawCircle(Offset(x, y), r + 3.5, _fill(ink));
    }
    for (final (x, y, r) in _foam) {
      _c.drawCircle(Offset(x, y), r, _fill(Colors.white));
    }
    const shade = Color(0xFFA9DDD4);
    _curve(60, 62, 62, 52, 71, 49, _stroke(4, shade));
    _curve(92, 38, 97, 30, 107, 32, _stroke(4, shade));
    _curve(126, 46, 134, 47, 137, 54, _stroke(4, shade));
    _c.restore();

    final rim = RRect.fromRectAndRadius(const Rect.fromLTWH(38, 80, 124, 15), const Radius.circular(7.5));
    _c.drawRRect(rim, _fill(const Color(0xFFFFC2CD)));
    _c.drawRRect(rim, _stroke(4.5));
  }

  void _face(double t) {
    final cheek = _fill(const Color(0xFFEE5F7D).withValues(alpha: .7));
    _c.drawOval(const Rect.fromLTWH(54, 132, 16, 10), cheek);
    _c.drawOval(const Rect.fromLTWH(130, 132, 16, 10), cheek);

    if (mood == Mood.sleep) {
      _curve(66, 122, 75, 130, 84, 122, _stroke(4));
      _curve(116, 122, 125, 130, 134, 122, _stroke(4));
      final snore = 1 + .4 * sin(t * 1.6);
      _c.drawOval(Rect.fromCenter(center: const Offset(100, 141), width: 10 * snore, height: 12 * snore), _fill(ink));
      return;
    }
    if (mood == Mood.cheer) {
      _curve(65, 124, 75, 111, 85, 124, _stroke(4.5));
      _curve(115, 124, 125, 111, 135, 124, _stroke(4.5));
    } else {
      final blink = t % 4.2 > 4.05 ? .1 : 1.0;
      final look = moving ? 2.0 : 3 * sin(t * .9) * sin(t * .37);
      for (final x in [75.0, 125.0]) {
        _c.save();
        _c.translate(x + look, 119);
        _c.scale(1, blink);
        _c.drawOval(Rect.fromCenter(center: Offset.zero, width: 19, height: 23), _fill(ink));
        _c.drawCircle(const Offset(3, -4.5), 3.6, _fill(Colors.white));
        _c.drawCircle(const Offset(-3, 4), 1.8, _fill(Colors.white));
        _c.restore();
      }
    }
    if (mood == Mood.sad) {
      _c.drawLine(const Offset(62, 101), const Offset(78, 106), _stroke(4));
      _c.drawLine(const Offset(138, 101), const Offset(122, 106), _stroke(4));
      _curve(90, 147, 100, 138, 110, 147, _stroke(4));
    } else if (mood == Mood.cheer || mood == Mood.wave) {
      _shape(
        Path()..moveTo(87, 134)..quadraticBezierTo(100, 137, 113, 134)..quadraticBezierTo(111, 150, 100, 150)..quadraticBezierTo(89, 150, 87, 134)..close(),
        const Color(0xFF8F2F45), 3.5,
      );
    } else {
      _curve(90, 137, 100, 147, 110, 137, _stroke(4));
    }
  }

  bool get moving => mood == Mood.walk || mood == Mood.mop;

  void _arm(double x1, double y1, double cx, double cy, double x2, double y2) {
    _curve(x1, y1, cx, cy, x2, y2, _stroke(6));
    _ball(x2, y2, 10.5, _glove, 4);
  }

  void _arms(double t) {
    switch (mood) {
      case Mood.shy:
        for (final (x, side) in [(75.0, 46.0), (125.0, 154.0)]) {
          _curve(side, 152, side + (side < 100 ? -14 : 14), 134, x, 128, _stroke(6));
          _shape(
            Path()
              ..moveTo(x - 16, 126)..lineTo(x - 16, 116)..quadraticBezierTo(x - 16, 111, x - 11, 111)..quadraticBezierTo(x - 6, 111, x - 6, 116)
              ..quadraticBezierTo(x - 6, 107, x, 107)..quadraticBezierTo(x + 6, 107, x + 6, 116)
              ..quadraticBezierTo(x + 6, 111, x + 11, 111)..quadraticBezierTo(x + 16, 111, x + 16, 116)
              ..lineTo(x + 16, 126)..quadraticBezierTo(x + 16, 139, x, 139)..quadraticBezierTo(x - 16, 139, x - 16, 126)..close(),
            _glove, 4,
          );
          _c.drawLine(Offset(x - 6, 117), Offset(x - 6, 124), _stroke(3));
          _c.drawLine(Offset(x + 6, 117), Offset(x + 6, 124), _stroke(3));
        }
      case Mood.cheer:
        final wave = 5 * sin(t * 10);
        _arm(46, 144, 22, 134, 20 + wave, 98);
        _arm(154, 144, 178, 134, 180 - wave, 98);
      case Mood.walk || Mood.mop:
        _turn(mood == Mood.mop ? sin(t * 12) * .15 : sin(t * 2 * pi / .88) * .05, 165, 146, () {
          _c.drawLine(const Offset(176, 70), const Offset(190, 214), _stroke(11));
          _c.drawLine(const Offset(176, 70), const Offset(190, 214), _stroke(5, const Color(0xFFE9A96B)));
          final head = Path()..moveTo(172, 212)..quadraticBezierTo(190, 203, 208, 212)..lineTo(217, 232);
          for (var i = 1; i <= 4; i++) {
            head.quadraticBezierTo(217 - i * 13.5 + 7, 238, 217 - i * 13.5, 232);
          }
          _shape(head..close(), Colors.white, 4);
          for (final (a, b) in [(182.0, 178.0), (190.0, 190.0), (199.0, 204.0)]) {
            _c.drawLine(Offset(a, 214), Offset(b, 229), _stroke(3, const Color(0xFF9FD6CD)));
          }
          _arm(152, 146, 166, 146, 182, 128);
          _arm(150, 158, 170, 170, 186, 168);
        });
      default:
        _arm(46, 146, 24, 154, 26, 176);
        if (mood == Mood.wave) {
          _turn(sin(t * 7) * .26, 154, 144, () => _arm(154, 144, 178, 138, 183, 103));
        } else {
          _arm(154, 146, 176, 154, 174, 176);
        }
    }
  }

  void _bubbles(double t) {
    for (final (x, y, r, delay) in [(66.0, 34.0, 6.0, 0.0), (104.0, 24.0, 4.5, 1.1), (138.0, 34.0, 7.0, 2.2)]) {
      final p = ((t + delay) % 3.4) / 3.4;
      final alpha = p < .2 ? p * 5 : 1 - (p - .2) / .8;
      _c.drawCircle(Offset(x + 8 * p, y + 14 - 48 * p), r, _fill(Colors.white.withValues(alpha: .7 * alpha)));
      _c.drawCircle(Offset(x + 8 * p, y + 14 - 48 * p), r, _stroke(2.5, const Color(0xFF5FBDB1).withValues(alpha: alpha)));
    }
  }

  void _zzz(double t) {
    for (final (i, (x, y)) in [(164.0, 40.0), (180.0, 20.0), (198.0, -2.0)].indexed) {
      final text = TextPainter(
        text: TextSpan(text: 'z', style: TextStyle(fontFamily: display, fontSize: 26, fontWeight: FontWeight.w700, color: ink.withValues(alpha: .15 + .85 * max(0, sin(t * 2 - i * .7))))),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(_c, Offset(x, y));
    }
  }

  void _star(double x, double y, double r, double scale) => _shape(starPath(x, y, r * scale), lemon, 2.5);

  @override
  bool shouldRepaint(ChamakPainter old) => old.mood != mood;
}

Path starPath(double x, double y, double r) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final radius = i.isEven ? r : r * .4, angle = i * pi / 4 - pi / 2;
    final point = Offset(x + cos(angle) * radius, y + sin(angle) * radius);
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/* ------------------------------------------------------------------ */

class _Mud {
  _Mud(this.at);
  final Offset at;
  double? cleanedAt;
}

/// A tiled floor where Chamak walks to every patch of mud and mops it up.
/// Tapping the floor drops more mud.
class MopFloor extends StatefulWidget {
  const MopFloor({super.key, this.height = 210});
  final double height;
  @override
  State<MopFloor> createState() => _MopFloorState();
}

class _MopFloorState extends State<MopFloor> with SingleTickerProviderStateMixin, _Clock {
  static const _bucket = 112.0;
  final _mud = <_Mud>[];
  Offset _at = const Offset(70, 170);
  double _width = 0, _last = 0, _mopUntil = 0, _restUntil = 0;
  _Mud? _target;
  Mood _mood = Mood.walk;
  bool _left = false;

  double get _top => widget.height * .56;

  void _drop(double x, double y) {
    if (_mud.length < 8) _mud.add(_Mud(Offset(x.clamp(24, _width - 24), y.clamp(_top + 8, widget.height - 10))));
  }

  @override
  void onTick(double now) {
    final dt = min(now - _last, .05);
    _last = now;
    if (_width == 0) return;
    if (_mud.isEmpty && _restUntil == 0 && now < 1) {
      _drop(_width * .55, _top + 22);
      _drop(_width * .85, _top + 58);
    }
    _mud.removeWhere((m) => m.cleanedAt != null && now - m.cleanedAt! > .9);

    if (_mopUntil > 0) {
      if (now >= _mopUntil) {
        _mopUntil = 0;
        _target?.cleanedAt = now;
        _target = null;
        if (_visible) Sound.instance.sparkle();
      }
    } else {
      final dirty = _mud.where((m) => m.cleanedAt == null).toList()..sort((a, b) => (a.at.dx - _at.dx).abs().compareTo((b.at.dx - _at.dx).abs()));
      if (!dirty.contains(_target)) _target = dirty.isEmpty ? null : dirty.first;
      final target = _target;
      if (target == null) {
        // A clean floor: wave for a moment, then someone walks in with muddy shoes.
        _mood = Mood.wave;
        if (_restUntil == 0) _restUntil = now + 2.6;
        if (now > _restUntil) {
          _restUntil = 0;
          final from = _at.dx < _width / 2 ? .6 : .1;
          for (var i = 0; i < 2; i++) {
            _drop(_width * (from + i * .25), _top + 16 + (now * 37 + i * 31) % 50);
          }
        }
      } else {
        _restUntil = 0;
        _left = target.at.dx < _at.dx;
        final goal = Offset((target.at.dx + (_left ? 44 : -44)).clamp(34, _width - 34), target.at.dy + 6);
        final way = goal - _at;
        if (way.distance < 3) {
          _mood = Mood.mop;
          _mopUntil = now + 1;
          if (_visible && now - _tappedAt < 6) Sound.instance.swish();
        } else {
          _mood = Mood.walk;
          _at += way / way.distance * min(way.distance, 115 * dt);
        }
      }
    }
    super.onTick(now);
  }

  double _tappedAt = -100;
  // Sounds play only after the person has touched the floor, not all the time.
  bool get _visible => _last - _tappedAt < 6 && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        _width = box.maxWidth;
        return GestureDetector(
          onTapDown: (d) {
            if (d.localPosition.dy < _top) return;
            _tappedAt = _last;
            Sound.instance.pop();
            _drop(d.localPosition.dx, d.localPosition.dy);
          },
          child: Semantics(
            label: 'Chamak walks across the floor and mops up mud. Tap the floor to drop more.',
            child: ClipRect(child: CustomPaint(size: Size(_width, widget.height), painter: _FloorPainter(this))),
          ),
        );
      });
}

class _FloorPainter extends CustomPainter {
  _FloorPainter(this.s) : super(repaint: s.time);
  final _MopFloorState s;

  @override
  void paint(Canvas canvas, Size size) {
    final top = s._top;
    canvas.drawRect(Rect.fromLTRB(0, top, size.width, size.height), Paint()..color = const Color(0xFF86CDC2));
    // Tiles run towards one far point, which gives the floor its depth.
    final light = Paint()..color = const Color(0xFF9CDCD2);
    final far = top - size.height * .55;
    double x(int column, double y) => size.width / 2 + (column - .5) * 96 * (y - far) / (size.height - far);
    final rows = [top, top + (size.height - top) * .24, top + (size.height - top) * .56, size.height];
    for (var row = 0; row < 3; row++) {
      for (var c = -8 + row % 2; c < 9; c += 2) {
        final y1 = rows[row], y2 = rows[row + 1];
        canvas.drawPath(Path()..moveTo(x(c, y1), y1)..lineTo(x(c + 1, y1), y1)..lineTo(x(c + 1, y2), y2)..lineTo(x(c, y2), y2)..close(), light);
      }
    }
    canvas.drawRect(Rect.fromLTWH(0, top - 5, size.width, 5), Paint()..color = Colors.white);

    final now = s._last;
    for (final m in s._mud) {
      final gone = m.cleanedAt == null ? 0.0 : ((now - m.cleanedAt!) / .9).clamp(0.0, 1.0);
      final brown = Paint()..color = const Color(0xFF7A5A3C).withValues(alpha: 1 - gone);
      canvas.save();
      canvas.translate(m.at.dx, m.at.dy);
      canvas.scale(1 - gone * .5);
      canvas.drawOval(const Rect.fromLTWH(-24, -9, 34, 18), brown);
      canvas.drawOval(const Rect.fromLTWH(-8, -11, 32, 19), brown);
      canvas.drawOval(const Rect.fromLTWH(-12, -2, 26, 13), brown);
      canvas.drawCircle(const Offset(-28, -8), 3, brown);
      canvas.drawCircle(const Offset(27, 9), 2.5, brown);
      canvas.restore();
      if (gone > 0) {
        final star = starPath(m.at.dx, m.at.dy - 10 - gone * 14, 17 * sin(gone * pi));
        canvas.drawPath(star, Paint()..color = Colors.white);
        canvas.drawPath(star, Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 2..strokeJoin = StrokeJoin.round);
      }
    }

    const w = _MopFloorState._bucket;
    canvas.save();
    canvas.translate(s._at.dx, s._at.dy - w * 1.03);
    if (s._left) canvas.scale(-1, 1);
    canvas.translate(-w * 102 / 220, 0);
    ChamakPainter(s._mood, s.time).paint(canvas, const Size(w, w * 240 / 220));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FloorPainter old) => true;
}

/* ------------------------------------------------------------------ */

/// Soap bubbles that rise slowly behind the splash and login screens.
class BubbleField extends StatefulWidget {
  const BubbleField({super.key, required this.child});
  final Widget child;
  @override
  State<BubbleField> createState() => _BubbleFieldState();
}

class _BubbleFieldState extends State<BubbleField> with SingleTickerProviderStateMixin, _Clock {
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: aqua,
        child: CustomPaint(painter: _BubblePainter(time), child: widget.child),
      );
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.time) : super(repaint: time);
  final ValueNotifier<double> time;
  static final _spots = List.generate(16, (i) => (Random(i * 7).nextDouble(), Random(i * 13 + 1).nextDouble(), Random(i * 5 + 2).nextDouble()));

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, start, big) in _spots) {
      final r = 8 + big * 26;
      final travel = size.height + r * 2;
      final y = size.height + r - (start * travel + time.value * (18 + big * 22)) % travel;
      final at = Offset(x * size.width + 14 * sin(time.value * .7 + start * 9), y);
      canvas.drawCircle(at, r, Paint()..color = Colors.white.withValues(alpha: .28));
      canvas.drawCircle(at, r, Paint()..color = Colors.white.withValues(alpha: .7)..style = PaintingStyle.stroke..strokeWidth = 2);
      canvas.drawArc(Rect.fromCircle(center: at, radius: r * .65), 3.5, .9, false, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}

/// Stars and foam that fall once, for the "request sent" screen.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin, _Clock {
  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(time)));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time) : super(repaint: time);
  final ValueNotifier<double> time;
  static const _colors = [pink, lemon, Color(0xFF15A398), Color(0xFF7A8FE0), aqua];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 46; i++) {
      final random = Random(i);
      final t = time.value - random.nextDouble() * .9;
      if (t < 0) continue;
      final y = -20 + t * (150 + random.nextDouble() * 160);
      if (y > size.height) continue;
      final at = Offset(random.nextDouble() * size.width + 18 * sin(t * 3 + i), y);
      final paint = Paint()..color = _colors[i % _colors.length];
      if (i.isEven) {
        canvas.drawPath(starPath(at.dx, at.dy, 9 * (.6 + .4 * cos(t * 5 + i).abs())), paint);
      } else {
        canvas.drawCircle(at, 5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
