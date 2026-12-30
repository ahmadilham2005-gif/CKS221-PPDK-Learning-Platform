import '../../shared/learning_theme.dart';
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
      setState(() => error = user.text.trim().isEmpty
          ? (staff
              ? 'Enter your username.'
              : 'Choose a picture or enter your username.')
          : (staff ? 'Enter your password.' : 'Enter your PIN.'));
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
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900 &&
        MediaQuery.textScalerOf(context).scale(20) <= 26;
    final profiles = Column(mainAxisSize: MainAxisSize.min, children: [
      if (staff && wide)
        const Icon(Icons.school_rounded, size: 84, color: ocean),
      Text('PPDK Learning',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: wide ? 40 : 32,
              fontWeight: FontWeight.bold,
              color: navy)),
      const SizedBox(height: 24),
      if (!staff) ...[
        if (wide)
          const Text('Welcome!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const Text('Choose your picture',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 21)),
        const SizedBox(height: 12),
        Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final item in [
                (
                  'Sun',
                  Icons.wb_sunny,
                  const Color(0xffffefbf),
                  const String.fromEnvironment('SUN_USER',
                      defaultValue: 'child1')
                ),
                (
                  'Moon',
                  Icons.nightlight_round,
                  const Color(0xffeae4ff),
                  const String.fromEnvironment('MOON_USER',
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
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            side: BorderSide(
                                width: user.text == item.$4 ? 3 : 1,
                                color: MediaQuery.highContrastOf(context)
                                    ? Colors.black
                                    : ocean),
                            minimumSize: wide
                                ? const Size(148, 154)
                                : const Size(118, 100),
                            backgroundColor: user.text == item.$4
                                ? const Color(0xffcde4ff)
                                : MediaQuery.highContrastOf(context)
                                    ? Colors.white
                                    : item.$3),
                        child: Column(children: [
                          if (MediaQuery.highContrastOf(context))
                            Icon(item.$2, size: wide ? 66 : 44, color: Colors.black)
                          else
                            ProfilePicture(sun: item.$1 == 'Sun', size: wide ? 86 : 56),
                          if (user.text == item.$4)
                            const Icon(Icons.check_circle, size: 22),
                          Text(item.$1, style: const TextStyle(fontSize: 20))
                        ])))
            ]),
      ],
    ]);
    final form = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) ...[
            Text(staff ? 'Staff sign-in' : 'Learner sign-in',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24)
          ],
          TextField(
              controller: user,
              enabled: !busy,
              onChanged: (_) => setState(() {}),
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Username', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(
              controller: secret,
              enabled: !busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: staff ? TextInputType.text : TextInputType.number,
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                  labelText: staff ? 'Password' : 'PIN',
                  border: const OutlineInputBorder())),
          Semantics(
              liveRegion: true,
              child: Text(error,
                  style: const TextStyle(color: Color(0xff922a20)))),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(200, 64)),
              onPressed: busy ? null : submit,
              child: Text(busy ? 'Signing in…' : 'Sign in',
                  style: const TextStyle(fontSize: 22))),
          TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(64, 56)),
              onPressed: busy
                  ? null
                  : () => setState(() {
                        staff = !staff;
                        user.clear();
                        secret.clear();
                        error = '';
                      }),
              child: Text(staff ? 'Learner sign-in' : 'Staff sign-in'))
        ]);
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: wide ? 1060 : 420),
                        child: wide
                            ? Row(key: const Key('wideLogin'), children: [
                                Expanded(child: profiles),
                                const SizedBox(width: 32),
                                Expanded(
                                    child: Material(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(32),
                                        child: Padding(
                                            padding: const EdgeInsets.all(32),
                                            child: form)))
                              ])
                            : Column(children: [
                                profiles,
                                const SizedBox(height: 16),
                                form
                              ]))))));
  }
}
