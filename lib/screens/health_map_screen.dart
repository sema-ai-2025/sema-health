import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../data/health_center.dart';
import '../theme/tokens.dart';

class HealthMapScreen extends StatefulWidget {
  const HealthMapScreen({super.key});

  @override
  State<HealthMapScreen> createState() => _HealthMapScreenState();
}

class _HealthMapScreenState extends State<HealthMapScreen> {
  late final MapController _mapController;
  List<HealthCenter> _centers = [];
  bool _loading = true;
  HealthCenter? _selected;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _load();
  }

  Future<void> _load() async {
    final centers = await loadHealthCenters();
    if (!mounted) return;
    setState(() {
      _centers = centers;
      _loading = false;
    });
    if (centers.isNotEmpty) {
      final lats = centers.map((c) => c.latitude);
      final lons = centers.map((c) => c.longitude);
      final bounds = LatLngBounds(
        LatLng(lats.reduce((a, b) => a < b ? a : b), lons.reduce((a, b) => a < b ? a : b)),
        LatLng(lats.reduce((a, b) => a > b ? a : b), lons.reduce((a, b) => a > b ? a : b)),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(48),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SemaColors.bg,
      appBar: AppBar(
        backgroundColor: SemaColors.bg,
        foregroundColor: SemaColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Health Centers',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: SemaColors.ink,
          ),
        ),
        actions: [
          if (!_loading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_centers.length} centers',
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SemaColors.inkMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_loading)
            const Center(
              child: CircularProgressIndicator(strokeWidth: 2, color: SemaColors.forest),
            )
          else
            FlutterMap(
              mapController: _mapController,
              options: const MapOptions(
                initialCenter: LatLng(-1.9403, 29.8739),
                initialZoom: 10,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sema.health',
                ),
                MarkerLayer(
                  markers: [
                    for (final c in _centers)
                      Marker(
                        point: LatLng(c.latitude, c.longitude),
                        width: 28,
                        height: 28,
                        child: GestureDetector(
                          onTap: () => setState(() => _selected = c),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _selected == c
                                  ? SemaColors.forest
                                  : SemaColors.forest.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: _selected == c ? 3 : 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: SemaColors.forest.withValues(alpha: 0.25),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: _selected == c
                                ? const Icon(
                                    PhosphorIconsBold.mapPin,
                                    size: 12,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          if (_selected != null)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: _CenterCard(
                center: _selected!,
                onClose: () => setState(() => _selected = null),
              ),
            ),
        ],
      ),
    );
  }
}

class _CenterCard extends StatelessWidget {
  const _CenterCard({required this.center, required this.onClose});
  final HealthCenter center;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: SemaColors.bg,
        borderRadius: BorderRadius.circular(SemaRadii.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: SemaColors.card,
              borderRadius: BorderRadius.circular(SemaRadii.s),
            ),
            alignment: Alignment.center,
            child: const Icon(
              PhosphorIconsRegular.hospital,
              size: 20,
              color: SemaColors.forest,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  center.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: SemaColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  center.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: SemaColors.inkMuted,
                  ),
                ),
                if (center.rating != null && center.rating! > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '★ ${center.rating!.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: SemaColors.coffee,
                    ),
                  ),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: SemaColors.card,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(PhosphorIconsBold.x, size: 13, color: SemaColors.inkMid),
            ),
          ),
        ],
      ),
    );
  }
}
