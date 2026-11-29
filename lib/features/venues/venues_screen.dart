import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/venue.dart';
import '../../domain/use_cases/load_venues.dart';
import '../../themes/app_theme.dart';

class VenuesScreen extends StatefulWidget {
  const VenuesScreen({super.key});

  @override
  State<VenuesScreen> createState() => _VenuesScreenState();
}

class _VenuesScreenState extends State<VenuesScreen> {
  static const _almaty = LatLng(43.2383, 76.9455);
  static final _ticketonUrl = Uri.parse('https://ticketon.kz/almaty/concerts');

  final MapController _mapController = MapController();
  late Future<List<Venue>> _venuesFuture;
  int? _selectedVenueId;
  Position? _position;
  String? _locationError;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _venuesFuture = _loadVenues();
  }

  Future<List<Venue>> _loadVenues() => context.read<LoadVenues>()();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _refreshVenues() => setState(() => _venuesFuture = _loadVenues());

  Future<void> _openTicketon() async {
    final opened = await launchUrl(
      _ticketonUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть афишу Ticketon.')),
      );
    }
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
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _position = position;
        _locationError = null;
      });
      if (_mapReady) {
        _mapController.move(LatLng(position.latitude, position.longitude), 13);
      }
    } on LocationServiceDisabledException {
      if (mounted) {
        setState(() => _locationError = 'Включите службы геолокации.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _locationError = 'Не удалось определить место.');
      }
    }
  }

  void _focusVenue(Venue venue) {
    setState(() => _selectedVenueId = venue.id);
    if (_mapReady && venue.hasValidCoordinates) {
      _mapController.move(LatLng(venue.latitude, venue.longitude), 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Venue>>(
          future: _venuesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _LoadState(
                message: 'Не удалось загрузить площадки из каталога.',
                onRetry: _refreshVenues,
                onTicketon: _openTicketon,
              );
            }

            final venues = (snapshot.data ?? const <Venue>[])
                .where((venue) => venue.hasValidCoordinates)
                .toList(growable: false);
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: _SceneHeader(
                      venueCount: venues.length,
                      onRefresh: _refreshVenues,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      height: 324,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Stack(
                          children: [
                            FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: _position == null
                                    ? _almaty
                                    : LatLng(
                                        _position!.latitude,
                                        _position!.longitude,
                                      ),
                                initialZoom: 11.4,
                                minZoom: 3,
                                maxZoom: 18,
                                onMapReady: () => _mapReady = true,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.just2alim.musico',
                                  tileProvider: NetworkTileProvider(
                                    silenceExceptions: true,
                                  ),
                                ),
                                MarkerLayer(
                                  markers: [
                                    for (final venue in venues)
                                      Marker(
                                        point: LatLng(
                                          venue.latitude,
                                          venue.longitude,
                                        ),
                                        width: 54,
                                        height: 60,
                                        child: _VenuePin(
                                          selected:
                                              venue.id == _selectedVenueId,
                                          onTap: () => _focusVenue(venue),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            Positioned(
                              top: 14,
                              left: 14,
                              child: _MapLabel(count: venues.length),
                            ),
                            Positioned(
                              right: 14,
                              top: 14,
                              child: IconButton.filledTonal(
                                tooltip: 'Моё местоположение',
                                onPressed: _locateMe,
                                icon: const Icon(Icons.my_location_rounded),
                              ),
                            ),
                            const Positioned(
                              right: 9,
                              bottom: 9,
                              child: _MapAttribution(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_locationError != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        _locationError!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: _OfficialAfishaCard(onTap: _openTicketon),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Места, где звучит город',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        Text(
                          '${venues.length.toString().padLeft(2, '0')} / ALM',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppTheme.accent,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (venues.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'В каталоге пока нет площадок с координатами. Открой Ticketon, чтобы посмотреть концерты.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                    sliver: SliverList.separated(
                      itemCount: venues.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _VenueRow(
                        venue: venues[index],
                        index: index,
                        selected: venues[index].id == _selectedVenueId,
                        onTap: () => _focusVenue(venues[index]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SceneHeader extends StatelessWidget {
  const _SceneHeader({required this.venueCount, required this.onRefresh});

  final int venueCount;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'MUSICO   /   CITY SOUNDS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppTheme.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Обновить площадки',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                'Сцена',
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.8,
                  height: .98,
                ),
              ),
            ),
            Text(
              'ALMATY\n${DateTime.now().day.toString().padLeft(2, '0')} / ${DateTime.now().month.toString().padLeft(2, '0')}',
              textAlign: TextAlign.right,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 1.1,
                height: 1.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '$venueCount ${_venueCountLabel(venueCount)} на карте · живые концерты — в Ticketon',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _MapAttribution extends StatelessWidget {
  const _MapAttribution();

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .92),
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      onTap: () => launchUrl(
        Uri.parse('https://www.openstreetmap.org/copyright'),
        mode: LaunchMode.externalApplication,
      ),
      borderRadius: BorderRadius.circular(8),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(
            color: Color(0xFF282631),
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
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

class _MapLabel extends StatelessWidget {
  const _MapLabel({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppTheme.canvas.withValues(alpha: .88),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: .12)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Text(
        'ПЛОЩАДКИ   ·   $count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    ),
  );
}

class _VenuePin extends StatelessWidget {
  const _VenuePin({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? AppTheme.accent : AppTheme.canvas,
        borderRadius: BorderRadius.circular(selected ? 18 : 15),
        border: Border.all(color: Colors.white, width: selected ? 2.5 : 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.graphic_eq_rounded,
        size: 25,
        color: selected ? AppTheme.canvas : AppTheme.accent,
      ),
    ),
  );
}

class _OfficialAfishaCard extends StatelessWidget {
  const _OfficialAfishaCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppTheme.accent.withValues(
        alpha: theme.brightness == Brightness.dark ? .13 : .18,
      ),
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.confirmation_number_rounded,
                  color: AppTheme.canvas,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Афиша Ticketon',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Все концерты Алматы · даты и билеты из первоисточника',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.north_east_rounded, color: AppTheme.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _VenueRow extends StatelessWidget {
  const _VenueRow({
    required this.venue,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final Venue venue;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? AppTheme.accent.withValues(alpha: .14)
          : theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Text(
                (index + 1).toString().padLeft(2, '0'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(venue.name, style: theme.textTheme.titleMedium),
                    if (venue.address.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(venue.address, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.my_location_rounded
                    : Icons.arrow_outward_rounded,
                color: selected
                    ? AppTheme.accent
                    : theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadState extends StatelessWidget {
  const _LoadState({
    required this.message,
    required this.onRetry,
    required this.onTicketon,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onTicketon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_searching_rounded, size: 44),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            children: [
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Повторить'),
              ),
              TextButton(
                onPressed: onTicketon,
                child: const Text('Афиша Ticketon'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
