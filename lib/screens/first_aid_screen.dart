import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';

/// Bespoke first-aid grid — each emergency topic gets its own pastel tile,
/// category icon, and signature up-right arrow chip. Mirrors the mockup's
/// "exercises based on your needs" 2-up grid.
class FirstAidScreen extends StatelessWidget {
  const FirstAidScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('When seconds matter', style: t.labelMedium),
                            const SizedBox(height: 8),
                            RichText(
                              text: TextSpan(
                                style: t.displayMedium!.copyWith(
                                  fontSize: 32, height: 1.12, letterSpacing: -1.2,
                                ),
                                children: const [
                                  TextSpan(text: 'Calm, '),
                                  TextSpan(
                                    text: 'clear',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  TextSpan(text: '\nfirst aid.'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      PressScale(
                        onTap: () {},
                        child: Container(
                          width: 40, height: 40,
                          decoration: const BoxDecoration(
                            color: SemaColors.card,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            PhosphorIconsRegular.magnifyingGlass,
                            size: 18, color: SemaColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Step-by-step audio guides. Saved on your phone.',
                    style: t.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 168,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _AidTile(entry: firstAidEntries[i]),
                childCount: firstAidEntries.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AidTile extends StatelessWidget {
  const _AidTile({required this.entry});
  final FirstAidEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PressScale(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: entry.accent.surface,
          borderRadius: BorderRadius.circular(SemaRadii.l),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(entry.icon, size: 26, color: entry.accent.ink),
            const Spacer(),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.titleLarge?.copyWith(
                fontSize: 15, height: 1.2, color: entry.accent.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              entry.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: entry.accent.ink.withValues(alpha: 0.65),
                letterSpacing: -0.05,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.play,
                        size: 10, color: entry.accent.ink,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        entry.duration,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: entry.accent.ink,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: entry.accent.ink,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    PhosphorIconsBold.arrowUpRight,
                    size: 12, color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
