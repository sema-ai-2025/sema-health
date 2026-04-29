import 'package:flutter/material.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';

class FirstAidScreen extends StatelessWidget {
  const FirstAidScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'First aid',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
              ),
              PressScale(
                onTap: () {},
                child: Container(
                  width: 40, height: 40,
                  decoration: const BoxDecoration(
                    color: SemaColors.card,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.search_rounded,
                      size: 19, color: SemaColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Step-by-step audio guides. Saved on your phone.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          for (int i = 0; i < firstAidEntries.length; i++)
            _AidRow(
              entry: firstAidEntries[i],
              showDivider: i != firstAidEntries.length - 1,
            ),
        ],
      ),
    );
  }
}

class _AidRow extends StatelessWidget {
  const _AidRow({required this.entry, required this.showDivider});
  final FirstAidEntry entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(
                  bottom: BorderSide(color: SemaColors.hairlineSoft),
                )
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: SemaColors.card,
                borderRadius: BorderRadius.circular(SemaRadii.s),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 20, color: SemaColors.forest,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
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
                    entry.subtitle,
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
              entry.duration,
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
