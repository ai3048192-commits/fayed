import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/content_models.dart';
import '../../domain/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';
import '../info/info_screens.dart' show openExternal;

final _locationsProvider = FutureProvider.autoDispose.family<List<FacilityLocation>, String?>(
  (ref, gov) => ref.watch(contentRepoProvider).locations(governorate: gov),
);

/// Center of Egypt, used until the user's location or a facility is known.
const _egypt = LatLng(26.8, 30.8);

/// Driving directions in Google Maps (pin if coordinates exist, else address).
Uri directionsUri(FacilityLocation f) => f.hasCoords
    ? Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${f.latitude},${f.longitude}'})
    : Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${f.name}, ${f.address}, ${f.governorate}'});

String _distance(AppLocalizations l, double meters) =>
    meters < 1000 ? l.mapMeters(meters.round()) : l.mapKm((meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0));

/// Pharmacies and charities on a map (or a list), with distance from the
/// user, working hours, a call button and directions.
class LocationsScreen extends ConsumerStatefulWidget {
  const LocationsScreen({super.key});

  @override
  ConsumerState<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends ConsumerState<LocationsScreen> {
  final _map = MapController();
  String? _gov;
  bool _showMap = true;
  Position? _me;
  bool _locating = false;
  String? _selected;

  Future<void> _locate() async {
    final l = context.l10n;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) showToast(context, l.mapLocationOff, error: true);
        return;
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        if (mounted) showToast(context, l.mapLocationDenied, error: true);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)),
      );
      if (!mounted) return;
      setState(() => _me = pos);
      if (_showMap) _map.move(LatLng(pos.latitude, pos.longitude), 13);
    } catch (_) {
      if (mounted) showToast(context, l.mapLocationError, error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  double? _meters(FacilityLocation f) {
    final me = _me;
    if (me == null || !f.hasCoords) return null;
    return Geolocator.distanceBetween(me.latitude, me.longitude, f.latitude!, f.longitude!);
  }

  List<FacilityLocation> _sorted(List<FacilityLocation> list) {
    if (_me == null) return list;
    final s = [...list];
    s.sort((a, b) => (_meters(a) ?? double.infinity).compareTo(_meters(b) ?? double.infinity));
    return s;
  }

  void _fit(List<FacilityLocation> list) {
    final pts = [for (final f in list) if (f.hasCoords) LatLng(f.latitude!, f.longitude!)];
    if (pts.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        if (pts.length == 1) {
          _map.move(pts.first, 14);
        } else {
          _map.fitCamera(CameraFit.coordinates(coordinates: pts, padding: const EdgeInsets.all(48), maxZoom: 15));
        }
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = ref.watch(_locationsProvider(_gov));
    ref.listen(_locationsProvider(_gov), (_, next) {
      final v = next.value;
      if (v != null && _me == null && _showMap) _fit(v);
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(l.infoLocations),
        actions: [
          IconButton(
            tooltip: _showMap ? l.mapShowList : l.mapShowMap,
            icon: Icon(_showMap ? AppIcons.list : AppIcons.map),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, Space.x2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: AppDropdown<String>(
                label: l.governorate,
                items: ['', ...egyptGovernorates],
                value: _gov ?? '',
                itemLabel: (g) => g.isEmpty ? l.infoAllGovernorates : g,
                onChanged: (v) => setState(() {
                  _gov = (v == null || v.isEmpty) ? null : v;
                  _selected = null;
                }),
              ),
            ),
            const SizedBox(width: Space.gap),
            SizedBox(
              height: Touch.min,
              child: FilledButton.tonalIcon(
                onPressed: _locating ? null : _locate,
                icon: _locating
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(AppIcons.locate, size: IconSizes.m),
                label: Text(l.mapNearMe),
              ),
            ),
          ]),
        ),
        Expanded(
          child: AsyncView(
            value: items,
            onRetry: () => ref.invalidate(_locationsProvider(_gov)),
            data: (raw) {
              if (raw.isEmpty) {
                return EmptyState(icon: AppIcons.mapPin, title: l.infoNoLocations, body: l.infoNoLocationsBody);
              }
              final list = _sorted(raw);
              return _showMap ? _mapView(list) : _listView(list);
            },
          ),
        ),
      ]),
    );
  }

  Widget _mapView(List<FacilityLocation> list) {
    final l = context.l10n;
    final c = context.colors;
    final selected = list.where((f) => f.id == _selected).firstOrNull;
    final withCoords = list.where((f) => f.hasCoords).toList();
    final me = _me;
    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: withCoords.isEmpty ? _egypt : LatLng(withCoords.first.latitude!, withCoords.first.longitude!),
          initialZoom: withCoords.isEmpty ? 5.5 : 11,
          onTap: (_, _) => setState(() => _selected = null),
          onMapReady: () => _fit(list),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'app.fayed.fayed',
          ),
          MarkerLayer(markers: [
            for (final f in withCoords)
              Marker(
                point: LatLng(f.latitude!, f.longitude!),
                width: 44,
                height: 44,
                child: Semantics(
                  button: true,
                  label: f.name,
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = f.id),
                    child: Container(
                      decoration: BoxDecoration(
                        color: f.id == _selected ? c.accent : (f.type == 'charity' ? c.info : c.primary),
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: 3),
                        boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x33000000))],
                      ),
                      child: Icon(
                        f.type == 'charity' ? AppIcons.heartHandshake : AppIcons.pill,
                        size: 20,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            if (me != null)
              Marker(
                point: LatLng(me.latitude, me.longitude),
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F80ED),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
          ]),
          SimpleAttributionLayer(builder: (_) => const Text('© OpenStreetMap contributors')),
        ],
      ),
      if (withCoords.length < list.length)
        PositionedDirectional(
          top: Space.x2,
          start: Space.x3,
          end: Space.x3,
          child: Material(
            color: c.surface.withValues(alpha: .92),
            borderRadius: Radii.smallR,
            child: Padding(
              padding: const EdgeInsets.all(Space.x2),
              child: Text(l.mapSomeWithoutPin(list.length - withCoords.length), style: context.text.bodySmall),
            ),
          ),
        ),
      if (selected != null)
        PositionedDirectional(
          start: Space.x3,
          end: Space.x3,
          bottom: Space.x4,
          child: _FacilityDetails(facility: selected, meters: _meters(selected)),
        ),
    ]);
  }

  Widget _listView(List<FacilityLocation> list) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(_locationsProvider(_gov)),
        child: ListView.separated(
          padding: const EdgeInsets.all(Space.screen),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
          itemBuilder: (_, i) => _FacilityDetails(
            facility: list[i],
            meters: _meters(list[i]),
            onShowOnMap: list[i].hasCoords
                ? () {
                    setState(() {
                      _showMap = true;
                      _selected = list[i].id;
                    });
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _map.move(LatLng(list[i].latitude!, list[i].longitude!), 15),
                    );
                  }
                : null,
          ),
        ),
      );
}

