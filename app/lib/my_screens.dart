import 'package:flutter/material.dart';

import 'chamak.dart';
import 'customer_screens.dart';
import 'local_server.dart';
import 'models.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

/// Page frame with a title, the bell and pull to refresh.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.heading, required this.children, this.reload});
  final String heading;
  final List<Widget> children;
  final Future<void> Function()? reload;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: RefreshIndicator(
          color: teal, onRefresh: reload ?? () async {},
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), physics: const AlwaysScrollableScrollPhysics(), children: [
            Row(children: [Expanded(child: Text(heading, style: title(29))), const Bell()]),
            const SizedBox(height: 14),
            ...children,
          ]),
        ),
      );
}

class Bell extends StatelessWidget {
  const Bell({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => IconButton(
          tooltip: 'Notifications, ${app.unread} unread',
          onPressed: () => go(context, const NoticesScreen()),
          icon: Badge(isLabelVisible: app.unread > 0, label: Text('${app.unread}'), backgroundColor: danger, child: const Icon(Icons.notifications_none_rounded, color: ink, size: 28)),
        ),
      );
}

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: Loader<List<Notice>>(
          load: () async {
            final list = listOf((await app.api.get('/notifications'))['notifications'], Notice.fromJson);
            await app.api.patch('/notifications/read');
            app.loadUnread();
            return list;
          },
          builder: (context, notices, _) => notices.isEmpty
              ? const Empty(title: 'Nothing new', text: 'Booking updates will show up here.')
              : ListView(padding: const EdgeInsets.all(20), children: [
                  for (final n in notices)
                    Panel(
                      color: n.isRead ? Colors.white : const Color(0xFFFFF7D8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 3),
                        Text(n.message, style: const TextStyle(height: 1.4)),
                        const SizedBox(height: 3),
                        Text(timeAgo(n.createdAt), style: const TextStyle(color: soft, fontSize: 13)),
                      ]),
                    ),
                ]),
        ),
      );
}

/* ---- The customer's bookings ---- */

class MyBookings extends StatelessWidget {
  const MyBookings({super.key, required this.openSearch});
  final VoidCallback openSearch;

  @override
  Widget build(BuildContext context) => Loader<List<Booking>>(
        load: () async => listOf((await app.api.get('/bookings/mine'))['bookings'], Booking.fromJson),
        builder: (context, all, reload) {
          final open = all.where((b) => b.isOpen).toList().reversed.toList();
          final past = all.where((b) => !b.isOpen).toList();
          final next = open.where((b) => b.status == 'In Progress').firstOrNull ?? open.firstOrNull;
          return TabPage(heading: 'My bookings', reload: reload, children: [
            if (all.isEmpty) Empty(title: 'No bookings yet', text: 'Chamak is resting. Wake him up with your first booking.', button: 'Find a cleaner', onPressed: openSearch),
            if (next != null) _NextVisit(next),
            if (open.isNotEmpty) const SectionTitle('Upcoming'),
            for (final b in open) _BookingCard(b),
            if (past.isNotEmpty) const SectionTitle('Past'),
            for (final b in past) _BookingCard(b),
          ]);
        },
      );
}

class _NextVisit extends StatelessWidget {
  const _NextVisit(this.b);
  final Booking b;
  @override
  Widget build(BuildContext context) {
    final step = Booking.steps.indexOf(b.status);
    final (mood, heading) = switch (b.status) {
      'Pending' => (Mood.sleep, 'Waiting for ${b.cleanerName}'),
      'Confirmed' => (Mood.wave, '${b.cleanerName} is coming'),
      _ => (Mood.mop, '${b.cleanerName} is cleaning right now'),
    };
    return Panel(
      color: aqua, padding: 20,
      child: Column(children: [
        Chamak(mood: mood, size: 138),
        const SizedBox(height: 8),
        Text(heading, style: title(24), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text('${b.serviceName}, ${longDate(b.date)}\n${b.slotLabel}', textAlign: TextAlign.center, style: const TextStyle(height: 1.45)),
        const SizedBox(height: 18),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (step + .5) / 4), duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic,
          builder: (context, value, _) => ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: value, minHeight: 9, color: teal, backgroundColor: Colors.white)),
        ),
        const SizedBox(height: 7),
        Row(children: [
          for (final (i, s) in Booking.steps.indexed)
            Expanded(child: Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: i == step ? FontWeight.w800 : FontWeight.w500, color: i <= step ? ink : soft))),
        ]),
      ]),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard(this.b);
  final Booking b;

  Future<void> _cancel(BuildContext context) async {
    if (!await confirm(context, 'Cancel this booking?', '${b.cleanerName} will be told, and the time slot opens up for other customers.', 'Cancel booking', cancel: 'Keep it')) return;
    if (!context.mounted) return;
    await attempt(context, () => app.api.patch('/bookings/${b.id}/cancel'), done: 'Booking cancelled.');
    app.changed();
  }

  Future<void> _again(BuildContext context) => attempt(context, () async {
        final cleaner = Cleaner.fromJson((await app.api.get('/cleaners/${b.cleanerId}'))['cleaner']);
        if (context.mounted) go(context, BookingScreen(cleaner, service: b.serviceId, area: b.area));
      });

  @override
  Widget build(BuildContext context) => Panel(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Face(name: b.cleanerName, look: b.cleanerLook, size: 54),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(b.serviceName, style: title(19))), Status(b.status)]),
              Text(b.cleanerPhone.isEmpty ? b.cleanerName : '${b.cleanerName}, ${b.cleanerPhone}', style: const TextStyle(fontWeight: FontWeight.w600, height: 1.5)),
              Text('${shortDate(b.date)}, ${b.slotLabel}\n${b.address}, ${b.area}', style: const TextStyle(color: soft, height: 1.45)),
              if (b.extras.isNotEmpty) Text('Extras: ${b.extras.map((e) => e.name).join(', ')}', style: const TextStyle(color: soft, height: 1.45)),
              if (b.cancelledBy == 'system') const Text('The cleaner did not answer in time.', style: TextStyle(color: soft)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(rs(b.totalPrice), style: const TextStyle(fontWeight: FontWeight.w800))),
                if (b.canCancel) TextButton(style: TextButton.styleFrom(foregroundColor: danger), onPressed: () => _cancel(context), child: const Text('Cancel')),
                if (!b.isOpen) TextButton(onPressed: () => _again(context), child: const Text('Book again')),
                if (b.status == 'Completed' && !b.isReviewed) FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 16)), onPressed: () => showDialog<void>(context: context, builder: (_) => _ReviewDialog(b)), child: const Text('Review')),
              ]),
            ]),
          ),
        ]),
      );
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog(this.booking);
  final Booking booking;
  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final _comment = TextEditingController();
  int _rating = 0;
  String _error = '';

  Future<void> _send() async {
    if (_rating == 0) return setState(() => _error = 'Choose 1 to 5 stars.');
    try {
      await app.api.post('/reviews', {'booking': widget.booking.id, 'rating': _rating, 'comment': _comment.text});
      Sound.instance.success();
      app.changed();
      if (!mounted) return;
      say(context, 'Review posted. Thank you!');
      Navigator.pop(context);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('How was ${widget.booking.cleanerName}?', style: title(21)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Chamak(mood: _rating == 0 || _rating == 3 ? Mood.idle : _rating > 3 ? Mood.cheer : Mood.sad, size: 120),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: plural(i, 'star'), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
                  onPressed: () {
                    Sound.instance.pop();
                    setState(() { _rating = i; _error = ''; });
                  },
                  icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFD99A00), size: 38),
                ),
            ]),
            Field('Your review (optional)', _comment, lines: 3),
            if (_error.isNotEmpty) Text(_error, style: const TextStyle(color: danger, fontWeight: FontWeight.w700)),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Not now')), FilledButton(onPressed: _send, child: const Text('Post review'))],
      );
}

