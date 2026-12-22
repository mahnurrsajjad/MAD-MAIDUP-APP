import 'package:flutter/material.dart';

import 'cleaner_screens.dart';
import 'local_server.dart';
import 'models.dart';
import 'my_screens.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

class AdminOverview extends StatelessWidget {
  const AdminOverview({super.key});

  Future<void> _decide(BuildContext context, Json user, String status) async {
    final ok = await attempt(context, () => app.api.patch('/admin/cleaners/${user['_id']}/status', {'status': status}), done: '${user['name']} is $status.');
    if (ok && status == 'approved') Sound.instance.success();
    app.changed();
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, List<Json>)>(
        load: () async => (await app.api.get('/admin/summary'), listOf((await app.api.get('/admin/cleaners'))['cleaners'], (j) => j)),
        builder: (context, data, reload) {
          final (s, cleaners) = data;
          final waiting = cleaners.where((c) => c['status'] == 'pending').toList();
          return TabPage(heading: 'Admin panel', reload: reload, children: [
            Figures([
              ('${s['waiting']}', 'to approve', (s['waiting'] as num) > 0), ('${s['cleaners']}', 'approved cleaners', false), ('${s['customers']}', 'customers', false),
              ('${s['open']}', 'open bookings', false), ('${s['bookings']}', 'bookings in total', false), (rs(s['completedValue'] as num), 'completed work', false),
            ]),
            const SectionTitle('Waiting for approval'),
            if (waiting.isEmpty) const Text('Everyone has been checked.', style: TextStyle(color: soft)),
            for (final c in waiting) _card(context, c),
            const SectionTitle('All other cleaners'),
            for (final c in cleaners.where((c) => c['status'] != 'pending')) _card(context, c),
          ]);
        },
      );

  Widget _card(BuildContext context, Json c) {
    final user = Json.from(c['user'] as Map);
    final ready = (c['services'] as List).isNotEmpty && (c['areas'] as List).isNotEmpty;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Face(name: '${user['name']}', look: '${c['look']}', size: 52),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${user['name']}', style: title(19)), Text('${plural((c['experience'] as num).toInt(), 'year')} of experience', style: const TextStyle(color: soft))])),
          Status('${c['status']}'),
        ]),
        const SizedBox(height: 8),
        Text(ready ? '${c['bio']}' : 'Has not completed the profile yet.', style: const TextStyle(height: 1.45)),
        if (ready) Text('${(c['services'] as List).map((s) => (s as Map)['name']).join(', ')}. Works in ${texts(c['areas']).join('; ')}.', style: const TextStyle(color: soft, fontSize: 13.5, height: 1.45)),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (ready && c['status'] != 'rejected')
            TextButton(style: TextButton.styleFrom(foregroundColor: danger), onPressed: () => _decide(context, user, 'rejected'), child: Text(c['status'] == 'approved' ? 'Remove approval' : 'Reject')),
          if (ready && c['status'] != 'approved') FilledButton(onPressed: () => _decide(context, user, 'approved'), child: const Text('Approve')),
        ]),
      ]),
    );
  }
}

class AdminServices extends StatelessWidget {
  const AdminServices({super.key});
  @override
  Widget build(BuildContext context) => Loader<List<Service>>(
        load: () async => listOf((await app.api.get('/services/all'))['services'], Service.fromJson),
        builder: (context, services, reload) {
          Future<void> edit([Service? s]) async {
            if (await showDialog<bool>(context: context, builder: (_) => _ServiceDialog(s)) == true) await reload();
          }

          return TabPage(heading: 'Services and prices', reload: reload, children: [
            for (final s in services)
              Panel(
                onTap: () => edit(s),
                child: Row(children: [
                  ServiceIcon(s.icon),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.name, style: title(18)), Text('${rs(s.basePrice)}, about ${s.blocks * 2} hours${s.isActive ? '' : ', hidden'}', style: const TextStyle(color: soft))])),
                  const Icon(Icons.edit_rounded, color: teal),
                ]),
              ),
            FilledButton(onPressed: edit, child: const Text('Add a service')),
          ]);
        },
      );
}

