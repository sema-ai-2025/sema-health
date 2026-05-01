import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';
import '../widgets/sema_button.dart';
import 'shell_screen.dart';

/// Final onboarding step. Echoes the language picker's typography hero plus a
/// bespoke "what's inside" preview list that frames the four pillars of Sema.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.language});
  final SemaLanguage language;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar — back + step indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40, height: 40,
                      decoration: const BoxDecoration(
                        color: SemaColors.card,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        PhosphorIconsRegular.caretLeft,
                        size: 14, color: SemaColors.ink,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text('Step 5 of 5', style: t.labelMedium),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('All set', style: t.labelMedium),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      style: t.displayMedium!.copyWith(
                        fontSize: 32, height: 1.1, letterSpacing: -1.2,
                      ),
                      children: const [
                        TextSpan(text: 'Sema is '),
                        TextSpan(
                          text: 'ready',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(text: '\nfor you.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Greeting hero — confirms the language choice with personality.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _GreetingHero(language: language),
            ),

            const SizedBox(height: 28),

            // What's inside — bespoke preview list.
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                physics: const BouncingScrollPhysics(),
                children: [
                  Text("What's inside", style: t.labelMedium),
                  const SizedBox(height: 12),
                  _FeatureRow(
                    accent: SemaAccent.mint,
                    icon: PhosphorIconsRegular.microphone,
                    title: 'Talk to Sema',
                    body: 'Speak in ${language.name}. Sema replies '
                        'with calm, clear guidance.',
                  ),
                  _FeatureRow(
                    accent: SemaAccent.blush,
                    icon: PhosphorIconsRegular.firstAidKit,
                    title: 'First aid, offline',
                    body: 'Step-by-step audio guides for emergencies — '
                        'saved on your phone.',
                  ),
                  _FeatureRow(
                    accent: SemaAccent.butter,
                    icon: PhosphorIconsRegular.mapPin,
                    title: 'Care nearby',
                    body: 'Trusted clinicians and midwives within walking '
                        'distance.',
                  ),
                  _FeatureRow(
                    accent: SemaAccent.lilac,
                    icon: PhosphorIconsRegular.usersThree,
                    title: 'Family profiles',
                    body: 'One phone, the whole household — switch between '
                        'profiles in a tap.',
                    last: true,
                  ),
                ],
              ),
            ),

            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SemaButton(
                label: 'Open Sema',
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ShellScreen(language: language),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact echo of the picker's hero — language code chip, brand mark, and
/// the selected greeting in display weight.
class _GreetingHero extends StatelessWidget {
  const _GreetingHero({required this.language});
  final SemaLanguage language;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: SemaColors.ink,
        borderRadius: BorderRadius.circular(SemaRadii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/illustrations/sema_mark.svg',
                width: 18, height: 18,
                colorFilter: const ColorFilter.mode(
                  Colors.white, BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Sema',
                style: t.titleMedium?.copyWith(
                  color: Colors.white,
                  fontSize: 13,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(SemaRadii.pill),
                ),
                child: Text(
                  language.code.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${language.greeting}.',
            style: t.displayLarge!.copyWith(
              fontSize: 40, height: 1.0, letterSpacing: -1.4,
              fontWeight: FontWeight.w800, color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sema will speak with you in ${language.endonym}.',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.accent,
    required this.icon,
    required this.title,
    required this.body,
    this.last = false,
  });
  final SemaAccent accent;
  final IconData icon;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: accent.surface,
              borderRadius: BorderRadius.circular(SemaRadii.s),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: accent.ink),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: t.bodyMedium?.copyWith(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