/* ---- Settings, the same for every role ---- */

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([app, Sound.instance]),
        builder: (context, _) {
          final user = app.user;
          if (user == null) return const SizedBox.shrink();
          final sound = Sound.instance;
          return TabPage(heading: 'Settings', children: [
            Panel(
              color: aqua,
              child: Row(children: [
                const Chamak(size: 84),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(user.name, style: title(22)), Text('${user.email}\n${user.phone}', style: const TextStyle(height: 1.45))])),
              ]),
            ),
            OutlinedButton(onPressed: () => showDialog<void>(context: context, builder: (_) => const _AccountDialog()), child: const Text('Edit name and number')),
            const SectionTitle('Sound'),
            SwitchListTile(contentPadding: EdgeInsets.zero, activeTrackColor: teal, title: const Text('Music'), value: sound.musicOn, onChanged: sound.setMusic),
            SwitchListTile(contentPadding: EdgeInsets.zero, activeTrackColor: teal, title: const Text('Sound effects'), value: sound.effectsOn, onChanged: sound.setEffects),
            const SectionTitle('Where data is kept'),
            Text(app.api.serverUrl.isEmpty ? 'On this phone. Only the map needs internet.' : 'On the MaidUp server at ${app.api.serverUrl}', style: const TextStyle(height: 1.45)),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => showDialog<void>(context: context, builder: (_) => const _ServerDialog()), child: const Text('Change server')),
            if (app.api.serverUrl.isEmpty)
              TextButton(
                onPressed: () async {
                  if (!await confirm(context, 'Start over with demo data?', 'Every booking, review and account you added on this phone is deleted.', 'Start over')) return;
                  await app.api.local.reset();
                  await app.logOut();
                  await app.loadServices();
                },
                child: const Text('Start over with demo data'),
              ),
            const SizedBox(height: 18),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: ink), onPressed: app.logOut, child: const Text('Log out')),
          ]);
        },
      );
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog();
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _name = TextEditingController(text: app.user?.name), _phone = TextEditingController(text: app.user?.phone);
  Map<String, String> _errors = {};

  Future<void> _save() async {
    try {
      final data = await app.api.put('/auth/me', {'name': _name.text, 'phone': _phone.text});
      app.setUser(Json.from(data['user'] as Map));
      if (mounted) Navigator.pop(context);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errors = error.fields.isEmpty ? {'name': error.message} : error.fields);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Your details', style: title(21)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Field('Full name', _name, error: _errors['name']),
            Field('Mobile number', _phone, keyboard: TextInputType.phone, error: _errors['phone']),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Go back')), FilledButton(onPressed: _save, child: const Text('Save details'))],
      );
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog();
  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  final _url = TextEditingController(text: app.api.serverUrl.isEmpty ? 'http://10.0.2.2:5050' : app.api.serverUrl);
  String? _error;
  bool _busy = false;

  Future<void> _use(String url) async {
    setState(() { _busy = true; _error = null; });
    try {
      await app.useServer(url);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Change server', style: title(21)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Field('Server address', _url, keyboard: TextInputType.url, error: _error),
            const Text('Use 10.0.2.2 on the Android emulator, or the Wi-Fi address of your laptop on a real phone. You will be logged out.', style: TextStyle(color: soft, height: 1.45, fontSize: 14)),
          ]),
        ),
        actions: [
          if (app.api.serverUrl.isNotEmpty) TextButton(onPressed: _busy ? null : () => _use(''), child: const Text('Use this phone')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Go back')),
          FilledButton(onPressed: _busy ? null : () => _use(_url.text), child: Text(_busy ? 'Connecting' : 'Connect')),
        ],
      );
}
