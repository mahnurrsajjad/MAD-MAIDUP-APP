import 'dart:async';

import 'package:flutter/material.dart';

import 'admin_screens.dart';
import 'auth_screens.dart';
import 'chamak.dart';
import 'cleaner_screens.dart';
import 'customer_screens.dart';
import 'my_screens.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaidUpApp());
}

class MaidUpApp extends StatefulWidget {
  const MaidUpApp({super.key});
  @override
  State<MaidUpApp> createState() => _MaidUpAppState();
}

class _MaidUpAppState extends State<MaidUpApp> with WidgetsBindingObserver {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    // The splash stays for a moment, so Chamak gets to finish mopping.
    await Future.wait([Sound.instance.load(), app.start(), Future<void>.delayed(const Duration(milliseconds: 2600))]);
    if (mounted) setState(() => _ready = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) Sound.instance.pause();
    if (state == AppLifecycleState.resumed) Sound.instance.resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'MaidUp',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // The first tap anywhere starts the music.
        builder: (context, child) => Listener(
          onPointerDown: (_) {
            if (_ready) Sound.instance.startMusic();
          },
          child: child,
        ),
        home: ListenableBuilder(
          listenable: app,
          builder: (context, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            child: !_ready
                ? const SplashScreen()
                : !app.seenIntro
                    ? const IntroScreen()
                    : app.user == null
                        ? const LoginScreen()
                        : HomeShell(key: ValueKey(app.user!.id), role: app.user!.role),
          ),
        ),
      );
}

/// The bottom bar and its pages. Each role gets its own set.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.role});
  final String role;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  void _open(int tab) => setState(() => _tab = tab);

  late final List<(String, IconData, Widget)> _pages = switch (widget.role) {
    'cleaner' => [
        ('Jobs', Icons.cleaning_services_rounded, const JobsScreen()),
        ('Hours', Icons.schedule_rounded, const HoursScreen()),
        ('My profile', Icons.badge_rounded, const CleanerFormScreen()),
        ('Settings', Icons.settings_rounded, const SettingsScreen()),
      ],
    'admin' => [
        ('Overview', Icons.insights_rounded, const AdminOverview()),
        ('Services', Icons.sell_rounded, const AdminServices()),
        ('Bookings', Icons.calendar_month_rounded, const AdminBookings()),
        ('Users', Icons.group_rounded, const AdminUsers()),
        ('Settings', Icons.settings_rounded, const SettingsScreen()),
      ],
    _ => [
        ('Home', Icons.home_rounded, CustomerHome(openSearch: () => _open(1))),
        ('Find', Icons.search_rounded, const SearchScreen()),
        ('Bookings', Icons.calendar_month_rounded, MyBookings(openSearch: () => _open(1))),
        ('Settings', Icons.settings_rounded, const SettingsScreen()),
      ],
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [for (final (i, page) in _pages.indexed) TickerMode(enabled: i == _tab, child: page.$3)],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            Sound.instance.pop();
            _open(i);
          },
          destinations: [
            for (final (label, icon, _) in _pages) NavigationDestination(icon: Icon(icon, color: soft), selectedIcon: Icon(icon, color: tealDeep), label: label),
          ],
        ),
      );
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: BubbleField(
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutBack,
              builder: (context, t, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(offset: Offset(-160 * (1 - t), 0), child: Chamak(mood: t < 1 ? Mood.walk : Mood.mop, size: 190)),
                const SizedBox(height: 18),
                Opacity(opacity: t.clamp(0, 1), child: Text('MaidUp', style: title(54))),
                Opacity(opacity: t.clamp(0, 1), child: const Text('Clean home, without the phone calls', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        ),
      );
}
