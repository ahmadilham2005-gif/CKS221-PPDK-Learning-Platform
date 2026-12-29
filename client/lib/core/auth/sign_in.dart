import 'package:flutter/material.dart';
import 'api.dart';

class SignIn extends StatefulWidget {
  const SignIn({super.key, required this.onLogin, required this.authenticate});
  final ValueChanged<Session> onLogin;
  final Future<Session> Function(String, String) authenticate;
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final user = TextEditingController(), secret = TextEditingController();
  bool staff = false, busy = false;
  String error = '';
  @override
  void dispose() {
    user.dispose();
    secret.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (user.text.trim().isEmpty || secret.text.isEmpty) {
      setState(() => error = 'Fill in both fields.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final s = await widget.authenticate(user.text.trim(), secret.text);
      if (!mounted) return;
      if (staff != (s.role == 'teacher' || s.role == 'admin') ||
          (!staff && s.role != 'child')) {
        error = 'Choose the correct sign-in type.';
        return;
      }
      widget.onLogin(s);
    } on FormatException catch (e) {
      error = const [
        'Check your sign-in details.',
        'Sign-in unavailable. Please retry.'
      ].contains(e.message)
          ? e.message
          : 'Invalid sign-in response.';
    } catch (_) {
      error = 'Cannot reach the server. Try again.';
    } finally {
      if (mounted) {
        secret.clear();
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('PPDK Learning',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xff004d47))),
                            const SizedBox(height: 24),
                            if (!staff) ...[
                              const Text('Choose your picture',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 21)),
                              const SizedBox(height: 12),
                              Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 16,
                                  children: [
                                    for (final item in [
                                      (
                                        'Sun',
                                        Icons.wb_sunny,
                                        Color(0xff985000),
                                        const String.fromEnvironment('SUN_USER',
                                            defaultValue: 'child1')
                                      ),
                                      (
                                        'Moon',
                                        Icons.nightlight_round,
                                        Color(0xff393886),
                                        const String.fromEnvironment(
                                            'MOON_USER',
                                            defaultValue: 'child2')
                                      )
                                    ])
                                      Semantics(
                                          selected: user.text == item.$4,
                                          child: OutlinedButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => setState(() {
                                                        user.text = item.$4;
                                                        secret.clear();
                                                        error = '';
                                                      }),
                                              style: OutlinedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(118, 100),
                                                  backgroundColor: user.text ==
                                                          item.$4
                                                      ? const Color(0xffc2ede2)
                                                      : Colors.white),
                                              child: Column(children: [
                                                Icon(item.$2,
                                                    size: 44, color: item.$3),
                                                Text(item.$1)
                                              ])))
                                  ]),
                            ],
                            const SizedBox(height: 16),
                            TextField(
                                controller: user,
                                enabled: !busy,
                                onChanged: (_) => setState(() {}),
                                autocorrect: false,
                                decoration: const InputDecoration(
                                    labelText: 'Username',
                                    border: OutlineInputBorder())),
                            const SizedBox(height: 14),
                            TextField(
                                controller: secret,
                                enabled: !busy,
                                obscureText: true,
                                keyboardType: staff
                                    ? TextInputType.text
                                    : TextInputType.number,
                                onSubmitted: (_) => submit(),
                                decoration: InputDecoration(
                                    labelText: staff ? 'Password' : 'PIN',
                                    border: const OutlineInputBorder())),
                            Semantics(
                                liveRegion: true,
                                child: Text(error,
                                    style: const TextStyle(
                                        color: Color(0xff922a20)))),
                            FilledButton(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size(200, 64)),
                                onPressed: busy ? null : submit,
                                child: Text(busy ? 'Signing in…' : 'Sign in',
                                    style: const TextStyle(fontSize: 22))),
                            TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                          staff = !staff;
                                          user.clear();
                                          secret.clear();
                                          error = '';
                                        }),
                                child: Text(staff
                                    ? 'Learner sign-in'
                                    : 'Staff sign-in'))
                          ]))))));
}
