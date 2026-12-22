import 'package:flutter/material.dart';

import 'app_state.dart';
import 'chamak.dart';
import 'local_server.dart';
import 'models.dart';
import 'sound.dart';
import 'theme.dart';

final app = AppState.instance;

void say(BuildContext context, String message, {bool bad = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: bad ? const Color(0xFF8E1C32) : ink));
}

Future<T?> go<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(PageRouteBuilder<T>(
      pageBuilder: (_, _, _) => page,
      transitionDuration: const Duration(milliseconds: 280),
      transitionsBuilder: (_, animation, _, child) {
        final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(opacity: curve, child: SlideTransition(position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(curve), child: child));
      },
    ));

/// Runs something that talks to the backend and shows any problem in plain words.
Future<bool> attempt(BuildContext context, Future<void> Function() work, {String? done}) async {
  try {
    await work();
    if (done != null && context.mounted) say(context, done);
    return true;
  } on ApiError catch (error) {
    Sound.instance.oops();
    if (context.mounted) say(context, error.message, bad: true);
    return false;
  }
}

/// Loads data, shows Chamak while waiting, and reloads when bookings change.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? _data;
  String? _error;
  int _tick = app.refreshTick;

  @override
  void initState() {
    super.initState();
    app.addListener(_changed);
    _run();
  }

  @override
  void dispose() {
    app.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (_tick == app.refreshTick) return;
    _tick = app.refreshTick;
    _run();
  }

  Future<void> _run() async {
    try {
      final data = await widget.load();
      if (mounted) setState(() { _data = data; _error = null; });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(context, data, _run);
    if (_error != null) {
      return Empty(mood: Mood.sad, title: 'This did not load', text: _error!, button: 'Try again', onPressed: _run);
    }
    return const Center(child: Padding(padding: EdgeInsets.all(40), child: Chamak(mood: Mood.mop, size: 110)));
  }
}

class Empty extends StatelessWidget {
  const Empty({super.key, required this.title, required this.text, this.mood = Mood.sleep, this.button, this.onPressed});
  final String title, text;
  final Mood mood;
  final String? button;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Chamak(mood: mood, size: 130),
            const SizedBox(height: 12),
            Text(title, style: titleStyle, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: soft, fontSize: 15, height: 1.45)),
            if (button != null) ...[const SizedBox(height: 18), FilledButton(onPressed: onPressed, child: Text(button!))],
          ]),
        ),
      );
}

final titleStyle = title(21);

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 12),
        child: Row(children: [
          Expanded(child: Text(text, style: title(23))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.color = Colors.white, this.padding = 16});
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Pressable(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), border: Border.all(color: color == Colors.white ? line : color, width: 2)),
            child: child,
          ),
        ),
      );
}

/// Shrinks a little while it is pressed and makes a soft pop.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => widget.onTap == null
      ? widget.child
      : Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapCancel: () => setState(() => _down = false),
            onTapUp: (_) => setState(() => _down = false),
            onTap: () {
              Sound.instance.pop();
              widget.onTap!();
            },
            child: AnimatedScale(scale: _down ? .96 : 1, duration: const Duration(milliseconds: 110), child: widget.child),
          ),
        );
}

/// A button to pick one or more things from a short list.
class Pick extends StatelessWidget {
  const Pick({super.key, required this.label, required this.on, this.onTap, this.small});
  final String label;
  final String? small;
  final bool on;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        selected: on,
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: on ? aqua : onTap == null ? foam : Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: on ? teal : const Color(0xFFA9CFC9), width: on ? 2 : 1.5),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: onTap == null && !on ? const Color(0xFF8AA3A6) : ink, decoration: onTap == null && !on ? TextDecoration.lineThrough : null)),
              if (small != null) Text(small!, style: const TextStyle(fontSize: 13, color: soft)),
            ]),
          ),
        ),
      );
}

class Status extends StatelessWidget {
  const Status(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) {
    final (back, front) = switch (value.toLowerCase()) {
      'pending' => (const Color(0xFFFFF0B8), const Color(0xFF6B4C00)),
      'confirmed' => (aqua, const Color(0xFF06534F)),
      'in progress' => (const Color(0xFFD9E6FF), const Color(0xFF1F4796)),
      'completed' || 'approved' => (const Color(0xFFD8F3D3), const Color(0xFF23601A)),
      _ => (const Color(0xFFFBE0E4), const Color(0xFF8E1C32)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(9)),
      child: Text(value[0].toUpperCase() + value.substring(1), style: TextStyle(color: front, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}

class Stars extends StatelessWidget {
  const Stars(this.value, this.count, {super.key});
  final double value;
  final int count;
  @override
  Widget build(BuildContext context) => count == 0
      ? const Text('No reviews yet', style: TextStyle(color: soft))
      : Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.star_rounded, color: Color(0xFFD99A00), size: 20),
          Text(' ${value.toStringAsFixed(1)} ', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('($count)', style: const TextStyle(color: soft)),
        ]);
}

class CleanerCard extends StatelessWidget {
  const CleanerCard(this.cleaner, {super.key, required this.onTap});
  final Cleaner cleaner;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Face(name: cleaner.name, look: cleaner.look, size: 68),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cleaner.name, style: title(19)),
                Stars(cleaner.rating, cleaner.reviewCount),
                Text('${plural(cleaner.experience, 'year')} of experience', style: const TextStyle(color: soft, fontSize: 14)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('from', style: TextStyle(color: soft, fontSize: 13)),
              Text(rs(cleaner.startingPrice), style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final s in cleaner.services) Tag(s.name.replaceAll(' cleaning', ''))]),
        ]),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: foam, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      );
}

