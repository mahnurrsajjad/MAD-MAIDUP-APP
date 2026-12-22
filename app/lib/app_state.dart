import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'local_server.dart';
import 'models.dart';

/// Sends requests to the built-in backend or, when [serverUrl] is set, to the
/// Express backend over the network. Both give the same answers.
class Api {
  final local = LocalServer();
  String serverUrl = '';
  String? token;

  Future<Json> call(String method, String path, {Map<String, String> query = const {}, Json body = const {}}) async {
    if (serverUrl.isEmpty) return local.handle(method, path, query: query, body: body, token: token);
    final base = Uri.parse('$serverUrl/api$path');
    final request = http.Request(method, query.isEmpty ? base : base.replace(queryParameters: query))
      ..headers.addAll({'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'});
    if (method != 'GET') request.body = jsonEncode(body);

    http.Response response;
    Json data;
    try {
      response = await http.Response.fromStream(await request.send().timeout(const Duration(seconds: 12)));
      data = Json.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw ApiError(0, 'The MaidUp server is not reachable. Check the address and your connection.');
    }
    if (response.statusCode < 400) return data;
    throw ApiError(response.statusCode, '${data['message']}', {for (final e in ((data['fields'] ?? {}) as Map).entries) '${e.key}': '${e.value}'});
  }

  Future<Json> get(String path, [Map<String, String> query = const {}]) => call('GET', path, query: query);
  Future<Json> post(String path, Json body) => call('POST', path, body: body);
  Future<Json> put(String path, Json body) => call('PUT', path, body: body);
  Future<Json> patch(String path, [Json body = const {}]) => call('PATCH', path, body: body);
}

/// Everything the whole app shares: who is logged in, the services and the areas.
class AppState extends ChangeNotifier {
  AppState._();
  static final instance = AppState._();

  final api = Api();
  User? user;
  List<Service> services = [];
  List<String> areas = [];
  List<Extra> extras = [];
  List<Json> demoLogins = [];
  int unread = 0;
  bool seenIntro = false;
  int refreshTick = 0; // goes up when bookings change, so open lists reload

  Future<void> start() async {
    final saved = await SharedPreferences.getInstance();
    seenIntro = saved.getBool('intro') ?? false;
    api.serverUrl = saved.getString('server') ?? '';
    api.token = saved.getString('token');
    await api.local.open();
    try {
      await loadBasics();
    } on ApiError {
      // The saved server is not running, so the app goes back to its own data.
      await useServer('', keepLogin: false);
    }
    if (api.token != null) {
      try {
        user = User.fromJson((await api.get('/auth/me'))['user']);
        await loadUnread();
      } on ApiError {
        await logOut();
      }
    }
    Timer.periodic(const Duration(seconds: 15), (_) => loadUnread());
  }

  Future<void> loadBasics() async {
    final config = await api.get('/config');
    areas = texts(config['areas']);
    extras = listOf(config['extras'], Extra.fromJson);
    demoLogins = listOf(config['demoLogins'], (j) => j);
    await loadServices();
  }

  Future<void> loadServices() async {
    services = listOf((await api.get('/services'))['services'], Service.fromJson);
    notifyListeners();
  }

  /// An empty address means the built-in backend. Throws when the server does not answer.
  Future<void> useServer(String url, {bool keepLogin = false}) async {
    final old = api.serverUrl;
    api.serverUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    try {
      await loadBasics();
    } on ApiError {
      api.serverUrl = old;
      rethrow;
    }
    (await SharedPreferences.getInstance()).setString('server', api.serverUrl);
    if (!keepLogin) await logOut();
  }

  Future<void> finishIntro() async {
    seenIntro = true;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('intro', true);
  }

  Future<void> logIn(String path, Json body) async {
    final data = await api.post(path, body);
    api.token = data['token'];
    (await SharedPreferences.getInstance()).setString('token', api.token!);
    user = User.fromJson(data['user']);
    await loadUnread();
    notifyListeners();
  }

  Future<void> logOut() async {
    api.token = null;
    user = null;
    unread = 0;
    (await SharedPreferences.getInstance()).remove('token');
    notifyListeners();
  }

  void setUser(Json json) {
    user = User.fromJson(json);
    notifyListeners();
  }

  Future<void> loadUnread() async {
    if (user == null) return;
    try {
      final count = ((await api.get('/notifications'))['unread'] as num).toInt();
      if (count != unread) {
        unread = count;
        refreshTick++;
        notifyListeners();
      }
    } on ApiError catch (error) {
      if (error.status == 401 || error.status == 403) await logOut();
    }
  }

  void changed() {
    refreshTick++;
    notifyListeners();
    loadUnread();
  }
}
