import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'chamak.dart';
import 'local_server.dart';
import 'models.dart';
import 'my_screens.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

class CustomerHome extends StatelessWidget {
  const CustomerHome({super.key, required this.openSearch});
  final VoidCallback openSearch;

  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.zero, children: [
        ColoredBox(
          color: aqua,
          child: SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                child: Row(children: [
                  Expanded(child: Text('Hello, ${app.user?.firstName ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                  const Bell(),
                ]),
              ),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text('Clean home, without the phone calls', style: title(35))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Pressable(
                  onTap: openSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: ink, width: 2.5)),
                    child: const Row(children: [Icon(Icons.search_rounded), SizedBox(width: 10), Expanded(child: Text('Search cleaners, services or areas', style: TextStyle(color: soft, fontSize: 15.5)))]),
                  ),
                ),
              ),
              const MopFloor(),
            ]),
          ),
        ),
        Container(
          color: tealDeep, padding: const EdgeInsets.all(9),
          child: const Text('Tap the floor to drop mud. Chamak will mop it up.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('What we clean'),
            ListenableBuilder(listenable: app, builder: (context, _) => Column(children: [for (final s in app.services) _ServiceRow(s)])),
            SectionTitle('Top rated cleaners', action: 'See all', onAction: openSearch),
            Loader<List<Cleaner>>(
              load: () async => listOf((await app.api.get('/cleaners', {'limit': '3'}))['cleaners'], Cleaner.fromJson),
              builder: (context, cleaners, _) => Column(children: [
                for (final c in cleaners) CleanerCard(c, onTap: () => go(context, CleanerScreen(c.id))),
              ]),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ]);
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow(this.service);
  final Service service;
  @override
  Widget build(BuildContext context) => Panel(
        onTap: () => go(context, Scaffold(appBar: AppBar(title: Text(service.name)), body: SearchScreen(service: service.id, inside: true))),
        child: Row(children: [
          ServiceIcon(service.icon, size: 50),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(service.name, style: title(18)),
              const SizedBox(height: 2),
              Text(service.description, style: const TextStyle(color: soft, fontSize: 14, height: 1.35)),
              const SizedBox(height: 6),
              Text('from ${rs(service.basePrice)}, about ${service.blocks * 2} hours', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ]),
          ),
        ]),
      );
}

/* ---- Search and filters ---- */

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.service = '', this.inside = false});
  final String service;
  final bool inside; // true when it is opened from a service and already has a title bar
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _search = TextEditingController();
  late Map<String, String> _filters = {'service': widget.service};
  int get _count => _filters.entries.where((f) => f.key != 'sort' && f.value.isNotEmpty && !(widget.inside && f.key == 'service')).length;

  Map<String, String> get _query => {
        'limit': '24',
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        for (final f in _filters.entries) if (f.value.isNotEmpty) f.key: f.value,
      };

  Future<void> _openFilters() async {
    final next = await showModalBottomSheet<Map<String, String>>(
      context: context, isScrollControlled: true, backgroundColor: Colors.white, showDragHandle: true,
      builder: (_) => _FilterSheet(_filters),
    );
    if (next != null) setState(() => _filters = next);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: !widget.inside,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!widget.inside) ...[Text('Find a cleaner', style: title(29)), const SizedBox(height: 12)],
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _search, onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'Name, service or area', prefixIcon: Icon(Icons.search_rounded)),
                  ),
                ),
                const SizedBox(width: 10),
                Badge(
                  isLabelVisible: _count > 0, label: Text('$_count'), backgroundColor: danger,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: aqua, foregroundColor: ink, minimumSize: const Size(52, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    onPressed: _openFilters, tooltip: 'Filters', icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ]),
            ]),
          ),
          Expanded(
            child: Loader<List<Cleaner>>(
              key: ValueKey('$_query'),
              load: () async => listOf((await app.api.get('/cleaners', _query))['cleaners'], Cleaner.fromJson),
              builder: (context, cleaners, _) => cleaners.isEmpty
                  ? Empty(
                      mood: Mood.sad, title: 'No cleaner matches all of that', text: 'Try another date or a nearby area.', button: 'Clear search and filters',
                      onPressed: () => setState(() {
                        _search.clear();
                        _filters = {'service': widget.service};
                      }),
                    )
                  : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('${plural(cleaners.length, 'cleaner')} found', style: const TextStyle(color: soft))),
                      for (final c in cleaners)
                        CleanerCard(c, onTap: () => go(context, CleanerScreen(c.id, service: _filters['service'] ?? '', date: _filters['date'] ?? '', area: _filters['area'] ?? ''))),
                    ]),
            ),
          ),
        ]),
      );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.start);
  final Map<String, String> start;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _values = {...widget.start};

  Widget _group(String heading, String key, Map<String, String> options) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(heading, style: title(18))),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in options.entries) Pick(label: o.value, on: (_values[key] ?? '') == o.key, onTap: () => setState(() => _values[key] = o.key)),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _group('Sort by', 'sort', const {'': 'Best rated', 'price': 'Lowest price', 'experience': 'Most experienced'}),
                  _group('Service', 'service', {'': 'All', for (final s in app.services) s.id: s.name}),
                  _group('Area', 'area', {'': 'Any area', for (final a in app.areas) a: a}),
                  _group('Rating', 'rating', const {'': 'Any', '4.5': '4.5 and up', '4': '4 and up', '3': '3 and up'}),
                  _group('Free on', 'date', {'': 'Any day', for (var i = 0; i < 10; i++) addDays(todayPk(), i): i == 0 ? 'Today' : i == 1 ? 'Tomorrow' : shortDate(addDays(todayPk(), i))}),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, <String, String>{}), child: const Text('Clear all'))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, _values), child: const Text('Show cleaners'))),
              ]),
            ),
          ]),
        ),
      );
}