/// Text box with a label above it and the backend's message below it.
/// A labelled text box. The red message goes away as soon as the person starts fixing it.
class Field extends StatefulWidget {
  const Field(this.label, this.controller, {super.key, this.error, this.hint, this.keyboard, this.hidden = false, this.lines = 1, this.focus});
  final String label;
  final TextEditingController controller;
  final String? error, hint;
  final TextInputType? keyboard;
  final bool hidden;
  final int lines;
  final FocusNode? focus;
  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  bool _fixing = false;

  @override
  void didUpdateWidget(Field old) {
    super.didUpdateWidget(old);
    if (widget.error != old.error) _fixing = false;
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: widget.controller, focusNode: widget.focus, obscureText: widget.hidden, keyboardType: widget.keyboard, maxLines: widget.hidden ? 1 : widget.lines,
            onChanged: (_) {
              if (widget.error != null && !_fixing) setState(() => _fixing = true);
            },
            decoration: InputDecoration(hintText: widget.hint, errorText: _fixing ? null : widget.error),
          ),
        ]),
      );
}

Future<bool> confirm(BuildContext context, String heading, String text, String action, {String cancel = 'Go back'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(heading, style: title(21)),
        content: Text(text, style: const TextStyle(fontSize: 15.5, height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/* ---- Drawings ---- */

/// A cartoon face for each cleaner. The colours come from the name.
class Face extends StatelessWidget {
  const Face({super.key, required this.name, required this.look, this.size = 64});
  final String name, look;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Cartoon of $name',
        child: ClipOval(child: CustomPaint(size: Size.square(size), painter: _FacePainter(name, look))),
      );
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.name, this.look);
  final String name, look;
  static const _cloth = [Color(0xFFFF8FA3), Color(0xFF15A398), Color(0xFFF7A440), Color(0xFF7A8FE0), Color(0xFFC37BD1)];
  static const _skin = [Color(0xFFE8B48E), Color(0xFFD99F77), Color(0xFFC98A62)];
  static const _wall = [aqua, Color(0xFFFFE9A3), Color(0xFFFFD9DF), Color(0xFFDBE5FF)];

  @override
  void paint(Canvas canvas, Size size) {
    final seed = name.codeUnits.fold(7, (sum, c) => (sum * 31 + c) % 1000003);
    final cloth = _cloth[seed % 5];
    final pen = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round;
    void shape(Path p, Color c) {
      canvas.drawPath(p, Paint()..color = c);
      canvas.drawPath(p, pen);
    }

    canvas.scale(size.width / 100);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100), Paint()..color = _wall[seed ~/ 7 % 4]);
    shape(Path()..moveTo(14, 104)..quadraticBezierTo(16, 80, 50, 80)..quadraticBezierTo(84, 80, 86, 104)..close(), Colors.white);
    shape(Path()..moveTo(36, 82)..lineTo(39, 102)..lineTo(61, 102)..lineTo(64, 82), const Color(0xFF15A398));
    shape(Path()..addOval(const Rect.fromLTWH(28, 31, 44, 48)), _skin[seed ~/ 53 % 3]);
    const hair = Color(0xFF3B2A25);
    switch (look) {
      case 'dupatta':
        shape(
          Path()
            ..fillType = PathFillType.evenOdd
            ..moveTo(50, 19)..quadraticBezierTo(19, 20, 21, 58)..quadraticBezierTo(22, 78, 12, 101)..lineTo(88, 101)..quadraticBezierTo(78, 78, 79, 58)..quadraticBezierTo(81, 20, 50, 19)..close()
            ..addOval(const Rect.fromLTWH(33, 35, 34, 43)),
          cloth,
        );
        canvas.drawPath(Path()..moveTo(69, 73)..quadraticBezierTo(56, 90, 28, 93)..moveTo(73, 80)..quadraticBezierTo(62, 94, 46, 100), Paint()..color = ink.withValues(alpha: .5)..style = PaintingStyle.stroke..strokeWidth = 2);
      case 'bun':
        shape(Path()..addOval(const Rect.fromLTWH(40, 9, 20, 20)), hair);
        shape(Path()..moveTo(27, 58)..quadraticBezierTo(24, 27, 50, 27)..quadraticBezierTo(76, 27, 73, 58)..quadraticBezierTo(67, 44, 57, 40)..quadraticBezierTo(43, 48, 33, 47)..quadraticBezierTo(29, 51, 27, 58)..close(), hair);
      case 'short':
        shape(Path()..moveTo(27, 53)..quadraticBezierTo(23, 28, 50, 27)..quadraticBezierTo(77, 28, 73, 53)..lineTo(68, 44)..quadraticBezierTo(52, 45, 44, 38)..quadraticBezierTo(36, 43, 27, 53)..close(), hair);
      default:
        shape(Path()..moveTo(27, 45)..quadraticBezierTo(27, 25, 50, 25)..quadraticBezierTo(73, 25, 73, 45)..close(), cloth);
        shape(Path()..moveTo(24, 45)..lineTo(78, 45)..quadraticBezierTo(84, 45, 83, 50)..lineTo(24, 50)..close(), cloth);
    }
    final dark = Paint()..color = ink;
    final cheek = Paint()..color = const Color(0xFFFF8FA3).withValues(alpha: .65);
    canvas.drawCircle(const Offset(42, 57), 3.2, dark);
    canvas.drawCircle(const Offset(58, 57), 3.2, dark);
    canvas.drawCircle(const Offset(38, 65), 3.2, cheek);
    canvas.drawCircle(const Offset(62, 65), 3.2, cheek);
    canvas.drawPath(Path()..moveTo(44, 66)..quadraticBezierTo(50, 73, 56, 66), pen);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.name != name || old.look != look;
}

class ServiceIcon extends StatelessWidget {
  const ServiceIcon(this.icon, {super.key, this.size = 44});
  final String icon;
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _ServicePainter(icon));
}

