import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../theme/tokens.dart';
import '../widgets/mini_map.dart';
import '../widgets/press_scale.dart';
import 'health_map_screen.dart';

/// Bespoke care/nearby screen — same DNA as the language picker.
/// A typography eyebrow + emphasis headline introduces the section, the
/// selected provider lives in a hero card that morphs through accent colors,
/// and a horizontal chip strip lets you scan all nearby options.
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

enum _NavState { browse, preview, active }

class _NearbyScreenState extends State<NearbyScreen> {
  int _index = 0;
  _NavState _state = _NavState.browse;
  int _modeIndex = 0; // 0 walk · 1 drive · 2 transit

  static const _modes = <_TravelMode>[
    _TravelMode('Walk',    PhosphorIconsRegular.personSimpleWalk),
    _TravelMode('Drive',   PhosphorIconsRegular.car),
    _TravelMode('Transit', PhosphorIconsRegular.bus),
  ];

  // Route options per provider — one per travel mode.
  static final _routes = <List<_RouteOption>>[
    [
      _RouteOption(eta: '7 min',  distance: '0.5 km', steps: _akuaWalk),
      _RouteOption(eta: '3 min',  distance: '0.6 km', steps: _akuaDrive),
      _RouteOption(eta: '14 min', distance: '0.9 km', steps: _akuaTransit),
    ],
    [
      _RouteOption(eta: '16 min', distance: '1.2 km', steps: _mensahWalk),
      _RouteOption(eta: '5 min',  distance: '1.4 km', steps: _mensahDrive),
      _RouteOption(eta: '11 min', distance: '1.6 km', steps: _mensahTransit),
    ],
    [
      _RouteOption(eta: '30 min', distance: '2.4 km', steps: _korleWalk),
      _RouteOption(eta: '8 min',  distance: '2.6 km', steps: _korleDrive),
      _RouteOption(eta: '17 min', distance: '2.8 km', steps: _korleTransit),
    ],
    [
      _RouteOption(eta: '11 min', distance: '0.8 km', steps: _voltaWalk),
      _RouteOption(eta: '4 min',  distance: '0.9 km', steps: _voltaDrive),
      _RouteOption(eta: '13 min', distance: '1.1 km', steps: _voltaTransit),
    ],
    [
      _RouteOption(eta: '19 min', distance: '1.5 km', steps: _esiWalk),
      _RouteOption(eta: '6 min',  distance: '1.7 km', steps: _esiDrive),
      _RouteOption(eta: '15 min', distance: '1.9 km', steps: _esiTransit),
    ],
  ];

  static final _providers = <_Provider>[
    _Provider(
      name: 'Auntie Akua',
      role: 'Trained midwife',
      distance: '0.5 km',
      walk: '7 min walk',
      icon: PhosphorIconsRegular.handHeart,
      open: true,
      tags: ['Twi', 'English'],
      accent: SemaAccent.mint,
    ),
    _Provider(
      name: 'Dr. Mensah',
      role: 'General practitioner',
      distance: '1.2 km',
      walk: '16 min walk',
      icon: PhosphorIconsRegular.stethoscope,
      open: true,
      tags: ['English'],
      accent: SemaAccent.blush,
    ),
    _Provider(
      name: 'Korle-Bu Clinic',
      role: 'Public hospital',
      distance: '2.4 km',
      walk: '30 min walk',
      icon: PhosphorIconsRegular.hospital,
      open: true,
      tags: ['24/7', 'English', 'Twi'],
      accent: SemaAccent.butter,
    ),
    _Provider(
      name: 'Volta Pharmacy',
      role: 'Pharmacy',
      distance: '0.8 km',
      walk: '11 min walk',
      icon: PhosphorIconsRegular.pill,
      open: false,
      tags: ['Opens 7am'],
      accent: SemaAccent.lilac,
    ),
    _Provider(
      name: 'Aunty Esi',
      role: 'Herbal practitioner',
      distance: '1.5 km',
      walk: '19 min walk',
      icon: PhosphorIconsRegular.leaf,
      open: true,
      tags: ['Ga', 'Twi'],
      accent: SemaAccent.sand,
    ),
  ];

  _Provider get _selected => _providers[_index];
  _RouteOption get _route => _routes[_index][_modeIndex];

  void _previewDirections() {
    setState(() {
      _state = _NavState.preview;
      _modeIndex = 0;
    });
  }