/* ---- One cleaner ---- */

class CleanerScreen extends StatelessWidget {
  const CleanerScreen(this.id, {super.key, this.service = '', this.date = '', this.area = ''});
  final String id, service, date, area;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Cleaner')),
        body: Loader<Json>(
          load: () => app.api.get('/cleaners/$id'),
          builder: (context, data, _) {
            final c = Cleaner.fromJson(data['cleaner']);
            final reviews = listOf(data['reviews'], Review.fromJson);
            return Column(children: [
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: [
                  Container(
                    color: aqua, padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                    child: Row(children: [
                      Face(name: c.name, look: c.look, size: 104),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.name, style: title(27)),
                          Stars(c.rating, c.reviewCount),
                          const SizedBox(height: 4),
                          const Row(children: [Icon(Icons.verified_rounded, color: teal, size: 18), SizedBox(width: 5), Text('Verified by MaidUp', style: TextStyle(fontWeight: FontWeight.w600))]),
                          Text('${plural(c.experience, 'year')} of experience, ${plural(c.jobsDone, 'job')} done', style: const TextStyle(color: soft, fontSize: 14)),
                        ]),
                      ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 18),
                      Text(c.bio, style: const TextStyle(fontSize: 16.5, height: 1.5)),
                      const SectionTitle('Services'),
                      for (final s in c.services)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(children: [
                            ServiceIcon(s.icon, size: 38),
                            const SizedBox(width: 12),
                            Expanded(child: Text('${s.name}\nabout ${s.blocks * 2} hours', style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600))),
                            Text(rs(s.basePrice), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      const SectionTitle('Works in'),
                      Wrap(spacing: 6, runSpacing: 6, children: [for (final a in c.areas) Tag(a)]),
                      const SectionTitle('Reviews'),
                      if (reviews.isEmpty) Text('${c.name} is new here. Be the first to leave a review.', style: const TextStyle(color: soft)),
                      for (final r in reviews)
                        Panel(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(r.customer, style: const TextStyle(fontWeight: FontWeight.w800))),
                              for (var i = 1; i <= 5; i++) Icon(i <= r.rating ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFD99A00), size: 19),
                            ]),
                            if (r.comment.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text(r.comment, style: const TextStyle(height: 1.45))),
                            Text('${r.service}, ${timeAgo(r.createdAt)}', style: const TextStyle(color: soft, fontSize: 13)),
                          ]),
                        ),
                      const SizedBox(height: 12),
                    ]),
                  ),
                ]),
              ),
              _BottomBar(
                label: 'from ${rs(c.startingPrice)}', button: 'Book now',
                onPressed: () => go(context, BookingScreen(c, service: service, date: date, area: area)),
              ),
            ]);
          },
        ),
      );
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.label, required this.button, required this.onPressed});
  final String label, button;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: line, width: 2))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              FilledButton(onPressed: onPressed, child: Text(button)),
            ]),
          ),
        ),
      );
}

