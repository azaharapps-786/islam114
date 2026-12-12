import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  const LocationService();

  Future<Position> locate({bool allowPermissionRequest = true}) async {
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw const LocationUnavailable(
        'Turn on location services, then try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (allowPermissionRequest && permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationUnavailable(
        'Location access was denied. You can enter coordinates instead.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );
  }

  Future<String> getLocationName(double latitude, double longitude) async {
    final coordinates =
        '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}';
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return coordinates;
    }
    try {
      final results = await placemarkFromCoordinates(
        latitude,
        longitude,
      ).timeout(const Duration(seconds: 3));
      if (results.isNotEmpty) {
        final place = results.first;
        final parts = [
          place.locality,
          place.administrativeArea,
          place.country,
        ].whereType<String>().where((part) => part.isNotEmpty).toSet().take(2);
        if (parts.isNotEmpty) return parts.join(', ');
      }
    } catch (_) {
      // Coordinates remain available when reverse geocoding fails.
    }
    return coordinates;
  }
}

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);

  final String message;
}
