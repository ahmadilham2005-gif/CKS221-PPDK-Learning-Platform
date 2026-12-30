import 'learning_theme.dart';
import 'package:flutter/material.dart';

/// Device preferences survive sign-out, but never hold a learner's identity.
class ReadingView extends StatefulWidget {
  const ReadingView({super.key, required this.child, this.onLogout});
  final Widget child;
  final VoidCallback? onLogout;
  @override
  State<ReadingView> createState() => _ReadingState();
}

class _ReadingState extends State<ReadingView> {
  bool large = false, contrast = false, still = false, expanded = false;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bold = contrast || media.highContrast;
    final quiet = still || media.disableAnimations;
    final base = Theme.of(context);
    final theme = base.copyWith(
        scaffoldBackgroundColor: bold ? Colors.white : sky,
        colorScheme: bold
            ? const ColorScheme.highContrastLight(
                primary: Colors.black, onPrimary: Colors.white)
            : base.colorScheme,
        splashFactory: quiet ? NoSplash.splashFactory : base.splashFactory,
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
                minimumSize: const Size(56, 52),
                animationDuration: quiet ? Duration.zero : null)),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                animationDuration: quiet ? Duration.zero : null)),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
                animationDuration: quiet ? Duration.zero : null)));
    Widget option(String title, bool selected, VoidCallback press) => Semantics(
        toggled: selected,
        child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(90, 52),
                backgroundColor: selected ? theme.colorScheme.primary : null,
                foregroundColor: selected ? theme.colorScheme.onPrimary : null),
            onPressed: press,
            icon: Icon(selected ? Icons.check_circle : Icons.circle_outlined),
            label: Text(title)));
    return Theme(
        data: theme,
        child: MediaQuery(
            data: media.copyWith(
                highContrast: bold,
                disableAnimations: quiet,
                textScaler: large
                    ? media.textScaler.clamp(minScaleFactor: 1.25)
                    : media.textScaler),
            child: Scaffold(
                body: SafeArea(
                    child: Column(children: [
              Material(
                  color: bold ? Colors.white : const Color(0xffdceeff),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(children: [
                        if (media.size.width > 580)
                          const Text('PPDK',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2)),
                        const Spacer(),
                        IconButton(
                            tooltip: expanded
                                ? 'Close display settings'
                                : 'Display settings',
                            style: IconButton.styleFrom(
                                minimumSize: const Size.square(56)),
                            onPressed: () =>
                                setState(() => expanded = !expanded),
                            icon: Icon(expanded
                                ? Icons.close
                                : Icons.accessibility_new_rounded)),
                        if (widget.onLogout != null)
                          Flexible(
                              flex: 4,
                              child: TextButton.icon(
                                  onPressed: () {
                                    setState(() => expanded = false);
                                    widget.onLogout!();
                                  },
                                  icon: const Icon(Icons.logout),
                                  label: const Text('Sign out')))
                      ]))),
              if (expanded)
                ConstrainedBox(
                    constraints:
                        BoxConstraints(maxHeight: media.size.height * .32),
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              option('Large text', large,
                                  () => setState(() => large = !large)),
                              option('High contrast', bold,
                                  () => setState(() => contrast = !contrast)),
                              option('Reduce motion', quiet,
                                  () => setState(() => still = !still))
                            ]))),
              Expanded(child: widget.child)
            ])))));
  }
}
