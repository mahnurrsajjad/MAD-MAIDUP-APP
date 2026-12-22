// Run with: flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maidup/chamak.dart';
import 'package:maidup/local_server.dart';
import 'package:maidup/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

const password = 'Maidup@123';

Future<LocalServer> open() async {
  SharedPreferences.setMockInitialValues({});
  final server = LocalServer();
  await server.open();
  return server;
}

Future<String> login(LocalServer server, String email) async =>
    (await server.handle('POST', '/auth/login', body: {'email': email, 'password': password}))['token'];

/// The error status of a request, or 200 when it worked.
Future<int> status(Future<Json> request) async {
  try {
    await request;
    return 200;
  } on ApiError catch (error) {
    return error.status;
  }
}

/// The first free day and time of the demo cleaner, ready to be booked.
Future<Json> freeSlot(LocalServer server) async {
  final calendar = (await server.handle('GET', '/cleaners/cleaner0/availability', query: {'service': 'service0'}))['calendar'] as List;
  for (final day in calendar) {
    for (final slot in day['slots']) {
      if (slot['free'] == true) {
        return {
          'cleaner': 'cleaner0', 'service': 'service0', 'date': day['date'], 'start': slot['start'],
          'address': {'text': 'House 14, Street 6', 'area': 'Wah Cantt'}, 'extras': ['fridge'], 'notes': '', 'totalPrice': 1,
        };
      }
    }
  }
  throw StateError('No free time');
}

void main() {
  test('a wrong password is refused', () async {
    final server = await open();
    expect(await status(server.handle('POST', '/auth/login', body: {'email': 'customer@maidup.pk', 'password': 'wrong'})), 401);
  });

  test('sign up works, and nobody can sign up as an admin', () async {
    final server = await open();
    final body = {'name': 'Test Person', 'email': 'test@example.com', 'phone': '0300 1234567', 'password': 'testing123', 'role': 'admin'};
    final answer = await server.handle('POST', '/auth/register', body: body);
    expect(answer['user']['role'], 'customer');
    expect(await status(server.handle('POST', '/auth/register', body: body)), 422);
  });

  test('a booking goes from request to review', () async {
    final server = await open();
    final customer = await login(server, 'customer@maidup.pk');
    final cleaner = await login(server, 'cleaner@maidup.pk');
    final booking = (await server.handle('POST', '/bookings', body: await freeSlot(server), token: customer))['booking'];
    expect(booking['status'], 'Pending');
    expect(booking['totalPrice'], 3000);

    final id = booking['_id'];
    Future<Json> step(String name) => server.handle('PATCH', '/bookings/$id/$name', token: cleaner);
    expect(await status(step('complete')), 409);
    expect((await step('accept'))['booking']['status'], 'Confirmed');
    expect((await step('start'))['booking']['status'], 'In Progress');
    expect(await status(server.handle('PATCH', '/bookings/$id/cancel', token: customer)), 409);
    expect((await step('complete'))['booking']['status'], 'Completed');

    final review = {'booking': id, 'rating': 5, 'comment': 'Great'};
    expect(await status(server.handle('POST', '/reviews', body: review, token: customer)), 200);
    expect(await status(server.handle('POST', '/reviews', body: review, token: customer)), 409);
    final profile = await server.handle('GET', '/cleaners/cleaner0');
    expect(profile['cleaner']['reviewCount'], 4);
  });

  test('the same time cannot be booked twice, and a cancelled time is free again', () async {
    final server = await open();
    final customer = await login(server, 'customer@maidup.pk');
    final other = await login(server, 'omar@example.com');
    final slot = await freeSlot(server);
    final first = await server.handle('POST', '/bookings', body: slot, token: customer);
    expect(await status(server.handle('POST', '/bookings', body: slot, token: other)), 409);
    await server.handle('PATCH', '/bookings/${first['booking']['_id']}/cancel', token: customer);
    expect(await status(server.handle('POST', '/bookings', body: slot, token: other)), 200);
  });

  test('only an admin can approve cleaners and block people', () async {
    final server = await open();
    final customer = await login(server, 'customer@maidup.pk');
    final admin = await login(server, 'admin@maidup.pk');
    Future<Json> approve(String token) => server.handle('PATCH', '/admin/cleaners/cleaner8/status', body: {'status': 'approved'}, token: token);
    expect(await status(approve(customer)), 403);
    expect(await status(server.handle('GET', '/cleaners/cleaner8')), 404);
    await approve(admin);
    expect(await status(server.handle('GET', '/cleaners/cleaner8')), 200);
    await server.handle('PATCH', '/admin/users/customer0/block', body: {'isBlocked': true}, token: admin);
    expect(await status(server.handle('GET', '/auth/me', token: customer)), 403);
  });

  testWidgets('Chamak is drawn in every mood', (tester) async {
    for (final mood in Mood.values) {
      await tester.pumpWidget(MaterialApp(home: Center(child: Chamak(mood: mood, size: 200))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), null);
    }
  });
}
