import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(appPrefsProvider.notifier).completeOnboarding();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final pages = [
      (AppIcons.heartHandshake, l.onboarding1Title, l.onboarding1Body),
      (AppIcons.shieldCheck, l.onboarding2Title, l.onboarding2Body),
      (AppIcons.packageCheck, l.onboarding3Title, l.onboarding3Body),
    ];
    final last = _index == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.all(Space.x2),
                child: TextButton(onPressed: _finish, child: Text(l.commonSkip)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final (icon, title, body) = pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.x8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                          child: Stack(alignment: Alignment.center, children: [
                            Container(
                              width: 132,
                              height: 132,
                              decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                            ),
                            Icon(icon, size: 64, color: c.primary),
                          ]),
                        ),
                        const SizedBox(height: Space.x10),
                        Semantics(
                          header: true,
                          child: Text(title, style: context.text.headlineMedium, textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: Space.x3),
                        Text(body,
                            style: context.text.bodyLarge?.copyWith(color: c.textSecondary),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: Motion.of(context, Motion.base),
                    margin: const EdgeInsets.symmetric(horizontal: Space.x1),
                    width: i == _index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? c.primary : c.border,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: last ? l.onboardingStart : l.commonNext,
                  onPressed: last
                      ? _finish
                      : () => _page.nextPage(duration: Motion.of(context, Motion.slow), curve: Motion.standard),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
