import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../data/health_center.dart';
import '../theme/tokens.dart';

const _tileUrl = 'assets/map_tiles/{z}/{x}/{y}.png';

class MiniMap extends StatefulWidget {
  const MiniMap({
    super.key,
    this.userPosition,
    this.centers = const [],
    this.selectedCenter,
    this.showRoute = false,
  });

  final LatLng? userPosition;
  final List<HealthCenter> centers;
  final LatLng? selectedCenter;
  final bool showRoute;

  @override
  State<MiniMap> createState() => _MiniMapState();
}

class _MiniMapState extends State<MiniMap> {
  late final MapController _ctrl;

  static const _defaultCenter = LatLng(43.2081, -71.5376); // Concord, NH

  @override
  void initState() {
    super.initState();
    _ctrl = MapController();
  }

  @override
  void didUpdateWidget(MiniMap old) {
    super.didUpdateWidget(old);
    final hasUser = widget.userPosition != null;
    final hasDest = widget.selectedCenter != null;
    final routeOn = widget.showRoute;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (routeOn && hasUser && hasDest &&
          (!old.showRoute || widget.selectedCenter != old.selectedCenter)) {
        _ctrl.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(
              [widget.userPosition!, widget.selectedCenter!],
            ),
            padding: const EdgeInsets.fromLTRB(48, 80, 48, 80),
          ),
        );
      } else if (!routeOn && old.showRoute && hasUser) {
        _ctrl.move(widget.userPosition!, 10);
      } else if (widget.userPosition != old.userPosition && hasUser && !routeOn) {
        _ctrl.move(widget.userPosition!, 10);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final routePoints = widget.showRoute &&
            widget.userPosition != null &&
            widget.selectedCenter != null
        ? [widget.userPosition!, widget.selectedCenter!]
        : <LatLng>[];

    return Stack(
      children: [
        FlutterMap(
      mapController: _ctrl,
      options: MapOptions(
        initialCenter: widget.userPosition ?? _defaultCenter,
        initialZoom: 10,
        minZoom: 8,
        maxZoom: 18,
      ),
      children: [
        TileLayer(
          urlTemplate: _tileUrl,
          tileProvider: AssetTileProvider(),
          userAgentPackageName: 'com.sema.health',
          minNativeZoom: 8,
          maxNativeZoom: 10,
          errorTileCallback: (_, _, _) {},
        ),
        if (widget.centers.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final c in widget.centers)
                Marker(
                  point: LatLng(c.latitude, c.longitude),
                  width: 28,
                  height: 36,
                  alignment: Alignment.bottomCenter,
                  child: Icon(
                    PhosphorIconsBold.mapPin,
                    size: 28,
                    color: SemaColors.forest.withValues(alpha: 0.75),
                    shadows: const [
                      Shadow(
                        color: Color(0x44000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (routePoints.isNotEmpty)
          PolylineLayer(
            polylines: [
              Polyline(
                points: routePoints,
                strokeWidth: 4,
                color: SemaColors.forest,
                pattern: StrokePattern.dashed(segments: const [12.0, 8.0]),
              ),
            ],
          ),
        if (widget.selectedCenter != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.selectedCenter!,
                width: 36,
                height: 44,
                alignment: Alignment.bottomCenter,
                child: const Icon(
                  PhosphorIconsBold.mapPin,
                  size: 36,
                  color: SemaColors.forest,
                  shadows: [
                    Shadow(
                      color: Color(0x55000000),
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        if (widget.userPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.userPosition!,
                width: 52,
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55FF0000),
                            blurRadius: 6,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
        ),
        Positioned(
          right: 12,
          bottom: 48,
          child: Column(
            children: [
              _ZoomButton(icon: Icons.add, onTap: () => _ctrl.move(_ctrl.camera.center, _ctrl.camera.zoom + 1)),
              const SizedBox(height: 4),
              _ZoomButton(icon: Icons.remove, onTap: () => _ctrl.move(_ctrl.camera.center, _ctrl.camera.zoom - 1)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: SemaColors.ink),
      ),
    );
  }
}
