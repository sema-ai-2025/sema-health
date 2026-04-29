import 'package:flutter/material.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/hero_illustration.dart';
import '../widgets/sema_button.dart';
import 'shell_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.language});
  final SemaLanguage language;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                style: IconButton.styleFrom(
                  backgroundColor: SemaColors.card,
                  shape: const CircleBorder(),
                  fixedSize: const Size(40, 40),
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SemaRadii.xl),
                  child: const HeroIllustration(),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                '${language.greeting}.',
                style: Theme.of(context).textTheme.displayLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'I am Sema — your offline health companion. '
                'Talk or type, in your language.',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      fontSize: 15,
                      height: 1.5,
                    ),
              ),
              const SizedBox(height: 24),
              SemaButton(
                label: 'Get started',
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ShellScreen(language: language),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