  void _startActive() {
    setState(() => _state = _NavState.active);
  }

  void _endDirections() {
    setState(() => _state = _NavState.browse);
  }

  void _selectProvider(int i) {
    setState(() {
      _index = i;
      // Reset to preview-walk when a new destination is picked mid-navigation
      // — prevents a stale "active" route for a different provider.
      if (_state == _NavState.active) _state = _NavState.preview;
      _modeIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxHeight;
          // When the user taps Start, the map takes the screen and the sheet
          // shrinks to a slim "now" strip overlay.
          final mapHeight = _state == _NavState.active
              ? available * 0.62
              : available * 0.32;
          final isActive = _state == _NavState.active;

          return Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                height: mapHeight,
                child: Stack(
                  children: [
                    const Positioned.fill(child: MiniMap()),
                    Positioned(
                      top: 0, left: 0, right: 0,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: Row(
                            children: [
                              Container(
                                width: 40, height: 40,
                                decoration: const BoxDecoration(
                                  color: SemaColors.bg,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'A',
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: SemaColors.forest,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              _CircleIcon(
                                icon: PhosphorIconsRegular.mapTrifold,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const HealthMapScreen(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _CircleIcon(
                                icon: PhosphorIconsRegular.bell,
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              _CircleIcon(
                                icon: PhosphorIconsRegular.slidersHorizontal,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Count pill hides during active navigation — replaced
                    // by the route's own ETA strip below.
                    if (!isActive)
                      Positioned(
                        left: 20, bottom: 38,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: SemaColors.ink,
                            borderRadius: BorderRadius.circular(SemaRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                PhosphorIconsRegular.mapPin,
                                size: 12, color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_providers.length} nearby',
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Expanded(
                child: Transform.translate(
                  offset: const Offset(0, -28),
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: SemaColors.bg,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0, 0.04),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: isActive
                          ? _ActiveNavStrip(
                              key: const ValueKey('active'),
                              provider: _selected,
                              route: _route,
                              modeIcon: _modes[_modeIndex].icon,
                              onEnd: _endDirections,
                            )
                          : _BrowseSheet(
                              key: const ValueKey('browse'),
                              providers: _providers,
                              index: _index,
                              modes: _modes,
                              modeIndex: _modeIndex,
                              navigating: _state == _NavState.preview,
                              selected: _selected,
                              route: _route,
                              onProviderTap: _selectProvider,
                              onGetDirections: _previewDirections,
                              onModeChanged: (i) =>
                                  setState(() => _modeIndex = i),
                              onCloseDirections: _endDirections,
                              onStart: _startActive,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bottom sheet for browse + preview states — drag handle, eyebrow + headline,
/// hero/nav card swap, and the provider chip strip.
class _BrowseSheet extends StatelessWidget {
  const _BrowseSheet({
    super.key,
    required this.providers,
    required this.index,
    required this.modes,
    required this.modeIndex,
    required this.navigating,
    required this.selected,
    required this.route,
    required this.onProviderTap,
    required this.onGetDirections,
    required this.onModeChanged,
    required this.onCloseDirections,
    required this.onStart,
  });

  final List<_Provider> providers;
  final int index;
  final List<_TravelMode> modes;
  final int modeIndex;
  final bool navigating;
  final _Provider selected;
  final _RouteOption route;
  final ValueChanged<int> onProviderTap;
  final VoidCallback onGetDirections;
  final ValueChanged<int> onModeChanged;
  final VoidCallback onCloseDirections;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
      children: [
        Center(
          child: Container(
            width: 38, height: 4,
            decoration: BoxDecoration(
              color: SemaColors.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Around you', style: t.labelMedium),
              const SizedBox(height: 6),
              RichText(
                text: TextSpan(
                  style: t.displayMedium!.copyWith(
                    fontSize: 28, height: 1.15, letterSpacing: -0.9,
                  ),
                  children: const [
                    TextSpan(text: 'Trusted '),
                    TextSpan(
                      text: 'care',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: ', minutes away.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim, child: child,
              ),
              child: navigating
                  ? _NavigationCard(
                      key: ValueKey('nav_${selected.name}'),
                      provider: selected,
                      modes: modes,
                      modeIndex: modeIndex,
                      route: route,
                      onModeChanged: onModeChanged,
                      onClose: onCloseDirections,
                      onStart: onStart,
                    )
                  : _ProviderHero(
                      key: ValueKey('hero_${selected.name}'),
                      provider: selected,
                      onGetDirections: onGetDirections,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            navigating ? 'Switch destination' : 'All nearby',
            style: t.labelMedium,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 116,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: providers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _ProviderChip(
              provider: providers[i],
              selected: i == index,
              onTap: () => onProviderTap(i),
            ),
          ),
        ),
      ],
    );
  }
}

/// Slim active-navigation strip — sits below the now-large map. Shows the
/// current step, ETA, total distance and an End button.
class _ActiveNavStrip extends StatelessWidget {
  const _ActiveNavStrip({
    super.key,
    required this.provider,
    required this.route,
    required this.modeIcon,
    required this.onEnd,
  });
  final _Provider provider;
  final _RouteOption route;
  final IconData modeIcon;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ink = provider.accent.ink;
    final next = route.steps.first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38, height: 4,
              decoration: BoxDecoration(
                color: SemaColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Current step row.
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: provider.accent.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(next.icon, size: 18, color: ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Now',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: SemaColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      next.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                        height: 1.3,
                        color: SemaColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                next.distance,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: SemaColors.inkMid,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ETA + End row.
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: SemaColors.card,
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  child: Row(
                    children: [
                      Icon(modeIcon, size: 14, color: SemaColors.ink),
                      const SizedBox(width: 8),
                      Text(
                        route.eta,
                        style: t.titleMedium?.copyWith(
                          fontSize: 14, fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 3, height: 3,
                        decoration: const BoxDecoration(
                          color: SemaColors.inkSoft,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        route.distance,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: SemaColors.inkMid,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'to ${provider.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: SemaColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PressScale(
                onTap: onEnd,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: SemaColors.danger,
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'End',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.05,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Provider {
  _Provider({
    required this.name,
    required this.role,
    required this.distance,
    required this.walk,
    required this.icon,
    required this.open,
    required this.tags,
    required this.accent,
  });
  final String name;
  final String role;
  final String distance;
  final String walk;
  final IconData icon;
  final bool open;
  final List<String> tags;
  final SemaAccent accent;
}

/// Hero provider card — selected provider in display weight, with role icon,
/// walk/distance pills, language tags, and a Visit CTA.
class _ProviderHero extends StatelessWidget {
  const _ProviderHero({
    super.key,
    required this.provider,
    required this.onGetDirections,
  });
  final _Provider provider;
  final VoidCallback onGetDirections;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ink = provider.accent.ink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        color: provider.accent.surface,
        borderRadius: BorderRadius.circular(SemaRadii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(SemaRadii.s),
                ),
                alignment: Alignment.center,
                child: Icon(provider.icon, size: 22, color: ink),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    provider.role,
                    key: ValueKey('${provider.name}_role'),
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                      color: ink.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
              _StatusDot(open: provider.open, ink: ink),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.18),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Text(
              provider.name,
              key: ValueKey(provider.name),
              style: t.displayMedium!.copyWith(
                fontSize: 28, height: 1.05, letterSpacing: -0.9,
                fontWeight: FontWeight.w800, color: ink,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Pill(
                icon: PhosphorIconsRegular.personSimpleWalk,
                label: provider.walk,
                ink: ink,
              ),
              const SizedBox(width: 8),
              _Pill(
                icon: PhosphorIconsRegular.mapPin,
                label: provider.distance,
                ink: ink,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6, runSpacing: 6,
            children: [
              for (final tag in provider.tags)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9, vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(SemaRadii.pill),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                      color: ink,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PressScale(
                  onTap: onGetDirections,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(SemaRadii.pill),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          PhosphorIconsBold.navigationArrow,
                          size: 14, color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Get directions',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PressScale(
                onTap: () {},
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsRegular.phone,
                    size: 18, color: ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.ink});
  final IconData icon;
  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(SemaRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: ink),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ink,
              letterSpacing: -0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.open, required this.ink});
  final bool open;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(SemaRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(
              color: open ? SemaColors.online : SemaColors.inkSoft,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            open ? 'Open' : 'Closed',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderChip extends StatelessWidget {
  const _ProviderChip({
    required this.provider,
    required this.selected,
    required this.onTap,
  });
  final _Provider provider;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 156,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: selected ? SemaColors.ink : SemaColors.bg,
          borderRadius: BorderRadius.circular(SemaRadii.l),
          border: Border.all(
            color: selected ? SemaColors.ink : SemaColors.hairline,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    color: provider.accent.surface,
                    shape: BoxShape.circle,
                  ),
                ),
                const Spacer(),
                Icon(
                  provider.icon,
                  size: 16,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.8)
                      : SemaColors.inkMuted,
                ),
              ],
            ),
            const Spacer(),
            Text(
              provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: selected ? Colors.white : SemaColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${provider.role} · ${provider.distance}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: selected
                    ? Colors.white.withValues(alpha: 0.6)
                    : SemaColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: const BoxDecoration(
          color: SemaColors.bg,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: SemaColors.ink),
      ),
    );
  }
}

// ─────────── Directions ───────────

class _TravelMode {
  const _TravelMode(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _RouteOption {
  const _RouteOption({
    required this.eta,
    required this.distance,
    required this.steps,
  });
  final String eta;
  final String distance;
  final List<_Step> steps;
}

class _Step {
  const _Step(this.icon, this.text, this.distance);
  final IconData icon;
  final String text;
  final String distance;
}

/// Collapsed directions card. The hero shrinks to a status header + mode
/// segmented control + ETA + turn-by-turn step list.
class _NavigationCard extends StatelessWidget {
  const _NavigationCard({
    super.key,
    required this.provider,
    required this.modes,
    required this.modeIndex,
    required this.route,
    required this.onModeChanged,
    required this.onClose,
    required this.onStart,
  });
  final _Provider provider;
  final List<_TravelMode> modes;
  final int modeIndex;
  final _RouteOption route;
  final ValueChanged<int> onModeChanged;
  final VoidCallback onClose;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ink = provider.accent.ink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
      decoration: BoxDecoration(
        color: provider.accent.surface,
        borderRadius: BorderRadius.circular(SemaRadii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact destination header.
          Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(SemaRadii.s),
                ),
                alignment: Alignment.center,
                child: Icon(provider.icon, size: 16, color: ink),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'En route to',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: ink.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      provider.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
              PressScale(
                onTap: onClose,
                child: Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(PhosphorIconsBold.x, size: 14, color: ink),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Mode segmented control.
          _ModeSegmentedControl(
            modes: modes,
            index: modeIndex,
            ink: ink,
            onChanged: onModeChanged,
          ),

          const SizedBox(height: 16),

          // Big ETA + distance.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                route.eta,
                style: t.displayLarge!.copyWith(
                  fontSize: 36, height: 1.0, letterSpacing: -1.4,
                  fontWeight: FontWeight.w800, color: ink,
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '· ${route.distance}',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ink.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Turn-by-turn steps.
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(SemaRadii.l),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (int i = 0; i < route.steps.length; i++)
                  _StepRow(
                    step: route.steps[i],
                    ink: ink,
                    first: i == 0,
                    last: i == route.steps.length - 1,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Start CTA — collapses the sheet so the map dominates.
          PressScale(
            onTap: onStart,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(SemaRadii.pill),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    PhosphorIconsBold.navigationArrow,
                    size: 14, color: Colors.white,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Start',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.1,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({
    required this.modes,
    required this.index,
    required this.ink,
    required this.onChanged,
  });
  final List<_TravelMode> modes;
  final int index;
  final Color ink;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(SemaRadii.pill),
      ),
      child: Row(
        children: List.generate(modes.length, (i) {
          final selected = i == index;
          final m = modes[i];
          return Expanded(
            child: PressScale(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: selected ? ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(SemaRadii.pill),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      m.icon,
                      size: 14,
                      color: selected ? Colors.white : ink.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      m.label,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.05,
                        color: selected ? Colors.white : ink.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.ink,
    required this.first,
    required this.last,
  });
  final _Step step;
  final Color ink;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Connector + icon column.
          SizedBox(
            width: 28,
            child: Column(
              children: [
                if (!first)
                  Container(width: 2, height: 6,
                      color: ink.withValues(alpha: 0.18)),
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: first ? ink : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    step.icon,
                    size: 13,
                    color: first ? Colors.white : ink,
                  ),
                ),
                if (!last)
                  Container(width: 2, height: 6,
                      color: ink.withValues(alpha: 0.18)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              step.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 13,
                fontWeight: first ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: -0.05,
                height: 1.3,
                color: ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            step.distance,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: ink.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────── Mock route steps (offline demo data) ───────────

const _akuaWalk = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Head north on Liberation Rd', '180 m'),
  _Step(PhosphorIconsBold.arrowBendUpRight,   'Turn right onto Kanda Hwy',   '220 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Auntie Akua',        '0 m'),
];
const _akuaDrive = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Liberation Rd north',          '300 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Auntie Akua',        '0 m'),
];
const _akuaTransit = <_Step>[
  _Step(PhosphorIconsBold.personSimpleWalk,   'Walk to Adabraka stop',        '180 m'),
  _Step(PhosphorIconsBold.bus,                'Trotro · 2 stops',             '600 m'),
  _Step(PhosphorIconsBold.flag,               'Walk to Auntie Akua',          '120 m'),
];

const _mensahWalk = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Head west on Ring Rd',         '450 m'),
  _Step(PhosphorIconsBold.arrowBendUpLeft,    'Turn left at the lights',      '300 m'),
  _Step(PhosphorIconsBold.arrowUp,            'Continue past the market',     '350 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Dr. Mensah',         '0 m'),
];
const _mensahDrive = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Ring Rd west',                 '900 m'),
  _Step(PhosphorIconsBold.arrowBendUpLeft,    'Left onto Castle St',          '400 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Dr. Mensah',         '0 m'),
];
const _mensahTransit = <_Step>[
  _Step(PhosphorIconsBold.personSimpleWalk,   'Walk to Ring Rd stop',         '160 m'),
  _Step(PhosphorIconsBold.bus,                'Trotro · 4 stops',             '1.1 km'),
  _Step(PhosphorIconsBold.flag,               'Walk to Dr. Mensah',           '240 m'),
];

const _korleWalk = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'South on Independence Ave',    '900 m'),
  _Step(PhosphorIconsBold.arrowBendUpRight,   'Right onto Guggisberg Ave',    '800 m'),
  _Step(PhosphorIconsBold.arrowUp,            'Pass the main gate',           '500 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Korle-Bu',           '0 m'),
];
const _korleDrive = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Independence Ave south',       '1.3 km'),
  _Step(PhosphorIconsBold.arrowBendUpRight,   'Right onto Guggisberg',        '1.0 km'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Korle-Bu',           '0 m'),
];
const _korleTransit = <_Step>[
  _Step(PhosphorIconsBold.personSimpleWalk,   'Walk to 37 stop',              '220 m'),
  _Step(PhosphorIconsBold.bus,                'Trotro · 6 stops',             '2.0 km'),
  _Step(PhosphorIconsBold.flag,               'Walk to the entrance',         '320 m'),
];

const _voltaWalk = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Head east on Adabraka Rd',     '350 m'),
  _Step(PhosphorIconsBold.arrowBendUpRight,   'Right at the junction',        '280 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Volta Pharmacy',     '0 m'),
];
const _voltaDrive = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Adabraka Rd east',             '600 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Volta Pharmacy',     '0 m'),
];
const _voltaTransit = <_Step>[
  _Step(PhosphorIconsBold.personSimpleWalk,   'Walk to Adabraka stop',        '180 m'),
  _Step(PhosphorIconsBold.bus,                'Trotro · 3 stops',             '700 m'),
  _Step(PhosphorIconsBold.flag,               'Walk to the pharmacy',         '180 m'),
];

const _esiWalk = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Head north on Tudu Rd',        '500 m'),
  _Step(PhosphorIconsBold.arrowBendUpLeft,    'Left at the herb market',      '600 m'),
  _Step(PhosphorIconsBold.arrowUp,            'Continue past the school',     '380 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Aunty Esi',          '0 m'),
];
const _esiDrive = <_Step>[
  _Step(PhosphorIconsBold.arrowUp,            'Tudu Rd north',                '900 m'),
  _Step(PhosphorIconsBold.arrowBendUpLeft,    'Left onto Lartebiokorshie',    '800 m'),
  _Step(PhosphorIconsBold.flag,               'Arrive at Aunty Esi',          '0 m'),
];
const _esiTransit = <_Step>[
  _Step(PhosphorIconsBold.personSimpleWalk,   'Walk to Tudu stop',            '200 m'),
  _Step(PhosphorIconsBold.bus,                'Trotro · 4 stops',             '1.3 km'),
  _Step(PhosphorIconsBold.flag,               'Walk to Aunty Esi',            '380 m'),
];