class _ServiceDialog extends StatefulWidget {
  const _ServiceDialog(this.service);
  final Service? service;
  @override
  State<_ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends State<_ServiceDialog> {
  late final _name = TextEditingController(text: widget.service?.name), _description = TextEditingController(text: widget.service?.description);
  late final _price = TextEditingController(text: '${widget.service?.basePrice ?? ''}');
  late int _blocks = widget.service?.blocks ?? 1;
  late String _icon = widget.service?.icon ?? 'other';
  late bool _shown = widget.service?.isActive ?? true;
  Map<String, String> _errors = {};

  Future<void> _save() async {
    final form = {'name': _name.text, 'description': _description.text, 'basePrice': int.tryParse(_price.text) ?? 0, 'blocks': _blocks, 'icon': _icon, 'isActive': _shown};
    try {
      final old = widget.service;
      await (old == null ? app.api.post('/services', form) : app.api.put('/services/${old.id}', form));
      Sound.instance.sparkle();
      await app.loadServices();
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (error) {
      if (mounted) setState(() => _errors = error.fields.isEmpty ? {'name': error.message} : error.fields);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(widget.service == null ? 'Add a service' : 'Edit service', style: title(21)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Field('Name', _name, error: _errors['name']),
            Field('Description', _description, lines: 3, error: _errors['description']),
            Field('Starting price (Rs)', _price, keyboard: TextInputType.number, error: _errors['basePrice']),
            const Text('Visit length', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [for (var i = 1; i <= 5; i++) Pick(label: '${i * 2} h', on: _blocks == i, onTap: () => setState(() => _blocks = i))]),
            const SizedBox(height: 14),
            const Text('Picture', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final icon in const ['home', 'office', 'deep', 'kitchen', 'bathroom', 'other'])
                Pressable(
                  onTap: () => setState(() => _icon = icon),
                  child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _icon == icon ? aqua : foam, borderRadius: BorderRadius.circular(12)), child: ServiceIcon(icon, size: 32)),
                ),
            ]),
            SwitchListTile(contentPadding: EdgeInsets.zero, activeTrackColor: teal, title: const Text('Show to customers'), value: _shown, onChanged: (v) => setState(() => _shown = v)),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Go back')), FilledButton(onPressed: _save, child: const Text('Save service'))],
      );
}

class AdminBookings extends StatefulWidget {
  const AdminBookings({super.key});
  @override
  State<AdminBookings> createState() => _AdminBookingsState();
}

class _AdminBookingsState extends State<AdminBookings> {
  String _status = '';

  Future<void> _cancel(BuildContext context, Booking b) async {
    if (!await confirm(context, 'Cancel this booking?', '${b.customerName} and ${b.cleanerName} will both be told that the visit is cancelled.', 'Cancel booking', cancel: 'Keep it')) return;
    if (!context.mounted) return;
    await attempt(context, () => app.api.patch('/bookings/${b.id}/cancel'), done: 'Booking cancelled.');
    app.changed();
  }

  @override
  Widget build(BuildContext context) => Loader<List<Booking>>(
        key: ValueKey(_status),
        load: () async => listOf((await app.api.get('/admin/bookings', {if (_status.isNotEmpty) 'status': _status}))['bookings'], Booking.fromJson),
        builder: (context, bookings, reload) => TabPage(heading: 'Bookings', reload: reload, children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final s in const ['', 'Pending', 'Confirmed', 'In Progress', 'Completed', 'Declined', 'Cancelled'])
                Padding(padding: const EdgeInsets.only(right: 8), child: Pick(label: s.isEmpty ? 'All' : s, on: _status == s, onTap: () => setState(() => _status = s))),
            ]),
          ),
          const SizedBox(height: 14),
          if (bookings.isEmpty) const Text('No bookings with this status.', style: TextStyle(color: soft)),
          for (final b in bookings)
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(b.serviceName, style: title(18))), Status(b.status)]),
                Text('${shortDate(b.date)}, ${b.slotLabel}\n${b.customerName} with ${b.cleanerName}\n${b.area}', style: const TextStyle(height: 1.45)),
                Row(children: [
                  Expanded(child: Text(rs(b.totalPrice), style: const TextStyle(fontWeight: FontWeight.w800))),
                  if (b.canCancel) TextButton(style: TextButton.styleFrom(foregroundColor: danger), onPressed: () => _cancel(context, b), child: const Text('Cancel')),
                ]),
              ]),
            ),
        ]),
      );
}

class AdminUsers extends StatelessWidget {
  const AdminUsers({super.key});
  @override
  Widget build(BuildContext context) => Loader<List<User>>(
        load: () async => listOf((await app.api.get('/admin/users'))['users'], User.fromJson),
        builder: (context, users, reload) {
          Future<void> block(User u) async {
            if (!u.isBlocked && !await confirm(context, 'Block ${u.name}?', 'They cannot use MaidUp until you unblock them.', 'Block user')) return;
            if (!context.mounted) return;
            await attempt(context, () => app.api.patch('/admin/users/${u.id}/block', {'isBlocked': !u.isBlocked}), done: '${u.name} is ${u.isBlocked ? 'unblocked' : 'blocked'}.');
            await reload();
          }

          return TabPage(heading: 'Users', reload: reload, children: [
            for (final u in users)
              Panel(
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(u.name, style: title(18)), Text('${u.role[0].toUpperCase()}${u.role.substring(1)}${u.isBlocked ? ', blocked' : ''}\n${u.email}\n${u.phone}', style: const TextStyle(color: soft, height: 1.45))])),
                  if (u.role != 'admin') TextButton(style: TextButton.styleFrom(foregroundColor: u.isBlocked ? teal : danger), onPressed: () => block(u), child: Text(u.isBlocked ? 'Unblock' : 'Block')),
                ]),
              ),
          ]);
        },
      );
}
