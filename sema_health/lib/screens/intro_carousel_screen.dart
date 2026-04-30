import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';
import '../widgets/sema_button.dart';
import 'language_picker_screen.dart';

/// Three-step intro carousel — entry point of the app.
///
/// Each page is a single-purpose value-prop with a hand-crafted SVG, eyebrow,
/// mixed-weight headline, and a short reassurance line. The dot indicator
/// animates between pages and the CTA flips to "Pick your language" on the
/// final page, leading into the bespoke language picker.
class IntroCarouselScreen extends StatefulWidget {
  const IntroCarouselScreen({super.key});

  @override
  State<IntroCarouselScreen> createState() => _IntroCarouselScreenState();
}

class _IntroCarouselScreenState extends State<IntroCarouselScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = <_IntroPage>[
    _IntroPage(
      asset: 'assets/illustrations/privacy.svg',
      eyebrow: 'Private. Always.',
      lead: 'Your story stays\non ',
      emphasis: 'your phone.',
      body: 'Conversations never leave the device. '
          'No accounts, no servers, no surprises.',
    ),
    _IntroPage(
      asset: 'assets/illustrations/voice.svg',
      eyebrow: 'Talk freely',
      lead: 'In ',
      emphasis: 'your own voice,',
      tail: '\nin your language.',
      body: 'Speak or type, English to Twi to Yorùbá. '
          'Sema understands you.',
    ),
    _IntroPage(
      asset: 'assets/illustrations/care.svg',
      eyebrow: 'Trusted help',
      lead: 'Care that ',
      emphasis: 'works offline,',
      tail: '\nwhen you need it most.',
      body: 'First aid guides, nearby clinicians, family check-ins — '
          'everything saved on your phone.',
    ),
  ];

  bool get _isLast => _index == _pages.length - 1;

  void _next() {
    if (_isLast) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const LanguagePickerScreen(),
        ),
      );
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _skip() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LanguagePickerScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar — skip only (no back, since this is the entry).
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Spacer(),
                  if (!_isLast)
                    PressScale(
                      onTap: _skip,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        child: Text(
                          'Skip',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: SemaColors.inkMid,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                itemCount: _pages.length,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (_, i) => _IntroPageView(page: _pages[i]),
              ),
            ),

            // Indicator
            _DotIndicator(count: _pages.length, active: _index),
            const SizedBox(height: 24),

            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SemaButton(
                label: _isLast ? 'Pick your language' : 'Continue',
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroPage {
  const _IntroPage({
    required this.asset,
    required this.eyebrow,
    required this.lead,
    required this.emphasis,
    this.tail = '',
    required this.body,
  });
  final String asset;
  final String eyebrow;
  final String lead;
  final String emphasis;
  final String tail;
  final String body;
}

class _IntroPageView extends StatelessWidget {
  const _IntroPageView({required this.page});
  final _IntroPage page;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Expanded(
            child: Center(
              child: SvgPicture.asset(
                page.asset,
                width: 240,
                height: 240,
              ),
            ),
          ),
          Text(page.eyebrow, style: t.labelMedium),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: t.displayMedium!.copyWith(
                fontSize: 32, height: 1.1, letterSpacing: -1.2,
              ),
              children: [
                TextSpan(text: page.lead),
                TextSpan(
                  text: page.emphasis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (page.tail.isNotEmpty) TextSpan(text: page.tail),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            page.body,
            style: t.bodyMedium?.copyWith(fontSize: 14.5, height: 1.5),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.count, required this.active});
  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 6,
          width: isActive ? 22 : 6,
          decoration: BoxDecoration(
            color: isActive ? SemaColors.ink : SemaColors.hairline,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}