class _ServicePainter extends CustomPainter {
  _ServicePainter(this.icon);
  final String icon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final pen = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 3.5..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round;
    void shape(Path p, Color c) {
      canvas.drawPath(p, Paint()..color = c);
      canvas.drawPath(p, pen);
    }

    Path box(double l, double t, double w, double h) => Path()..addRect(Rect.fromLTWH(l, t, w, h));
    void lines(List<(double, double, double, double)> all) {
      for (final (a, b, c, d) in all) {
        canvas.drawLine(Offset(a, b), Offset(c, d), pen);
      }
    }

    switch (icon) {
      case 'home':
        shape(box(12, 30, 40, 22), Colors.white);
        shape(Path()..moveTo(6, 32)..lineTo(32, 9)..lineTo(58, 32)..close(), pink);
        shape(box(26, 38, 12, 14), lemon);
      case 'office':
        shape(box(12, 12, 26, 42), const Color(0xFF8FD3C9));
        shape(box(38, 28, 14, 26), Colors.white);
        lines([(20, 22, 30, 22), (20, 32, 30, 32), (20, 42, 30, 42), (6, 54, 58, 54)]);
      case 'deep':
        shape(starPath(29, 28, 23), lemon);
        shape(starPath(50, 50, 11), Colors.white);
      case 'kitchen':
        shape(Path()..moveTo(14, 28)..lineTo(50, 28)..lineTo(50, 48)..quadraticBezierTo(50, 54, 44, 54)..lineTo(20, 54)..quadraticBezierTo(14, 54, 14, 48)..close(), const Color(0xFF15A398));
        lines([(10, 28, 54, 28), (14, 36, 7, 36), (50, 36, 57, 36), (27, 21, 37, 21), (32, 21, 32, 28), (22, 8, 22, 15), (42, 8, 42, 15)]);
      case 'bathroom':
        canvas.drawPath(Path()..moveTo(16, 32)..lineTo(16, 14)..quadraticBezierTo(16, 8, 22, 8)..quadraticBezierTo(28, 8, 28, 14), pen);
        shape(Path()..moveTo(6, 32)..lineTo(58, 32)..quadraticBezierTo(58, 50, 44, 50)..lineTo(20, 50)..quadraticBezierTo(6, 50, 6, 32)..close(), Colors.white);
        lines([(18, 50, 15, 57), (46, 50, 49, 57)]);
        shape(Path()..addOval(const Rect.fromLTWH(36, 17, 10, 10)), aqua);
      default:
        shape(Path()..moveTo(22, 26)..lineTo(42, 26)..lineTo(46, 56)..lineTo(18, 56)..close(), const Color(0xFF8FD3C9));
        shape(Path()..moveTo(26, 26)..lineTo(26, 18)..lineTo(42, 18)..lineTo(42, 9)..lineTo(24, 9)..lineTo(17, 16)..lineTo(25, 16)..lineTo(25, 26)..close(), lemon);
    }
  }

  @override
  bool shouldRepaint(_ServicePainter old) => old.icon != icon;
}
