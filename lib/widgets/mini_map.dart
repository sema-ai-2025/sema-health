import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/health_center.dart';
import '../theme/tokens.dart';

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

  static const _defaultCenter = LatLng(-1.9403, 29.8739);

  @override
  void initState() {
    super.initState();
    _ctrl = MapController();
  }

  @override
  void didUpdateWidget(MiniMap old) {
    super.didUpdateWidget(old);

    final hasUser   = widget.userPosition != null;
    final hasDest   = widget.selectedCenter != null;
    final routeOn   = widget.showRoute;
    final routeOff  = !routeOn && old.showRoute;
    final destChanged = widget.selectedCenter != old.selectedCenter;
    final posChanged  = widget.userPosition  != old.userPosition;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (routeOn && hasUser && hasDest && (old.showRoute == false || destChanged)) {
        // Zoom to fit both user dot and destination
        _ctrl.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints([widget.userPosition!, widget.selectedCenter!]),
            padding: const EdgeInsets.fromLTRB(48, 80, 48, 80),
          ),
        );
      } else if (routeOff && hasUser) {
        _ctrl.move(widget.userPosition!, 14);
      } else if (posChanged && hasUser && !routeOn) {
        _ctrl.move(widget.userPosition!, 14);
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

    return FlutterMap(
      mapController: _ctrl,
      options: MapOptions(
        initialCenter: widget.userPosition ?? _defaultCenter,
        initialZoom: 14,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sema.health',
        ),
        if (widget.centers.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final c in widget.centers)
                Marker(
                  point: LatLng(c.latitude, c.longitude),
                  width: 20,
                  height: 20,
                  child: Container(
                    decoration: BoxDecoration(
                      color: SemaColors.forest.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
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
                width: 28,
                height: 28,
                child: Container(
                  decoration: BoxDecoration(
                    color: SemaColors.forest,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: SemaColors.forest.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        if (widget.userPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.userPosition!,
                width: 36,
                height: 36,
                child: Container(
                  decoration: BoxDecoration(
                    color: SemaColors.forest,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: SemaColors.forest.withValues(alpha: 0.35),
                        blurRadius: 10,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
