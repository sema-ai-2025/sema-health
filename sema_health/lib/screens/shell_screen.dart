import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../data/seed.dart';
import '../theme/tokens.dart';
import 'first_aid_screen.dart';
import 'home_screen.dart';
import 'nearby_screen.dart';
import 'family_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, required this.language});
  final SemaLanguage language;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(language: widget.language),
      const NearbyScreen(),
      const FirstAidScreen(),
      const FamilyScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _NavBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static final _items = <_NavItem>[
    _NavItem('Home',      PhosphorIconsRegular.house,         PhosphorIconsFill.house),
    _NavItem('Care',      PhosphorIconsRegular.mapPin,        PhosphorIconsFill.mapPin),
    _NavItem('First aid', PhosphorIconsRegular.firstAidKit,   PhosphorIconsFill.firstAidKit),
    _NavItem('Family',    PhosphorIconsRegular.usersThree,    PhosphorIconsFill.usersThree),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SemaColors.bg,
        border: Border(top: BorderSide(color: SemaColors.hairlineSoft)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(_items.length, (i) {
              final selected = i == index;
              final item = _items[i];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 24,
                        color: selected ? SemaColors.ink : SemaColors.inkSoft,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          letterSpacing: 0.0,
                          color: selected
                              ? SemaColors.ink
                              : SemaColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
