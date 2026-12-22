import 'package:flutter/material.dart';

import 'chamak.dart';
import 'local_server.dart';
import 'models.dart';
import 'my_screens.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

Future<Profile> _loadProfile() async => Profile.fromJson((await app.api.get('/cleaners/me/profile'))['profile']);

/// Tells a cleaner what is still missing before customers can book.
class _ProfileNotice extends StatelessWidget {
  const _ProfileNotice();
  @override
  Widget build(BuildContext context) => Loader<Profile>(
        load: _loadProfile,
        builder: (context, p, _) {
          if (p.status == 'approved' && p.hasHours) return const SizedBox.shrink();
          final (mood, heading, text) = switch (p) {
            _ when p.status == 'approved' => (Mood.idle, 'Set your working hours', 'Customers cannot book you until you choose the times you work.'),
            _ when p.status == 'rejected' => (Mood.sad, 'Your profile needs changes', 'Update your details and save. Your profile then goes back to our team.'),
            _ when p.isEmpty => (Mood.wave, 'Welcome! Complete your profile', 'Add your services and areas, then set your working hours.'),
            _ => (Mood.sleep, 'Your profile is being checked', 'You get a notification once it is approved.'),
          };
          return Panel(
            color: const Color(0xFFFFF0B8),
            child: Row(children: [
              Chamak(mood: mood, size: 82),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(heading, style: title(18)), const SizedBox(height: 3), Text(text, style: const TextStyle(height: 1.4))])),
            ]),
          );
        },
      );
}

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  Future<void> _move(BuildContext context, Booking job, String step, String done) async {
    final ok = await attempt(context, () => app.api.patch('/bookings/${job.id}/$step'), done: done);
    if (ok) step == 'complete' ? Sound.instance.success() : Sound.instance.sparkle();
    app.changed();
  }

  Future<void> _decline(BuildContext context, Booking job) async {
    if (!await confirm(context, 'Decline this request?', '${job.customerName} will be asked to choose another cleaner. You cannot undo this.', 'Decline')) return;
    if (context.mounted) await _move(context, job, 'decline', 'Request declined.');
  }

  Future<void> _start(BuildContext context, Booking job) async {
    if (job.date.compareTo(todayPk()) > 0 &&
        !await confirm(context, 'Start before the booked day?', 'This job is booked for ${longDate(job.date)}. Start now only if ${job.customerName} agreed to it.', 'Start now')) {
      return;
    }
    if (context.mounted) await _move(context, job, 'start', 'Job started.');
  }

  @override
  Widget build(BuildContext context) => Loader<List<Booking>>(
        load: () async => listOf((await app.api.get('/bookings/mine'))['bookings'], Booking.fromJson),
        builder: (context, all, reload) {
          final soonest = all.reversed;
          final requests = soonest.where((b) => b.status == 'Pending').toList();
          final accepted = soonest.where((b) => b.status == 'Confirmed' || b.status == 'In Progress').toList();
          final past = all.where((b) => !b.isOpen).toList();
          final done = past.where((b) => b.status == 'Completed');
          return TabPage(heading: 'Hello, ${app.user?.firstName ?? ''}', reload: reload, children: [
            const _ProfileNotice(),
            Figures([('${requests.length}', 'new requests', requests.isNotEmpty), ('${accepted.length}', 'accepted jobs', false), ('${done.length}', 'jobs done', false), (rs(done.fold(0, (sum, b) => sum + b.totalPrice)), 'earned so far', false)]),
            const SectionTitle('New requests'),
            if (requests.isEmpty) const Text('No requests waiting. New ones show up here.', style: TextStyle(color: soft)),
            for (final job in requests)
              _JobCard(job, actions: [
                TextButton(style: TextButton.styleFrom(foregroundColor: danger), onPressed: () => _decline(context, job), child: const Text('Decline')),
                FilledButton(onPressed: () => _move(context, job, 'accept', 'Booking accepted.'), child: const Text('Accept')),
              ]),
            const SectionTitle('Accepted jobs'),
            if (accepted.isEmpty) const Text('Jobs you accept show up here.', style: TextStyle(color: soft)),
            for (final job in accepted)
              _JobCard(job, actions: [
                job.status == 'Confirmed'
                    ? FilledButton(onPressed: () => _start(context, job), child: const Text('Start job'))
                    : FilledButton(onPressed: () => _move(context, job, 'complete', 'Job completed. Well done!'), child: const Text('Mark as completed')),
              ]),
            if (past.isNotEmpty) const SectionTitle('Past jobs'),
            for (final job in past.take(20)) _JobCard(job),
          ]);
        },
      );
}

