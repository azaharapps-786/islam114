import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import '../../core/l10n/app_strings.dart';

import '../../core/services/location_service.dart';
import '../widgets/location_dialog.dart';

const _kaabaLatitude = 21.4225;
const _kaabaLongitude = 39.8262;

double qiblaBearing(double latitude, double longitude) {
  const radians = math.pi / 180;
  final lat = latitude * radians;
  final destination = _kaabaLatitude * radians;
  final difference = (_kaabaLongitude - longitude) * radians;
  final y = math.sin(difference) * math.cos(destination);
  final x =
      math.cos(lat) * math.sin(destination) -
      math.sin(lat) * math.cos(destination) * math.cos(difference);
  return (math.atan2(y, x) / radians + 360) % 360;
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> with WidgetsBindingObserver {
  static const _channel = EventChannel('islam114/true_heading');
  final _heading = ValueNotifier<double?>(null);
  StreamSubscription<dynamic>? _headingSubscription;
  bool _loading = false;
  String? _error;
  double? _bearing;
  double? _distance;
  int _request = 0;

  bool _deviceMode = false;
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
  }

  Future<void> _restore() async {
    final request = _request;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('qibla_location_v2');
      if (!mounted || request != _request) return;
      final data = stored == null
          ? {
              'latitude': prefs.getDouble('prayer_times_location_lat'),
              'longitude': prefs.getDouble('prayer_times_location_lng'),
              'device': prefs.getBool('prayer_device_location'),
            }
          : jsonDecode(stored) as Map<String, dynamic>;
      if (data['latitude'] == null || data['longitude'] == null) {
        if (!kIsWeb) unawaited(_useLocation(prompt: false));
        return;
      }
      final latitude = (data['latitude'] as num).toDouble();
      final longitude = (data['longitude'] as num).toDouble();
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude.abs() > 90 ||
          longitude.abs() > 180)
        return;
      _deviceMode = data['device'] == true;
      _restored = true;
      _setBearing(latitude, longitude);
      if (_deviceMode) {
        await _subscribe(
          latitude,
          longitude,
          (data['altitude'] as num? ?? 0).toDouble(),
          request,
        );
        if (mounted && request == _request)
          unawaited(_useLocation(prompt: false));
      }
    } catch (_) {
      // A fresh selection remains available.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _deviceMode && !_loading) {
      unawaited(_useLocation(prompt: false));
    }
  }

  Future<void> _remember(
    double lat,
    double lng,
    double altitude,
    bool device,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'qibla_location_v2',
        jsonEncode({
          'latitude': lat,
          'longitude': lng,
          'altitude': altitude.isFinite ? altitude : 0,
          'device': device,
        }),
      );
    } catch (_) {
      // The bearing can still be used for the current session.
    }
  }

  Future<void> _useLocation({bool prompt = true}) async {
    final request = ++_request;
    if (prompt)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      if (!prompt) {
        final permission = await Geolocator.checkPermission();
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse)
          return;
      }
      Position? position;
      if (!prompt && _distance == null && !kIsWeb) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {
          // Some devices do not keep a last fix.
        }
      }
      position ??= await const LocationService().locate(
        allowPermissionRequest: prompt,
      );
      if (!mounted || request != _request) return;
      _deviceMode = true;
      _restored = false;
      await _remember(
        position.latitude,
        position.longitude,
        position.altitude,
        true,
      );
      if (!mounted || request != _request) return;
      _setBearing(position.latitude, position.longitude);
      await _subscribe(
        position.latitude,
        position.longitude,
        position.altitude,
        request,
      );
    } catch (error) {
      if (!mounted || request != _request || !prompt) return;
      setState(() {
        _loading = false;
        _error = error is LocationUnavailable
            ? error.message
            : 'Could not get your location. Try again or enter coordinates.';
      });
    }
  }

  Future<void> _manualLocation() async {
    final coordinates = await chooseCoordinates(context);
    if (!mounted || coordinates == null) return;
    final request = ++_request;
    _deviceMode = false;
    _restored = false;
    await _headingSubscription?.cancel();
    if (!mounted || request != _request) return;
    _heading.value = null;
    _setBearing(coordinates.latitude, coordinates.longitude);
    await _remember(coordinates.latitude, coordinates.longitude, 0, false);
  }

  Future<void> _subscribe(
    double lat,
    double lng,
    double altitude,
    int request,
  ) async {
    await _headingSubscription?.cancel();
    if (!mounted ||
        request != _request ||
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS))
      return;
    _headingSubscription = _channel
        .receiveBroadcastStream({
          'latitude': lat,
          'longitude': lng,
          'altitude': altitude.isFinite ? altitude : 0,
        })
        .listen(
          (event) {
            if (mounted)
              _heading.value = event is num ? event.toDouble() : null;
          },
          onError: (Object _) {
            if (mounted) _heading.value = null;
          },
        );
  }

  void _setBearing(double latitude, double longitude) {
    final metres = Geolocator.distanceBetween(
      latitude,
      longitude,
      _kaabaLatitude,
      _kaabaLongitude,
    );
    setState(() {
      _loading = false;
      _error = null;
      _bearing = metres < 25 ? null : qiblaBearing(latitude, longitude);
      _distance = metres / 1000;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _headingSubscription?.cancel();
    _heading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bearing = _bearing;
    return Scaffold(
      appBar: AppBar(title: const AppText('Qibla direction')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      ValueListenableBuilder<double?>(
                        valueListenable: _heading,
                        builder: (context, heading, _) =>
                            _Compass(bearing: bearing, heading: heading),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        bearing != null
                            ? context.tr('{angle}° from true north', {
                                'angle': bearing.round() % 360,
                              })
                            : _distance == null
                            ? context.tr('Find the direction to the Kaaba')
                            : context.tr('You are near the Kaaba'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_restored) const AppText('Using saved location'),
                      if (bearing != null)
                        Text(
                          context.tr('{distance} km to the Kaaba', {
                            'distance': _distance!.round(),
                          }),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const LinearProgressIndicator(
                  semanticsLabel: 'Finding location',
                ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: AppText(error, style: TextStyle(color: colors.error)),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _loading ? null : _useLocation,
                    icon: const Icon(Icons.my_location),
                    label: AppText(
                      _distance == null
                          ? 'Use my location'
                          : 'Refresh location',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _loading ? null : _manualLocation,
                    child: const AppText('Enter coordinates'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ValueListenableBuilder<double?>(
                valueListenable: _heading,
                builder: (context, heading, _) => Text(
                  heading == null
                      ? 'The dial is north-up without a reliable device heading. Use the bearing with a true-north compass.'
                      : 'Hold the phone flat and away from metal. Turn until the arrow points to the top of the screen.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Compass extends StatelessWidget {
  const _Compass({required this.bearing, required this.heading});

  final double? bearing;
  final double? heading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final angle = ((bearing ?? 0) - (heading ?? 0)) * math.pi / 180;
    return Semantics(
      label: heading == null ? 'North-up bearing dial' : 'Live Qibla compass',
      child: SizedBox.square(
        dimension: 210,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primaryContainer,
            border: Border.all(color: colors.outlineVariant, width: 2),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (heading == null)
                Align(
                  alignment: const Alignment(0, -0.84),
                  child: Text(
                    'N',
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (bearing == null)
                Icon(Icons.explore_outlined, color: colors.primary, size: 64)
              else
                Transform.rotate(
                  angle: angle,
                  child: Icon(
                    Icons.navigation_rounded,
                    size: 81,
                    color: colors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
