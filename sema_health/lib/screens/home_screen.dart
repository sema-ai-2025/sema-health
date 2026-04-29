import 'package:flutter/material.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/hero_illustration.dart';
import '../widgets/press_scale.dart';
import '../widgets/sema_card.dart';
import 'conversation_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.language});
  final SemaLanguage language;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          const _Header(),
          const SizedBox(height: 28),
          Text(
            'How are you\nfeeling today?',
            style: Theme.of(context).textTheme.displayLarge,
          ),
          const SizedBox(height: 24),
          _HeroCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ConversationScreen(language: language),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const _QuickRow(),
          const SizedBox(height: 28),
          _SectionRow(title: 'Recent conversations', action: 'See all', onAction: () {}),
          const SizedBox(height: 12),
          const _RecentTile(
            title: 'Persistent cough',
            subtitle: 'Sema · suggested ginger and rest',
            time: 'Today',
          ),
          const SizedBox(height: 8),
          const _RecentTile(
            title: 'Kojo — fever',
            subtitle: 'Family · checked overnight',
            time: 'Yesterday',
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: SemaColors.card,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Text(
            'A',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: SemaColors.forest,
            ),
          ),
        ),
        const Spacer(),
        _IconChip(icon: Icons.notifications_none_rounded, onTap: () {}),
        const SizedBox(width: 8),
        _IconChip(icon: Icons.settings_outlined, onTap: () {}),
      ],
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: SemaColors.card,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: SemaColors.ink),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SemaCard(
      onTap: onTap,
      color: SemaColors.forest,
      padding: EdgeInsets.zero,
      radius: SemaRadii.xl,
      clip: true,
      child: Stack(
        children: [
          const Positioned.fill(child: HeroIllustration()),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 11, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Private · works offline',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          letterSpacing: 0.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 60),
                const Text(
                  'Talk to Sema',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tell me what is wrong, in your own words.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mic_rounded, size: 16, color: SemaColors.ink),
                      SizedBox(width: 8),
                      Text(
                        'Start now',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: SemaColors.ink,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickRow extends StatelessWidget {
  const _QuickRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < quickActions.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _QuickItem(quickActions[i])),
        ],
      ],
    );
  }
}

class _QuickItem extends StatelessWidget {
  const _QuickItem(this.action);
  final QuickAction action;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 64,
            decoration: BoxDecoration(
              color: SemaColors.card,
              borderRadius: BorderRadius.circular(SemaRadii.m),
            ),
            alignment: Alignment.center,
            child: Icon(action.icon, color: SemaColors.forest, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: SemaColors.ink,
              letterSpacing: -0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    required this.title,
    required this.action,
    required this.onAction,
  });
  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        GestureDetector(
          onTap: onAction,
          behavior: HitTestBehavior.opaque,
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 13.5,
              color: SemaColors.inkMid,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.05,
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({
    required this.title,
    required this.subtitle,
    required this.time,
  });
  final String title;
  final String subtitle;
  final String time;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: SemaColors.hairlineSoft),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: SemaColors.card,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: SemaColors.forest, size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: SemaColors.ink,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: SemaColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              time,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: SemaColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