/// Number tiles, used by the cleaner and the admin.
class Figures extends StatelessWidget {
  const Figures(this.items, {super.key});
  final List<(String, String, bool)> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (value, label, hot) in items)
            Container(
              width: (box.maxWidth - 10) / 2, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(color: hot ? const Color(0xFFFFF0B8) : foam, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: title(25)), Text(label)]),
            ),
        ]),
      );
}

class _JobCard extends StatelessWidget {
  const _JobCard(this.job, {this.actions = const []});
  final Booking job;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(job.serviceName, style: title(19))), Status(job.status)]),
          Text('${shortDate(job.date)}, ${job.slotLabel}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5)),
          Text('${job.customerPhone.isEmpty ? job.customerName : '${job.customerName}, ${job.customerPhone}'}\n${job.address}, ${job.area}', style: const TextStyle(color: soft, height: 1.45)),
          if (job.extras.isNotEmpty) Text('Extras: ${job.extras.map((e) => e.name).join(', ')}', style: const TextStyle(color: soft, height: 1.45)),
          if (job.notes.isNotEmpty) Text('Note: ${job.notes}', style: const TextStyle(color: soft, height: 1.45)),
          const SizedBox(height: 8),
          Row(children: [Expanded(child: Text(rs(job.totalPrice), style: const TextStyle(fontWeight: FontWeight.w800))), ...actions]),
        ]),
      );
}

/* ---- Working hours ---- */

class HoursScreen extends StatelessWidget {
  const HoursScreen({super.key});
  @override
  Widget build(BuildContext context) => Loader<Profile>(load: _loadProfile, builder: (context, p, _) => _HoursForm(p));
}

class _HoursForm extends StatefulWidget {
  const _HoursForm(this.profile);
  final Profile profile;
  @override
  State<_HoursForm> createState() => _HoursFormState();
}

class _HoursFormState extends State<_HoursForm> {
  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  late final _week = {for (final e in widget.profile.availability.entries) e.key: e.value.toSet()};
  late final _daysOff = widget.profile.daysOff.where((d) => d.compareTo(todayPk()) >= 0).toSet();

  Future<void> _save() async {
    final ok = await attempt(context, () => app.api.put('/cleaners/me/availability', {
          'availability': {for (final e in _week.entries) e.key: e.value.toList()..sort()}, 'daysOff': _daysOff.toList()..sort(),
        }), done: 'Working hours saved.');
    if (ok) {
      Sound.instance.sparkle();
      app.changed();
    }
  }

  Future<void> _addDayOff() async {
    final today = DateTime.parse(todayPk());
    final day = await showDatePicker(context: context, initialDate: today, firstDate: today, lastDate: today.add(const Duration(days: 90)));
    if (day != null) setState(() => _daysOff.add(dateText(day)));
  }

