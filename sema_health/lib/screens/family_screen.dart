import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import '../widgets/press_scale.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  static const _members = <(String, String, String)>[
    ('A', 'Ama',  'You · 34'),
    ('K', 'Kojo', 'Son · 6'),
    ('E', 'Esi',  'Daughter · 3'),
    ('Y', 'Yaa',  'Mother · 68'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          Text(
            'Family',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'One phone, your whole household.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          for (int i = 0; i < _members.length; i++)
            _MemberRow(
              initial: _members[i].$1,
              name: _members[i].$2,
              meta: _members[i].$3,
              active: i == 0,
              showDivider: i != _members.length - 1,
            ),
          const SizedBox(height: 16),
          _AddMember(),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.initial,
    required this.name,
    required this.meta,
    required this.active,
    required this.showDivider,
  });
  final String initial;
  final String name;
  final String meta;
  final bool active;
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
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: SemaColors.forest,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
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
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13, color: SemaColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (active)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: SemaColors.card,
                  borderRadius: BorderRadius.circular(SemaRadii.pill),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: SemaColors.forest,
                  ),
                ),
              )
            else
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: SemaColors.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _AddMember extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
        decoration: BoxDecoration(
          color: SemaColors.bg,
          borderRadius: BorderRadius.circular(SemaRadii.l),
          border: Border.all(color: SemaColors.hairline),
        ),
        child: const Row(
          children: [
            Icon(Icons.add_rounded, color: SemaColors.inkMid, size: 20),
            SizedBox(width: 10),
            Text(
              'Add a family member',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: SemaColors.ink,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
