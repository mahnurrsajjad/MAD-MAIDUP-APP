import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'seed.dart';
import 'theme.dart';

class ApiError implements Exception {
  ApiError(this.status, this.message, [this.fields = const {}]);
  final int status;
  final String message;
  final Map<String, String> fields;
  @override
  String toString() => message;
}

/// The MaidUp backend, running inside the app.
///
/// It answers the same addresses with the same JSON as the Express backend in
/// the "backend" folder and keeps its data on the phone, so the app works
/// without internet. [Api] decides which of the two is used.
class LocalServer {
  static const _key = 'maidup-db-1';
  static const starts = ['09:00', '11:00', '13:00', '15:00', '17:00'];
  static const windowDays = 30;
  final _random = Random();
  late Json _db;

  Future<void> open() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    if (saved == null) {
      await reset();
    } else {
      _db = jsonDecode(saved);
    }
  }

  Future<void> reset() async {
    _db = buildSeed(makePassword: _makePassword, slotKeys: _slotKeys);
    for (final p in _all('profiles')) {
      _refreshRating(p['user']);
    }
    await _save();
  }

  Future<void> _save() async => (await SharedPreferences.getInstance()).setString(_key, jsonEncode(_db));

  /* ---- Small database helpers ---- */

  List<Json> _all(String name) => (_db[name] as List).cast<Json>();
  Json? _find(String name, bool Function(Json) test) {
    for (final item in _all(name)) {
      if (test(item)) return item;
    }
    return null;
  }

  Json _insert(String name, Json item) {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = <String, dynamic>{'_id': '${DateTime.now().microsecondsSinceEpoch}${_random.nextInt(9999)}', 'createdAt': now, ...item};
    (_db[name] as List).add(row);
    return row;
  }

  Json _user(dynamic id) => _find('users', (u) => u['_id'] == id) ?? {'_id': id, 'name': 'Deleted user', 'phone': ''};
  Json _profile(dynamic userId) =>
      _find('profiles', (p) => p['user'] == userId) ?? (throw ApiError(404, 'That cleaner was not found.'));
  Json _public(Json u) => {for (final k in ['_id', 'name', 'email', 'phone', 'role', 'isBlocked', 'createdAt']) k: u[k], 'id': u['_id']};

  /* ---- Passwords are never stored, only a salted hash ---- */

  static String _makePassword(String plain, String salt) => '$salt:${sha256.convert(utf8.encode('$salt$plain'))}';
  String _newPassword(String plain) => _makePassword(plain, '${_random.nextInt(1 << 31)}');
  bool _checkPassword(String plain, String saved) => _makePassword(plain, saved.split(':').first) == saved;

  /* ---- Requests ---- */

  Future<Json> handle(String method, String path, {Map<String, String> query = const {}, Json body = const {}, String? token}) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    _closeOldRequests();
    // Copies the answer, so screens can never change the database by accident.
    final answer = jsonDecode(jsonEncode(_route(method, path.split('/').sublist(1), query, body, token))) as Json;
    if (method != 'GET') await _save();
    return answer;
  }

  Json _me(String? token, [List<String>? roles]) {
    final user = token == null ? null : _find('users', (u) => 'local-${u['_id']}' == token);
    if (user == null) throw ApiError(401, 'Please log in first.');
    if (user['isBlocked'] == true) throw ApiError(403, 'This account has been blocked. Please contact MaidUp.');
    if (roles != null && !roles.contains(user['role'])) throw ApiError(403, 'Your account does not have access to this.');
    return user;
  }

  Json _route(String method, List<String> p, Map<String, String> q, Json b, String? token) {
    final at = '$method ${p.first}${p.length > 1 && !RegExp(r'\d').hasMatch(p[1]) ? '/${p[1]}' : p.length > 1 ? '/:id' : ''}'
        '${p.length > 2 ? '/${RegExp(r'\d').hasMatch(p[2]) ? ':id' : p[2]}' : ''}${p.length > 3 ? '/${p[3]}' : ''}';
    Json me(List<String> roles) => _me(token, roles);
    switch (at) {
      case 'GET config':
        return {'areas': seedAreas, 'extras': seedExtras, 'blockStarts': starts, 'bookingWindowDays': windowDays, 'demoLogins': demoLogins};
      case 'POST auth/register':
        return _register(b);
      case 'POST auth/login':
        final user = _find('users', (u) => u['email'] == '${b['email']}'.trim().toLowerCase());
        if (user == null || !_checkPassword('${b['password']}', user['password'])) throw ApiError(401, 'Email or password is not correct.');
        _me('local-${user['_id']}');
        return {'token': 'local-${user['_id']}', 'user': _public(user)};
      case 'POST auth/reset-with-phone':
        return _resetPassword(b);
      case 'GET auth/me':
        return {'user': _public(_me(token))};
      case 'PUT auth/me':
        final user = _me(token);
        _check({'name': _nameError(b['name']), 'phone': _phoneError(b['phone'])});
        user['name'] = '${b['name']}'.trim();
        user['phone'] = _cleanPhone(b['phone']);
        return {'user': _public(user)};

      case 'GET services':
        return {'services': _all('services').where((s) => s['isActive'] == true).toList()};
      case 'GET services/all':
        me(['admin']);
        return {'services': _all('services')};
      case 'POST services':
        me(['admin']);
        return {'service': _insert('services', _checkedService(b))};
      case 'PUT services/:id':
        me(['admin']);
        final service = _find('services', (s) => s['_id'] == p[1]) ?? (throw ApiError(404, 'That service was not found.'));
        service.addAll(_checkedService(b, p[1]));
        return {'service': service};

      case 'GET cleaners':
        return _listCleaners(q);
      case 'GET cleaners/me/profile':
        return {'profile': _profile(me(['cleaner'])['_id'])};
      case 'PUT cleaners/me/profile':
        return _saveProfile(_profile(me(['cleaner'])['_id']), b);
      case 'PUT cleaners/me/availability':
        final profile = _profile(me(['cleaner'])['_id']);
        profile['availability'] = b['availability'];
        profile['daysOff'] = (texts(b['daysOff']).where((d) => d.compareTo(todayPk()) >= 0).toSet().toList()..sort());
        return {'profile': profile};
      case 'GET cleaners/:id':
        final profile = _approved(p[1]);
        final reviews = _all('reviews').where((r) => r['cleaner'] == p[1]).toList()
          ..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
        return {
          'cleaner': _publicCleaner(profile),
          'reviews': [
            for (final r in reviews)
              {
                'rating': r['rating'], 'comment': r['comment'], 'createdAt': r['createdAt'],
                'customer': '${_user(r['customer'])['name']}'.split(' ').first,
                'service': _find('bookings', (x) => x['_id'] == r['booking'])?['serviceName'],
              },
          ],
        };
      case 'GET cleaners/:id/availability':
        final profile = _approved(p[1]);
        final service = _find('services', (s) => s['_id'] == q['service']);
        final count = (service?['blocks'] as num? ?? 1).toInt();
        return {
          'calendar': [
            for (var i = 0; i < windowDays; i++) _day(profile, addDays(todayPk(), i), count),
          ],
        };

      case 'POST bookings':
        return {'booking': _createBooking(me(['customer']), b)};
      case 'GET bookings/mine':
        final user = me(['customer', 'cleaner']);
        final mine = _all('bookings').where((x) => x[user['role']] == user['_id']).toList()..sort(_latestFirst);
        return {'bookings': [for (final x in mine) _bookingView(x)]};
      case 'PATCH bookings/:id/accept':
        return _step(me(['cleaner']), p[1], 'Pending', 'Confirmed');
      case 'PATCH bookings/:id/decline':
        return _step(me(['cleaner']), p[1], 'Pending', 'Declined');
      case 'PATCH bookings/:id/start':
        return _step(me(['cleaner']), p[1], 'Confirmed', 'In Progress');
      case 'PATCH bookings/:id/complete':
        final cleaner = me(['cleaner']);
        final answer = _step(cleaner, p[1], 'In Progress', 'Completed');
        final profile = _profile(cleaner['_id']);
        profile['jobsDone'] = (profile['jobsDone'] as num) + 1;
        return answer;
      case 'PATCH bookings/:id/cancel':
        final user = me(['customer', 'admin']);
        final booking = _find('bookings', (x) => x['_id'] == p[1] && (user['role'] == 'admin' || x['customer'] == user['_id']));
        if (booking == null) throw ApiError(404, 'That booking was not found.');
        if (!['Pending', 'Confirmed'].contains(booking['status'])) throw _wrongStep(booking);
        booking['cancelledBy'] = user['role'];
        return _move(booking, 'Cancelled');
      case 'POST reviews':
        return _createReview(me(['customer']), b);

      case 'GET notifications':
        final user = _me(token);
        final mine = _all('notifications').where((n) => n['user'] == user['_id']).toList().reversed;
        return {'notifications': mine.take(20).toList(), 'unread': mine.where((n) => n['isRead'] != true).length};
      case 'PATCH notifications/read':
        final user = _me(token);
        for (final n in _all('notifications')) {
          if (n['user'] == user['_id']) n['isRead'] = true;
        }
        return {'unread': 0};

      case 'GET admin/summary':
        me(['admin']);
        final bookings = _all('bookings');
        final profiles = _all('profiles');
        return {
          'customers': _all('users').where((u) => u['role'] == 'customer').length,
          'cleaners': profiles.where((x) => x['status'] == 'approved').length,
          'waiting': profiles.where((x) => x['status'] == 'pending' && (x['services'] as List).isNotEmpty).length,
          'bookings': bookings.length,
          'open': bookings.where((x) => ['Pending', 'Confirmed', 'In Progress'].contains(x['status'])).length,
          'completedValue': bookings.where((x) => x['status'] == 'Completed').fold<num>(0, (sum, x) => sum + (x['totalPrice'] as num)),
        };
      case 'GET admin/cleaners':
        me(['admin']);
        return {
          'cleaners': [
            for (final x in _all('profiles').reversed)
              {...x, 'user': _public(_user(x['user'])), 'services': _all('services').where((s) => (x['services'] as List).contains(s['_id'])).toList()},
          ],
        };
      case 'PATCH admin/cleaners/:id/status':
        me(['admin']);
        return _setCleanerStatus(_profile(p[2]), '${b['status']}');
      case 'GET admin/bookings':
        me(['admin']);
        final list = _all('bookings').where((x) => (q['status'] ?? '').isEmpty || x['status'] == q['status']).toList()..sort(_latestFirst);
        return {'bookings': [for (final x in list) _bookingView(x)]};
      case 'GET admin/users':
        me(['admin']);
        return {'users': [for (final u in _all('users').reversed) _public(u)]};
      case 'PATCH admin/users/:id/block':
        me(['admin']);
        final user = _user(p[2]);
        if (user['role'] == 'admin') throw ApiError(409, 'Admin accounts cannot be blocked.');
        user['isBlocked'] = b['isBlocked'] == true;
        return {'user': _public(user)};
    }
    throw ApiError(404, 'That address does not exist: $at');
  }

  /* ---- Checking what people type ---- */

  void _check(Map<String, String?> errors) {
    final wrong = {for (final e in errors.entries) if (e.value != null) e.key: e.value!};
    if (wrong.isNotEmpty) throw ApiError(422, 'Please check the highlighted fields.', wrong);
  }

  String? _nameError(dynamic v) => '${v ?? ''}'.trim().length < 2 ? 'Enter your full name.' : null;
  String _cleanPhone(dynamic v) => '${v ?? ''}'.replaceAll(RegExp(r'[\s-]'), '');
  String? _phoneError(dynamic v) => RegExp(r'^(\+92|0)3\d{9}$').hasMatch(_cleanPhone(v)) ? null : 'Enter a mobile number like 0300 1234567.';
  String? _passwordError(dynamic v) {
    final text = '${v ?? ''}';
    if (text.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(text)) return 'Add at least one letter.';
    return RegExp(r'\d').hasMatch(text) ? null : 'Add at least one number.';
  }

  Json _register(Json b) {
    final email = '${b['email'] ?? ''}'.trim().toLowerCase();
    _check({
      'name': _nameError(b['name']),
      'email': !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
          ? 'Enter an email like name@example.com.'
          : _find('users', (u) => u['email'] == email) != null ? 'An account with this email already exists. Try logging in.' : null,
      'phone': _phoneError(b['phone']),
      'password': _passwordError(b['password']),
    });
    final role = b['role'] == 'cleaner' ? 'cleaner' : 'customer'; // admins can never register here
    final user = _insert('users', {
      'name': '${b['name']}'.trim(), 'email': email, 'phone': _cleanPhone(b['phone']), 'role': role,
      'isBlocked': false, 'password': _newPassword('${b['password']}'),
    });
    if (role == 'cleaner') {
      _insert('profiles', {
        'user': user['_id'], 'bio': '', 'experience': 0, 'services': <String>[], 'areas': <String>[],
        'availability': {for (final d in Profile.weekdays) d: <String>[]}, 'daysOff': <String>[],
        'averageRating': 0, 'reviewCount': 0, 'jobsDone': 0, 'status': 'pending', 'look': 'cap',
      });
    }
    return {'token': 'local-${user['_id']}', 'user': _public(user)};
  }

  Json _resetPassword(Json b) {
    _check({'password': _passwordError(b['password'])});
    final user = _find('users', (u) => u['email'] == '${b['email']}'.trim().toLowerCase() && u['phone'] == _cleanPhone(b['phone']));
    if (user == null) throw ApiError(404, 'No account has this email and mobile number together.');
    user['password'] = _newPassword('${b['password']}');
    return {'message': 'Password changed. You can log in now.'};
  }

  Json _checkedService(Json b, [String? id]) {
    final name = '${b['name'] ?? ''}'.trim();
    final description = '${b['description'] ?? ''}'.trim();
    final price = int.tryParse('${b['basePrice']}') ?? 0;
    _check({
      'name': name.length < 2
          ? 'Enter a name.'
          : _find('services', (s) => s['_id'] != id && '${s['name']}'.toLowerCase() == name.toLowerCase()) != null ? 'A service with this name already exists.' : null,
      'description': description.length < 10 ? 'Use at least 10 characters.' : null,
      'basePrice': price < 100 || price > 100000 ? 'Enter a price from Rs 100 to Rs 100,000.' : null,
    });
    return {
      'name': name, 'description': description, 'basePrice': price, 'blocks': int.parse('${b['blocks']}'),
      'icon': b['icon'] ?? 'other', 'isActive': b['isActive'] != false,
    };
  }

  Json _saveProfile(Json profile, Json b) {
    _check({
      'bio': '${b['bio'] ?? ''}'.trim().length < 20 ? 'Write at least 20 characters.' : null,
      'services': texts(b['services']).isEmpty ? 'Choose at least one service.' : null,
      'areas': texts(b['areas']).isEmpty ? 'Choose at least one area.' : null,
    });
    profile.addAll({
      'bio': '${b['bio']}'.trim(), 'experience': int.tryParse('${b['experience']}') ?? 0,
      'services': texts(b['services']), 'areas': texts(b['areas']), 'look': b['look'],
    });
    if (profile['status'] == 'rejected') profile['status'] = 'pending'; // back in the queue
    return {'profile': profile};
  }

  Json _setCleanerStatus(Json profile, String status) {
    final approved = status == 'approved';
    if (approved && ((profile['services'] as List).isEmpty || (profile['areas'] as List).isEmpty)) {
      throw ApiError(409, 'This cleaner has not completed the profile yet.');
    }
    profile['status'] = status;
    _notify(profile['user'], approved ? 'You are approved!' : 'Your profile needs changes',
        approved ? 'Customers can now find and book you on MaidUp.' : 'Update your details and save to send your profile again.');
    return {'profile': profile};
  }

  /* ---- Cleaners and free times ---- */

  Json _approved(String userId) {
    final profile = _find('profiles', (x) => x['user'] == userId && x['status'] == 'approved');
    if (profile == null || _user(userId)['isBlocked'] == true) throw ApiError(404, 'This cleaner is not on MaidUp any more.');
    return profile;
  }

  Json _publicCleaner(Json x) {
    final services = _all('services').where((s) => s['isActive'] == true && (x['services'] as List).contains(s['_id'])).toList();
    return {
      ...x, 'id': x['user'], 'name': _user(x['user'])['name'], 'services': services,
      'startingPrice': services.isEmpty ? null : services.map((s) => (s['basePrice'] as num).toInt()).reduce(min),
    };
  }

  Json _listCleaners(Map<String, String> q) {
    String get(String key) => q[key] ?? '';
    final words = get('search').toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final found = [
      for (final x in _all('profiles'))
        if (x['status'] == 'approved' && _user(x['user'])['isBlocked'] != true) _publicCleaner(x),
    ].where((c) {
      if (c['startingPrice'] == null) return false;
      final services = (c['services'] as List).cast<Json>();
      if (get('service').isNotEmpty && !services.any((s) => s['_id'] == get('service'))) return false;
      if (get('area').isNotEmpty && !(c['areas'] as List).contains(get('area'))) return false;
      if ((c['averageRating'] as num) < (num.tryParse(get('rating')) ?? 0)) return false;
      final text = '${c['name']} ${c['bio']} ${c['areas']} ${services.map((s) => s['name'])}'.toLowerCase();
      if (!words.every(text.contains)) return false;
      if (get('date').isEmpty) return true;
      final lengths = services.where((s) => get('service').isEmpty || s['_id'] == get('service')).map((s) => (s['blocks'] as num).toInt());
      return _openStarts(c, get('date'), lengths.reduce(min)).isNotEmpty;
    }).toList();
    num of(Json c, String key) => c[key] as num;
    found.sort((a, b) => switch (get('sort')) {
          'price' => of(a, 'startingPrice').compareTo(of(b, 'startingPrice')),
          'experience' => of(b, 'experience').compareTo(of(a, 'experience')),
          _ => of(b, 'averageRating') != of(a, 'averageRating')
              ? of(b, 'averageRating').compareTo(of(a, 'averageRating'))
              : of(b, 'reviewCount').compareTo(of(a, 'reviewCount')),
        });
    final limit = int.tryParse(get('limit')) ?? 24;
    return {'cleaners': found.take(limit).toList(), 'total': found.length};
  }

  static DateTime _startsAt(String date, String start) => DateTime.parse('${date}T$start:00+05:00');

  /// The two-hour blocks a visit needs, for example ["2026-12-25#09:00", "2026-12-25#11:00"].
  static List<String> _slotKeys(String date, String start, int count) {
    final first = starts.indexOf(start);
    if (first < 0 || first + count > starts.length) return [];
    return [for (final s in starts.sublist(first, first + count)) '$date#$s'];
  }

  List<String> _openStarts(Json profile, String date, int count) {
    if ((profile['daysOff'] as List).contains(date)) return [];
    final working = texts((profile['availability'] as Map)[Profile.weekdays[weekdayIndex(date)]]);
    final taken = <String>{
      for (final b in _all('bookings'))
        if (b['cleaner'] == profile['user'] && !['Declined', 'Cancelled'].contains(b['status'])) ...texts(b['slotKeys']),
    };
    return [
      for (final start in starts)
        if (_slotKeys(date, start, count) case final keys
            when keys.isNotEmpty &&
                keys.every((k) => working.contains(k.split('#').last) && !taken.contains(k)) &&
                _startsAt(date, start).isAfter(DateTime.now()))
          start,
    ];
  }

  Json _day(Json profile, String date, int count) {
    final open = _openStarts(profile, date, count);
    return {
      'date': date,
      'slots': [
        for (final s in starts)
          if (_slotKeys(date, s, count).isNotEmpty) {'start': s, 'label': blockLabel(s, count), 'free': open.contains(s)},
      ],
    };
  }

  /* ---- Bookings ---- */

  Json _createBooking(Json customer, Json b) {
    final profile = _approved('${b['cleaner']}');
    final service = _find('services', (s) => s['_id'] == b['service'] && s['isActive'] == true && (profile['services'] as List).contains(s['_id']));
    final address = Json.from(b['address'] as Map);
    _check({
      'service': service == null ? 'This cleaner does not offer that service.' : null,
      'address.text': '${address['text'] ?? ''}'.trim().length < 8 ? 'Enter your house or office number and street.' : null,
      'address.area': !(profile['areas'] as List).contains(address['area']) ? 'Choose an area where this cleaner works.' : null,
    });
    final date = '${b['date']}', start = '${b['start']}', count = (service!['blocks'] as num).toInt();
    // No double booking: the time must still be free at this moment.
    if (!_openStarts(profile, date, count).contains(start)) {
      throw ApiError(409, 'Someone just booked this time. Please choose another slot.');
    }
    // The price always comes from here, never from the screen.
    final extras = seedExtras.where((e) => texts(b['extras']).contains(e['id'])).toList();
    final booking = _insert('bookings', {
      'customer': customer['_id'], 'cleaner': profile['user'], 'service': service['_id'], 'serviceName': service['name'],
      'date': date, 'start': start, 'slotLabel': blockLabel(start, count), 'slotKeys': _slotKeys(date, start, count),
      'address': address, 'notes': b['notes'] ?? '', 'extras': extras,
      'totalPrice': (service['basePrice'] as num) + extras.fold<num>(0, (sum, e) => sum + (e['price'] as num)),
      'status': 'Pending', 'isReviewed': false,
    });
    _notify(customer['_id'], 'Booking request sent', '${_user(profile['user'])['name']} has your request for ${service['name']}.');
    _notify(profile['user'], 'New booking request', '${customer['name']} wants ${service['name']} on ${longDate(date)}, ${booking['slotLabel']}.');
    return _bookingView(booking);
  }

  int _latestFirst(Json a, Json b) => '${b['date']}${b['start']}'.compareTo('${a['date']}${a['start']}');

  Json _bookingView(Json x) {
    // Phone numbers are shared only while a visit is agreed and still open.
    final showPhone = ['Confirmed', 'In Progress'].contains(x['status']);
    Json person(dynamic id) => {'_id': id, 'name': _user(id)['name'], if (showPhone) 'phone': _user(id)['phone']};
    return {...x, 'customer': person(x['customer']), 'cleaner': {...person(x['cleaner']), 'look': _profile(x['cleaner'])['look']}};
  }

  ApiError _wrongStep(Json booking) => ApiError(409, 'This booking is already ${'${booking['status']}'.toLowerCase()}.');

  Json _step(Json cleaner, String id, String from, String to) {
    final booking = _find('bookings', (x) => x['_id'] == id && x['cleaner'] == cleaner['_id']);
    if (booking == null) throw ApiError(404, 'That booking was not found.');
    if (booking['status'] != from) throw _wrongStep(booking);
    return _move(booking, to);
  }

  Json _move(Json x, String status) {
    x['status'] = status;
    final cleaner = _user(x['cleaner'])['name'], service = x['serviceName'];
    final (title, message) = switch (status) {
      'Confirmed' => ('Your booking is confirmed', '$cleaner accepted your $service booking.'),
      'Declined' => ('Your cleaner is not available', '$cleaner could not take this booking. You can choose another cleaner.'),
      'In Progress' => ('Cleaning has started', '$cleaner started your $service.'),
      'Completed' => ('All clean!', '$cleaner finished your $service. Tell others how it went.'),
      _ => ('Booking cancelled', 'Your $service booking on ${longDate(x['date'])} was cancelled.'),
    };
    _notify(x['customer'], title, message);
    if (status == 'Cancelled') _notify(x['cleaner'], title, 'The $service booking on ${longDate(x['date'])} was cancelled. That time is free again.');
    return {'booking': _bookingView(x)};
  }

  /// Requests that nobody answered before their start time are closed.
  void _closeOldRequests() {
    for (final x in _all('bookings')) {
      if (x['status'] == 'Pending' && _startsAt(x['date'], x['start']).isBefore(DateTime.now())) {
        x['cancelledBy'] = 'system';
        _move(x, 'Cancelled');
      }
    }
  }

  Json _createReview(Json customer, Json b) {
    final booking = _find('bookings', (x) => x['_id'] == b['booking'] && x['customer'] == customer['_id']);
    if (booking == null) throw ApiError(404, 'That booking was not found.');
    if (booking['status'] != 'Completed') throw ApiError(409, 'You can review a booking once it is completed.');
    if (booking['isReviewed'] == true) throw ApiError(409, 'You already reviewed this booking.');
    final rating = (b['rating'] as num).toInt();
    final review = _insert('reviews', {
      'booking': booking['_id'], 'customer': customer['_id'], 'cleaner': booking['cleaner'], 'rating': rating, 'comment': '${b['comment'] ?? ''}'.trim(),
    });
    booking['isReviewed'] = true;
    _refreshRating(booking['cleaner']);
    _notify(booking['cleaner'], '${customer['name']} gave you ${plural(rating, 'star')}', review['comment'] == '' ? 'No comment was added.' : review['comment']);
    return {'review': review};
  }

  void _refreshRating(dynamic cleaner) {
    final ratings = [for (final r in _all('reviews')) if (r['cleaner'] == cleaner) (r['rating'] as num).toDouble()];
    final average = ratings.isEmpty ? 0.0 : ratings.reduce((a, b) => a + b) / ratings.length;
    _profile(cleaner).addAll({'averageRating': (average * 10).round() / 10, 'reviewCount': ratings.length});
  }

  void _notify(dynamic user, String title, String message) =>
      _insert('notifications', {'user': user, 'title': title, 'message': message, 'isRead': false});
}