  @override
  Widget build(BuildContext context) => TabPage(heading: 'Working hours', children: [
        const Text('Tap the times you can work. Jobs you already accepted stay as they are.', style: TextStyle(height: 1.45)),
        const SizedBox(height: 14),
        Row(children: [
          const SizedBox(width: 42),
          for (final s in LocalServer.starts) Expanded(child: Text(clock(int.parse(s.substring(0, 2))), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: soft))),
        ]),
        const SizedBox(height: 6),
        for (final (i, day) in Profile.weekdays.indexed)
          Row(children: [
            SizedBox(width: 42, child: Text(_names[i], style: const TextStyle(fontWeight: FontWeight.w700))),
            for (final s in LocalServer.starts)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Pressable(
                    onTap: () => setState(() => _week[day]!.contains(s) ? _week[day]!.remove(s) : _week[day]!.add(s)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160), height: 44, alignment: Alignment.center,
                      decoration: BoxDecoration(color: _week[day]!.contains(s) ? teal : Colors.white, borderRadius: BorderRadius.circular(11), border: Border.all(color: _week[day]!.contains(s) ? teal : const Color(0xFFA9CFC9), width: 1.5)),
                      child: _week[day]!.contains(s) ? const Icon(Icons.check_rounded, color: Colors.white, size: 21, semanticLabel: 'On') : const Text('Off', style: TextStyle(color: soft, fontSize: 13)),
                    ),
                  ),
                ),
              ),
          ]),
        SectionTitle('Days off', action: 'Add a day', onAction: _addDayOff),
        if (_daysOff.isEmpty) const Text('None planned.', style: TextStyle(color: soft)),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final d in _daysOff.toList()..sort()) Pick(label: shortDate(d), small: 'Tap to remove', on: true, onTap: () => setState(() => _daysOff.remove(d)))]),
        const SizedBox(height: 22),
        FilledButton(onPressed: _save, child: const Text('Save working hours')),
      ]);
}

/* ---- The cleaner's own profile ---- */

class CleanerFormScreen extends StatelessWidget {
  const CleanerFormScreen({super.key});
  @override
  Widget build(BuildContext context) => Loader<Profile>(load: _loadProfile, builder: (context, p, _) => _CleanerForm(p));
}

class _CleanerForm extends StatefulWidget {
  const _CleanerForm(this.profile);
  final Profile profile;
  @override
  State<_CleanerForm> createState() => _CleanerFormState();
}

class _CleanerFormState extends State<_CleanerForm> {
  late final _bio = TextEditingController(text: widget.profile.bio);
  late final _experience = TextEditingController(text: '${widget.profile.experience}');
  late final _services = widget.profile.services.toSet(), _areas = widget.profile.areas.toSet();
  late String _look = widget.profile.look;
  Map<String, String> _errors = {};

  Future<void> _save() async {
    setState(() => _errors = {});
    try {
      await app.api.put('/cleaners/me/profile', {
        'bio': _bio.text, 'experience': int.tryParse(_experience.text) ?? 0, 'look': _look, 'areas': _areas.toList(),
        'services': _services.where((id) => app.services.any((s) => s.id == id)).toList(),
      });
      Sound.instance.sparkle();
      app.changed();
      if (mounted) say(context, 'Profile saved.');
    } on ApiError catch (error) {
      Sound.instance.oops();
      if (!mounted) return;
      setState(() => _errors = error.fields);
      say(context, error.message, bad: true);
    }
  }

  Widget _picks(String heading, String key, Map<String, String> options, Set<String> chosen) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle(heading),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in options.entries) Pick(label: o.value, on: chosen.contains(o.key), onTap: () => setState(() => chosen.contains(o.key) ? chosen.remove(o.key) : chosen.add(o.key))),
        ]),
        if (_errors[key] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errors[key]!, style: const TextStyle(color: danger, fontWeight: FontWeight.w600))),
      ]);

  @override
  Widget build(BuildContext context) => TabPage(heading: 'My profile', children: [
        Center(child: Face(name: app.user?.name ?? '', look: _look, size: 116)),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final (look, label) in const [('dupatta', 'Dupatta'), ('bun', 'Bun'), ('short', 'Short hair'), ('cap', 'Cap')]) Pick(label: label, on: _look == look, onTap: () => setState(() => _look = look)),
        ]),
        const SizedBox(height: 18),
        Field('About you', _bio, lines: 4, hint: 'What you do best and how you work', error: _errors['bio']),
        Field('Years of experience', _experience, keyboard: TextInputType.number, error: _errors['experience']),
        _picks('Services you offer', 'services', {for (final s in app.services) s.id: s.name}, _services),
        _picks('Areas you work in', 'areas', {for (final a in app.areas) a: a}, _areas),
        const SizedBox(height: 24),
        FilledButton(onPressed: _save, child: const Text('Save profile')),
      ]);
}
