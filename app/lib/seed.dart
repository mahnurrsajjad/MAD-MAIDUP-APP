import 'models.dart';
import 'theme.dart';

// The demo data that the app starts with. Same people as in the backend folder.
const demoPassword = 'Maidup@123';
const demoLogins = [
  {'role': 'customer', 'email': 'customer@maidup.pk', 'password': demoPassword},
  {'role': 'cleaner', 'email': 'cleaner@maidup.pk', 'password': demoPassword},
  {'role': 'admin', 'email': 'admin@maidup.pk', 'password': demoPassword},
];

const seedAreas = [
  'Wah Cantt', 'Taxila', 'Hasan Abdal', 'Saddar, Rawalpindi', 'Bahria Town, Rawalpindi',
  'E-11, Islamabad', 'F-7, Islamabad', 'F-10, Islamabad', 'G-11, Islamabad', 'I-8, Islamabad',
];
const seedExtras = <Json>[
  {'id': 'fridge', 'name': 'Inside fridge', 'price': 500},
  {'id': 'oven', 'name': 'Inside oven', 'price': 600},
  {'id': 'balcony', 'name': 'Balcony', 'price': 400},
  {'id': 'ironing', 'name': 'Ironing (10 pieces)', 'price': 350},
  {'id': 'eco', 'name': 'Eco-friendly products', 'price': 300},
];

// name, icon, price, two-hour blocks, description, what is included
const _services = [
  ('Home cleaning', 'home', 2500, 1, 'A regular clean for every room, from dusting to mopped floors.', ['Dusting and wiping surfaces', 'Sweeping and mopping floors', 'Bathroom sanitising', 'Making beds and tidying']),
  ('Office cleaning', 'office', 3500, 2, 'Desks, meeting rooms and pantry cleaned around your working hours.', ['Wiping desks and keyboards', 'Meeting rooms and lobby', 'Pantry cleaning', 'Taking out the rubbish']),
  ('Deep cleaning', 'deep', 4500, 3, 'The corners a normal clean skips: behind furniture, grout, fans and cabinets.', ['Behind and under furniture', 'Scrubbing tiles and grout', 'Inside cabinets and drawers', 'Fans, vents and lights']),
  ('Kitchen cleaning', 'kitchen', 1800, 1, 'Grease off the stove, shine on the sink and clean cabinet fronts.', ['Degreasing the stove and hob', 'Polishing sink and taps', 'Wiping appliance fronts', 'Wiping cabinet fronts']),
  ('Bathroom cleaning', 'bathroom', 1500, 1, 'Descaled taps, scrubbed tiles and a floor you can walk on barefoot.', ['Descaling toilet and basin', 'Scrubbing shower and tiles', 'Polishing mirrors', 'Disinfecting the floor']),
];

const _full = ['09:00', '11:00', '13:00', '15:00', '17:00'];
const _morning = ['09:00', '11:00', '13:00'];
const _afternoon = ['13:00', '15:00', '17:00'];

// name, look, years, services, areas (positions in the lists above), hours, status, bio
const _cleaners = [
  ('Ayesha Khan', 'dupatta', 5, [0, 2, 3, 4], [0, 1, 2, 3], _full, 'approved', 'Five years of home and deep cleaning. I bring my own checklist and go through it with you before I leave.'),
  ('Sana Ali', 'bun', 4, [0, 3, 4], [6, 7, 8], _morning, 'approved', 'Kitchens are my favourite. I mostly work in apartments and I am quick without cutting corners.'),
  ('Nadia Ahmed', 'dupatta', 7, [0, 1, 2], [4, 3, 9], _full, 'approved', 'I look after a few family homes and two offices every week, and still have room for more.'),
  ('Bilal Hussain', 'cap', 6, [1, 2, 4], [5, 7, 8, 9], _full, 'approved', 'Office and deep cleaning with my own machine for floors. Early starts are no problem.'),
  ('Rabia Yousaf', 'bun', 2, [0, 4], [0, 2], _morning, 'approved', 'Friendly, careful with children and pets around, and always on time.'),
  ('Usman Tariq', 'short', 3, [1, 3], [1, 0, 3], _afternoon, 'approved', 'I clean shops and small offices after lunch, so your morning rush stays undisturbed.'),
  ('Kiran Shah', 'dupatta', 9, [0, 1, 2, 3, 4], [6, 7, 5, 4], _full, 'approved', 'Nine years of experience, including three in a hotel. Bed corners are my signature.'),
  ('Hamza Iqbal', 'cap', 1, [3, 4], [8, 9], _afternoon, 'approved', 'New on MaidUp and working hard for good reviews. Kitchens and bathrooms only, done properly.'),
  ('Zainab Raza', 'bun', 3, [0, 3], [0, 1], _morning, 'pending', 'I have worked for two families in Wah for three years and can share their references.'),
  ('Imran Sheikh', 'short', 4, [1, 2], [4], _full, 'pending', 'Former hospital cleaning staff, so I take hygiene seriously. Available all day.'),
];

const _customers = [('Hira Malik', 'customer@maidup.pk'), ('Omar Farooq', 'omar@example.com'), ('Mehwish Tariq', 'mehwish@example.com')];
const _houses = ['House 14, Street 6', 'Flat 3B, Askari Heights', 'Office 210, City Plaza'];