class _FacilityDetails extends StatelessWidget {
  const _FacilityDetails({required this.facility, this.meters, this.onShowOnMap});
  final FacilityLocation facility;
  final double? meters;
  final VoidCallback? onShowOnMap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final f = facility;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          IconTile(icon: f.type == 'charity' ? AppIcons.heartHandshake : AppIcons.building, size: 40),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.name, style: context.text.titleMedium),
              Text('${f.type == 'charity' ? l.infoCharity : l.infoPharmacy} • ${f.governorate}',
                  style: context.text.bodySmall),
            ]),
          ),
          if (meters != null) StatusBadge(label: _distance(l, meters!), tone: Tone.primary, icon: AppIcons.navigation),
        ]),
        const SizedBox(height: Space.x2),
        Row(children: [
          Icon(AppIcons.mapPin, size: IconSizes.s, color: c.textSecondary),
          const SizedBox(width: Space.x1),
          Expanded(child: Text(f.address, style: context.text.bodyMedium)),
        ]),
        const SizedBox(height: Space.x1),
        Row(children: [
          Icon(AppIcons.clock, size: IconSizes.s, color: c.textSecondary),
          const SizedBox(width: Space.x1),
          Expanded(
            child: Text(f.workingHours.isNotEmpty ? f.workingHours : l.mapHoursUnknown, style: context.text.bodySmall),
          ),
        ]),
        const SizedBox(height: Space.x3),
        Row(children: [
          Expanded(
            child: PrimaryButton(
              label: l.mapDirections,
              icon: AppIcons.navigation,
              onPressed: () => openExternal(context, directionsUri(f)),
            ),
          ),
          if (f.phone.isNotEmpty) ...[
            const SizedBox(width: Space.gap),
            IconButton.outlined(
              tooltip: l.infoCall,
              icon: const Icon(AppIcons.phone),
              onPressed: () => openExternal(context, Uri(scheme: 'tel', path: f.phone.replaceAll(RegExp(r'[^0-9+]'), ''))),
            ),
          ],
          if (onShowOnMap != null) ...[
            const SizedBox(width: Space.gap),
            IconButton.outlined(tooltip: l.mapShowMap, icon: const Icon(AppIcons.map), onPressed: onShowOnMap),
          ],
        ]),
      ]),
    );
  }
}
