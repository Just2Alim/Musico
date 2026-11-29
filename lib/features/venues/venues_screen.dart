import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/venue.dart';
import '../../domain/use_cases/load_venues.dart';

class VenuesScreen extends StatefulWidget {
  const VenuesScreen({super.key});

  @override
  State<VenuesScreen> createState() => _VenuesScreenState();
}

class _VenuesScreenState extends State<VenuesScreen> {
  late Future<List<Venue>> _venuesFuture;
  GoogleMapController? _mapController;
  Position? _position;
  String? _locationError;

  static const _mapsKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const _defaultPosition = LatLng(43.2383, 76.9455);

  @override
  void initState() {
    super.initState();
    _venuesFuture = _loadVenues();
  }

  Future<List<Venue>> _loadVenues() async {
    return context.read<LoadVenues>()();
  }

  Future<void> _locateMe() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _locationError = 'Доступ к геопозиции не разрешён.');
        return;
      }
      final current = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _position = current;
        _locationError = null;
      });
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(current.latitude, current.longitude),
          13,
        ),
      );
    } on LocationServiceDisabledException {
      if (mounted)
        setState(() => _locationError = 'Включите службы геолокации.');
    } catch (_) {
      if (mounted)
        setState(() => _locationError = 'Не удалось определить место.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Концертные площадки'),
      actions: [
        IconButton(
          tooltip: 'Обновить площадки',
          onPressed: () => setState(() => _venuesFuture = _loadVenues()),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: FutureBuilder<List<Venue>>(
      future: _venuesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _MessageState(
            message:
                'Не удалось загрузить площадки. Проверьте Supabase и сеть.',
            onRetry: () => setState(() => _venuesFuture = _loadVenues()),
          );
        }
        final venues = snapshot.data ?? const <Venue>[];
        if (venues.isEmpty) {
          return _MessageState(
            message: 'Площадки пока не добавлены в каталог Supabase.',
            onRetry: () => setState(() => _venuesFuture = _loadVenues()),
          );
        }
        final markers = venues
            .map(
              (venue) => Marker(
                markerId: MarkerId('venue-${venue.id}'),
                position: LatLng(venue.latitude, venue.longitude),
                infoWindow: InfoWindow(
                  title: venue.name,
                  snippet: venue.address,
                ),
              ),
            )
            .toSet();
        final theme = Theme.of(context);
        return Column(
          children: [
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: .42,
                        ),
                      ),
                    ),
                    child: _mapsKey.isEmpty || kIsWeb
                        ? _MapSetupNotice(hasKey: _mapsKey.isNotEmpty)
                        : GoogleMap(
                            initialCameraPosition: const CameraPosition(
                              target: _defaultPosition,
                              zoom: 11,
                            ),
                            markers: markers,
                            myLocationEnabled: _position != null,
                            onMapCreated: (controller) =>
                                _mapController = controller,
                          ),
                  ),
                ),
              ),
            ),
            if (_locationError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer.withValues(
                      alpha: .58,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _locationError!,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Рядом с тобой',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${venues.length} ${_venueCountLabel(venues.length)} в каталоге',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Моё местоположение',
                    onPressed: _locateMe,
                    icon: const Icon(Icons.my_location),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: venues.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final venue = venues[index];
                  return Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                        child: const Icon(Icons.music_note_rounded),
                      ),
                      title: Text(venue.name),
                      subtitle: Text(venue.address),
                      trailing: const Icon(Icons.arrow_outward_rounded),
                      onTap: _mapController == null
                          ? null
                          : () => _mapController!.animateCamera(
                              CameraUpdate.newLatLngZoom(
                                LatLng(venue.latitude, venue.longitude),
                                15,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    ),
  );
}

String _venueCountLabel(int count) {
  final remainder100 = count % 100;
  final remainder10 = count % 10;
  if (remainder100 >= 11 && remainder100 <= 14) return 'площадок';
  if (remainder10 == 1) return 'площадка';
  if (remainder10 >= 2 && remainder10 <= 4) return 'площадки';
  return 'площадок';
}

class _MapSetupNotice extends StatelessWidget {
  const _MapSetupNotice({required this.hasKey});
  final bool hasKey;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.map_outlined,
              size: 38,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              hasKey
                  ? 'Карта доступна в нативной Android/iOS сборке. В Web отображается список площадок.'
                  : 'Добавьте ограниченный Google Maps API key для включения карты. Список площадок доступен ниже.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.location_off_outlined,
            size: 38,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
        ],
      ),
    ),
  );
}
