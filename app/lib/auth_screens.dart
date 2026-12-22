import 'package:flutter/material.dart';

import 'chamak.dart';
import 'local_server.dart';
import 'models.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  static const _pages = [
    (Mood.wave, 'Hi, I am Chamak!', 'I help you find a cleaner you can trust in Wah, Rawalpindi and Islamabad.'),
    (Mood.mop, 'Pick a cleaner and a time', 'Compare prices and reviews, then choose a free slot. Every cleaner is checked before joining.'),
    (Mood.cheer, 'Enjoy your clean home', 'Follow the visit in the app, pay in cash, and leave a review for the next person.'),
  ];
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    Sound.instance.sparkle();
    if (_page == _pages.length - 1) {
      app.finishIntro();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: BubbleField(
          child: SafeArea(
            child: Column(children: [
              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: app.finishIntro, child: const Text('Skip'))),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final (mood, heading, text) in _pages)
                      SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(30, 30, 30, 10),
                        child: Column(children: [
                          Chamak(mood: mood, size: 230),
                          const SizedBox(height: 30),
                          Text(heading, style: title(33), textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          Text(text, style: const TextStyle(fontSize: 17, height: 1.5), textAlign: TextAlign.center),
                        ]),
                      ),
                  ],
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250), margin: const EdgeInsets.all(4), height: 9, width: i == _page ? 28 : 9,
                    decoration: BoxDecoration(color: i == _page ? teal : Colors.white, borderRadius: BorderRadius.circular(9)),
                  ),
              ]),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, child: Text(_page == _pages.length - 1 ? 'Get started' : 'Next'))),
              ),
            ]),
          ),
        ),
      );
}

/// Shared frame: Chamak sits on the card and covers his eyes while a password is typed.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.mood, required this.heading, required this.children, this.back = false});
  final Mood mood;
  final String heading;
  final List<Widget> children;
  final bool back;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: BubbleField(
          child: SafeArea(
            child: Stack(children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(children: [
                      Chamak(mood: mood, size: 148),
                      Transform.translate(
                        offset: const Offset(0, -10),
                        child: Container(
                          width: double.infinity, padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(heading, style: title(28)), const SizedBox(height: 16), ...children]),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
              if (back) const Positioned(left: 6, top: 4, child: BackButton(color: ink)),
            ]),
          ),
        ),
      );
}

/// Keeps the errors, the busy flag and the "typing a password" flag of a form.
mixin _FormHelp<T extends StatefulWidget> on State<T> {
  final passwordFocus = FocusNode();
  Map<String, String> errors = {};
  String problem = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    passwordFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    passwordFocus.dispose();
    super.dispose();
  }

  Mood get mood => passwordFocus.hasFocus ? Mood.shy : errors.isNotEmpty || problem.isNotEmpty ? Mood.sad : Mood.wave;

  Future<void> send(Future<void> Function() work) async {
    FocusScope.of(context).unfocus();
    setState(() { busy = true; errors = {}; problem = ''; });
    try {
      await work();
      Sound.instance.sparkle();
    } on ApiError catch (error) {
      Sound.instance.oops();
      if (mounted) setState(() { errors = error.fields; problem = error.fields.isEmpty ? error.message : ''; });
    }
    if (mounted) setState(() => busy = false);
  }

  Widget problemText() => problem.isEmpty
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(problem, style: const TextStyle(color: danger, fontWeight: FontWeight.w700)));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with _FormHelp {
  final _email = TextEditingController(), _password = TextEditingController();

  @override
  Widget build(BuildContext context) => _AuthFrame(mood: mood, heading: 'Log in', children: [
        Field('Email', _email, keyboard: TextInputType.emailAddress, error: errors['email']),
        Field('Password', _password, hidden: true, focus: passwordFocus, error: errors['password']),
        problemText(),
        FilledButton(
          onPressed: busy ? null : () => send(() => app.logIn('/auth/login', {'email': _email.text, 'password': _password.text})),
          child: Text(busy ? 'Logging in' : 'Log in'),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(onPressed: () => go(context, const ForgotScreen()), child: const Text('Forgot password?')),
          TextButton(onPressed: () => go(context, const RegisterScreen()), child: const Text('Sign up')),
        ]),
        if (app.demoLogins.isNotEmpty) ...[
          const Divider(),
          const SizedBox(height: 6),
          const Text('Trying the demo? Log in as a', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final demo in app.demoLogins)
              Pick(label: '${demo['role']}', on: false, onTap: busy ? null : () => send(() => app.logIn('/auth/login', {'email': demo['email'], 'password': demo['password']}))),
          ]),
        ],
      ]);
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with _FormHelp {
  final _name = TextEditingController(), _email = TextEditingController(), _phone = TextEditingController(), _password = TextEditingController();
  String _role = 'customer';

  Json get _form => {'name': _name.text, 'email': _email.text, 'phone': _phone.text, 'password': _password.text, 'role': _role};

  @override
  Widget build(BuildContext context) => _AuthFrame(mood: mood, heading: 'Create your account', back: true, children: [
        Row(children: [
          Expanded(child: Pick(label: 'Customer', small: 'I need cleaning', on: _role == 'customer', onTap: () => setState(() => _role = 'customer'))),
          const SizedBox(width: 10),
          Expanded(child: Pick(label: 'Cleaner', small: 'I offer cleaning', on: _role == 'cleaner', onTap: () => setState(() => _role = 'cleaner'))),
        ]),
        const SizedBox(height: 16),
        Field('Full name', _name, error: errors['name']),
        Field('Email', _email, keyboard: TextInputType.emailAddress, error: errors['email']),
        Field('Mobile number', _phone, keyboard: TextInputType.phone, hint: '0300 1234567', error: errors['phone']),
        Field('Password', _password, hidden: true, focus: passwordFocus, hint: '8 characters, a letter and a number', error: errors['password']),
        problemText(),
        FilledButton(
          onPressed: busy
              ? null
              : () => send(() async {
                    await app.logIn('/auth/register', _form);
                    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                  }),
          child: Text(busy ? 'Creating account' : 'Create account'),
        ),
      ]);
}

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> with _FormHelp {
  final _email = TextEditingController(), _phone = TextEditingController(), _password = TextEditingController();
  String _done = '';
  // The online backend sends an email. The built-in one checks the mobile number instead.
  bool get _online => app.api.serverUrl.isNotEmpty;

  @override
  Widget build(BuildContext context) => _AuthFrame(
        mood: _done.isEmpty ? mood : Mood.cheer, heading: 'Reset your password', back: true,
        children: _done.isNotEmpty
            ? [Text(_done, style: const TextStyle(fontSize: 16, height: 1.5)), const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Back to log in'))]
            : [
                Field('Email', _email, keyboard: TextInputType.emailAddress, error: errors['email']),
                if (!_online) ...[
                  Field('Mobile number on your account', _phone, keyboard: TextInputType.phone, error: errors['phone']),
                  Field('New password', _password, hidden: true, focus: passwordFocus, error: errors['password']),
                ],
                problemText(),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => send(() async {
                            final answer = await app.api.post(_online ? '/auth/forgot-password' : '/auth/reset-with-phone',
                                {'email': _email.text, if (!_online) 'phone': _phone.text, if (!_online) 'password': _password.text});
                            if (mounted) setState(() => _done = '${answer['message']}');
                          }),
                  child: Text(_online ? 'Send reset link' : 'Save new password'),
                ),
              ],
      );
}