/* ---- Booking in three steps ---- */

class BookingScreen extends StatefulWidget {
  const BookingScreen(this.cleaner, {super.key, this.service = '', this.date = '', this.area = ''});
  final Cleaner cleaner;
  final String service, date, area;
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  static const _headings = ['What needs cleaning?', 'When should we come?', 'Where is it?'];
  final _address = TextEditingController(), _notes = TextEditingController();
  late Service _service = widget.cleaner.services.firstWhere((s) => s.id == widget.service, orElse: () => widget.cleaner.services.first);
  late String _date = widget.date;
  late String _area = widget.cleaner.areas.contains(widget.area) ? widget.area : widget.cleaner.areas.length == 1 ? widget.cleaner.areas.first : '';
  String _start = '';
  final _extras = <String>{};
  LatLng? _pin;
  Map<String, String> _errors = {};
  int _step = 0;
  bool _busy = false;

  int get _total => _service.basePrice + app.extras.where((e) => _extras.contains(e.id)).fold(0, (sum, e) => sum + e.price);

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 1 && _start.isEmpty) {
      Sound.instance.oops();
      say(context, 'Choose a day and a time slot first.', bad: true);
      return;
    }
    if (_step < 2) {
      Sound.instance.pop();
      setState(() => _step++);
    } else {
      _confirm();
    }
  }

  Future<void> _confirm() async {
    setState(() { _busy = true; _errors = {}; });
    try {
      final data = await app.api.post('/bookings', {
        'cleaner': widget.cleaner.id, 'service': _service.id, 'date': _date, 'start': _start, 'extras': _extras.toList(), 'notes': _notes.text,
        'address': {'text': _address.text, 'area': _area, if (_pin != null) 'lat': _pin!.latitude, if (_pin != null) 'lng': _pin!.longitude},
      });
      Sound.instance.success();
      app.changed();
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => _SentScreen(Booking.fromJson(data['booking']))));
    } on ApiError catch (error) {
      Sound.instance.oops();
      if (!mounted) return;
      say(context, error.message, bad: true);
      setState(() {
        _errors = error.fields;
        if (error.status == 409) { _step = 1; _start = ''; } // the slot is gone, choose again
      });
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _step--);
        },
        child: Scaffold(
          appBar: AppBar(title: Text('Book ${widget.cleaner.name}')),
          body: Column(children: [
            Container(
              color: aqua, padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300), height: 7, margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(color: i <= _step ? teal : Colors.white, borderRadius: BorderRadius.circular(9)),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: ListView(
                  key: ValueKey(_step), padding: const EdgeInsets.all(20),
                  children: [Text(_headings[_step], style: title(26)), const SizedBox(height: 16), ...[_what, _when, _where][_step]()],
                ),
              ),
            ),
            _BottomBar(label: rs(_total), button: _busy ? 'Sending' : _step < 2 ? 'Next' : 'Confirm booking', onPressed: _busy ? null : _next),
          ]),
        ),
      );

  List<Widget> _what() => [
        for (final s in widget.cleaner.services)
          Panel(
            color: s.id == _service.id ? aqua : Colors.white,
            onTap: () => setState(() { _service = s; _start = ''; }),
            child: Row(children: [
              ServiceIcon(s.icon, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text('${s.name}\nabout ${s.blocks * 2} hours', style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600))),
              Text(rs(s.basePrice), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              Icon(s.id == _service.id ? Icons.check_circle_rounded : Icons.circle_outlined, color: teal),
            ]),
          ),
        const SectionTitle('Extras'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in app.extras)
            Pick(label: e.name, small: rs(e.price), on: _extras.contains(e.id), onTap: () => setState(() => _extras.contains(e.id) ? _extras.remove(e.id) : _extras.add(e.id))),
        ]),
      ];

  List<Widget> _when() => [
        Loader<List<Day>>(
          key: ValueKey(_service.id),
          load: () async => listOf((await app.api.get('/cleaners/${widget.cleaner.id}/availability', {'service': _service.id}))['calendar'], Day.fromJson),
          builder: (context, days, _) {
            final chosen = days.where((d) => d.date == _date).firstOrNull;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(monthName(days.first.date) == monthName(days.last.date) ? monthName(days.first.date) : '${monthName(days.first.date)} to ${monthName(days.last.date)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 6, crossAxisSpacing: 6,
                children: [
                  for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) Center(child: Text(d, style: const TextStyle(color: soft, fontSize: 12.5, fontWeight: FontWeight.w700))),
                  for (var i = 0; i < weekdayIndex(days.first.date); i++) const SizedBox.shrink(),
                  for (final d in days) _dayButton(d),
                ],
              ),
              const SizedBox(height: 18),
              if (chosen == null)
                const Text('Choose a day to see the free times.', style: TextStyle(color: soft))
              else ...[
                Text(longDate(chosen.date), style: title(19)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in chosen.slots) Pick(label: s.label, on: _start == s.start, onTap: s.free ? () => setState(() => _start = s.start) : null),
                ]),
              ],
            ]);
          },
        ),
      ];

  Widget _dayButton(Day d) {
    final on = d.date == _date;
    return Semantics(
      label: '${longDate(d.date)}${d.isFree ? '' : ', not available'}',
      child: Pressable(
        onTap: d.isFree ? () => setState(() { _date = d.date; _start = ''; }) : null,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? teal : d.isFree ? foam : null, borderRadius: BorderRadius.circular(12)),
          child: Text('${dayNumber(d.date)}', style: TextStyle(
            fontWeight: d.isFree ? FontWeight.w800 : FontWeight.w400, color: on ? Colors.white : d.isFree ? ink : const Color(0xFF8AA3A6),
            decoration: d.isFree ? null : TextDecoration.lineThrough,
          )),
        ),
      ),
    );
  }

  List<Widget> _where() => [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 220,
            child: ColoredBox(
              color: const Color(0xFFDDEBE8),
              child: FlutterMap(
                options: MapOptions(initialCenter: _pin ?? const LatLng(33.7715, 72.7511), initialZoom: 13, onTap: (_, point) {
                  Sound.instance.pop();
                  setState(() => _pin = point);
                }),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'pk.maidup.app'),
                  if (_pin != null)
                    MarkerLayer(markers: [Marker(point: _pin!, width: 48, height: 48, alignment: Alignment.topCenter, child: const Icon(Icons.location_on_rounded, color: danger, size: 48))]),
                  const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          child: Text(_pin == null ? 'Tap the map to drop a pin on your home.' : 'Pin saved. Tap again to move it.', style: const TextStyle(color: soft, fontSize: 13.5)),
        ),
        Field('Full address', _address, hint: 'House 14, Street 6', error: _errors['address.text']),
        const Text('Area', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final a in widget.cleaner.areas) Pick(label: a, on: _area == a, onTap: () => setState(() { _area = a; _errors = {..._errors}..remove('address.area'); }))]),
        if (_errors['address.area'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errors['address.area']!, style: const TextStyle(color: danger, fontSize: 13))),
        const SizedBox(height: 18),
        Field('Notes for the cleaner (optional)', _notes, hint: 'Gate code, pets, where to park', lines: 2),
        Panel(
          color: foam,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your booking', style: title(19)),
            const SizedBox(height: 6),
            Text('${_service.name}\n${longDate(_date)}, ${blockLabel(_start, _service.blocks)}${_extras.isEmpty ? '' : '\nExtras: ${app.extras.where((e) => _extras.contains(e.id)).map((e) => e.name).join(', ')}'}', style: const TextStyle(height: 1.5)),
            const SizedBox(height: 6),
            const Text('Pay in cash after the visit. You can cancel for free until the work starts.', style: TextStyle(color: soft, fontSize: 13.5, height: 1.4)),
          ]),
        ),
      ];
}

class _SentScreen extends StatelessWidget {
  const _SentScreen(this.booking);
  final Booking booking;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: aqua,
        body: Stack(children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Chamak(mood: Mood.cheer, size: 210),
                const SizedBox(height: 22),
                Text('Request sent!', style: title(38)),
                const SizedBox(height: 10),
                Text('${booking.cleanerName} has your request for ${longDate(booking.date)}, ${booking.slotLabel}. You will see the answer under Bookings.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16.5, height: 1.5)),
                const SizedBox(height: 26),
                FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Done')),
              ]),
            ),
          ),
          const Positioned.fill(child: Confetti()),
        ]),
      );
}