// cleaner, customer, service, days ago, start, stars, comment
const _past = [
  (0, 0, 0, 6, '09:00', 5, 'Came on time and the whole house smelled fresh. Booking her again before Eid.'),
  (0, 1, 2, 13, '09:00', 5, 'She moved the sofa and cleaned behind it without being asked.'),
  (0, 2, 3, 20, '15:00', 4, 'Stove is like new. Took a little longer than planned.'),
  (1, 1, 3, 8, '09:00', 5, 'Best kitchen clean we have had in this apartment.'),
  (1, 2, 0, 15, '11:00', 4, 'Neat work and very polite.'),
  (2, 0, 1, 9, '09:00', 5, 'Our office opened on Monday to clean desks and no fuss.'),
  (2, 1, 0, 16, '13:00', 4, 'Good regular clean. Will continue.'),
  (3, 2, 1, 7, '09:00', 4, 'Floors came out really well.'),
  (3, 0, 2, 22, '11:00', 5, 'The fans! I had given up on those fans.'),
  (4, 1, 4, 10, '11:00', 4, 'Careful and quick.'),
  (5, 2, 3, 12, '15:00', 3, 'Fine overall, but the cabinet fronts needed a second wipe.'),
  (6, 0, 2, 14, '09:00', 5, 'Hotel standard, honestly.'),
  (6, 1, 1, 21, '13:00', 5, 'Handled our three-room office alone and on time.'),
  (6, 2, 0, 28, '09:00', 5, 'My mother approved, which never happens.'),
  (7, 0, 4, 11, '13:00', 4, 'Did a proper job on the tiles.'),
];

// cleaner, customer, service, days from now, start, status
const _open = [
  (0, 0, 0, 2, '11:00', 'Confirmed'),
  (0, 1, 3, 3, '09:00', 'Pending'),
  (0, 2, 4, 4, '15:00', 'Pending'),
  (6, 0, 2, 5, '09:00', 'Pending'),
  (2, 1, 1, 2, '13:00', 'Confirmed'),
];

Json buildSeed({
  required String Function(String plain, String salt) makePassword,
  required List<String> Function(String date, String start, int count) slotKeys,
}) {
  final today = todayPk();
  final now = DateTime.now().toUtc().toIso8601String();
  Json user(String id, String name, String email, String phone, String role) => {
        '_id': id, 'name': name, 'email': email, 'phone': phone, 'role': role, 'isBlocked': false,
        'password': makePassword(demoPassword, id), 'createdAt': now,
      };
  Json booking(String id, int c, int u, int s, String date, String start, String status, bool reviewed) => {
        '_id': id, 'customer': 'customer$u', 'cleaner': 'cleaner$c', 'service': 'service$s', 'serviceName': _services[s].$1,
        'date': date, 'start': start, 'slotLabel': blockLabel(start, _services[s].$4), 'slotKeys': slotKeys(date, start, _services[s].$4),
        'address': {'text': _houses[u], 'area': seedAreas[_cleaners[c].$5.first]}, 'notes': '', 'extras': <Json>[],
        'totalPrice': _services[s].$3, 'status': status, 'isReviewed': reviewed, 'createdAt': now,
      };

  final bookings = <Json>[];
  final reviews = <Json>[];
  for (final (i, (c, u, s, ago, start, stars, comment)) in _past.indexed) {
    final date = addDays(today, -ago);
    bookings.add(booking('past$i', c, u, s, date, start, 'Completed', true));
    reviews.add({
      '_id': 'review$i', 'booking': 'past$i', 'customer': 'customer$u', 'cleaner': 'cleaner$c',
      'rating': stars, 'comment': comment, 'createdAt': '${date}T13:00:00.000Z',
    });
  }
  for (final (i, (c, u, s, ahead, start, status)) in _open.indexed) {
    var date = addDays(today, ahead);
    if (weekdayIndex(date) == 6) date = addDays(date, 1); // nobody works on Sunday
    bookings.add(booking('open$i', c, u, s, date, start, status, false));
  }

  return {
    'users': <Json>[
      user('admin0', 'Admin', 'admin@maidup.pk', '03001234567', 'admin'),
      for (final (i, (name, email)) in _customers.indexed) user('customer$i', name, email, '0301000000$i', 'customer'),
      for (final (i, c) in _cleaners.indexed)
        user('cleaner$i', c.$1, i == 0 ? 'cleaner@maidup.pk' : '${c.$1.toLowerCase().replaceAll(' ', '.')}@example.com', '0302000000$i', 'cleaner'),
    ],
    'services': <Json>[
      for (final (i, s) in _services.indexed)
        {'_id': 'service$i', 'name': s.$1, 'icon': s.$2, 'basePrice': s.$3, 'blocks': s.$4, 'description': s.$5, 'includes': s.$6, 'isActive': true},
    ],
    'profiles': <Json>[
      for (final (i, c) in _cleaners.indexed)
        {
          '_id': 'profile$i', 'user': 'cleaner$i', 'look': c.$2, 'experience': c.$3,
          'services': [for (final s in c.$4) 'service$s'], 'areas': [for (final a in c.$5) seedAreas[a]],
          'availability': {for (final d in Profile.weekdays) d: d == 'sun' ? <String>[] : c.$6},
          'daysOff': <String>[], 'averageRating': 0, 'reviewCount': 0,
          'jobsDone': _past.where((p) => p.$1 == i).length, 'status': c.$7, 'bio': c.$8,
        },
    ],
    'bookings': bookings,
    'reviews': reviews,
    'notifications': <Json>[
      {'_id': 'note0', 'user': 'customer0', 'title': 'Your booking is confirmed', 'message': 'Ayesha Khan accepted your Home cleaning booking.', 'isRead': false, 'createdAt': now},
      {'_id': 'note1', 'user': 'cleaner0', 'title': 'New booking request', 'message': 'Omar Farooq wants Kitchen cleaning.', 'isRead': false, 'createdAt': now},
    ],
  };
}
