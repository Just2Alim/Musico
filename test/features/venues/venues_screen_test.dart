import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/domain/entities/venue.dart';
import 'package:musico_app/domain/repositories/venue_repository.dart';
import 'package:musico_app/domain/use_cases/load_venues.dart';
import 'package:musico_app/features/venues/venues_screen.dart';
import 'package:provider/provider.dart';

const _locationChannel = MethodChannel('flutter.baseflow.com/geolocator');

class _FakeVenueRepository implements VenueRepository {
  _FakeVenueRepository(this.venues);

  final List<Venue> venues;

  @override
  Future<List<Venue>> fetchVenues() async => venues;
}

const _venues = [
  Venue(
    id: 1,
    name: 'Almaty Arena',
    address: 'Almaty',
    description: 'Concert arena',
    latitude: 43.26375,
    longitude: 76.81758,
  ),
];

Widget _testApp() => Provider<LoadVenues>.value(
  value: LoadVenues(_FakeVenueRepository(_venues)),
  child: const MaterialApp(home: VenuesScreen()),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(_locationChannel, null));

  testWidgets('shows open map attribution and official ticket listings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 1200);
    await tester.pumpWidget(_testApp());
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.text('Афиша Ticketon'), findsOneWidget);
    expect(find.text('Almaty Arena'), findsOneWidget);
    expect(find.textContaining('1 площадка'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('reports when the user denies location permission', (
    tester,
  ) async {
    messenger.setMockMethodCallHandler(_locationChannel, (call) async {
      if (call.method == 'checkPermission' ||
          call.method == 'requestPermission') {
        return 0;
      }
      return null;
    });

    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Моё местоположение'));
    await tester.pumpAndSettle();

    expect(find.text('Доступ к геопозиции не разрешён.'), findsOneWidget);
  });

  testWidgets('reports disabled system location services', (tester) async {
    messenger.setMockMethodCallHandler(_locationChannel, (call) async {
      if (call.method == 'checkPermission') return 2;
      if (call.method == 'getCurrentPosition') {
        throw PlatformException(code: 'LOCATION_SERVICES_DISABLED');
      }
      return null;
    });

    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Моё местоположение'));
    await tester.pumpAndSettle();

    expect(find.text('Включите службы геолокации.'), findsOneWidget);
  });
}
