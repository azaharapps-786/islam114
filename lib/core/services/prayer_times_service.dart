import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/prayer_times_model.dart';
import '../enums/calculation_method.dart';

class PrayerTimesService {
  const PrayerTimesService();

  Future<PrayerTimesResponse?> getPrayerTimesByCoordinates(
    double latitude,
    double longitude, {
    required DateTime date,
    required CalculationMethod method,
    required bool hanafi,
    bool refresh = false,
  }) async {
    final formattedDate = DateFormat('dd-MM-yyyy').format(date);
    // Three decimals are sufficient for the timetable and limit precision sent to the provider.
    final lat = latitude.toStringAsFixed(3);
    final lng = longitude.toStringAsFixed(3);
    final school = hanafi ? '1' : '0';
    final key = 'prayer_v2:$lat:$lng:${method.name}:$school:$formattedDate';
    SharedPreferences? prefs;
    PrayerTimesResponse? cached;
    try {
      prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(key);
      if (value != null)
        cached = PrayerTimesResponse.fromJson(
          jsonDecode(value) as Map<String, dynamic>,
        );
    } catch (_) {
      // A damaged or unavailable cache does not prevent a network request.
    }
    if (!refresh && cached != null) return cached;

    final methodId = switch (method) {
      CalculationMethod.karachi => '1',
      CalculationMethod.northAmerica => '2',
      CalculationMethod.muslimWorldLeague => '3',
      CalculationMethod.ummAlQura => '4',
      CalculationMethod.egyptian => '5',
      CalculationMethod.tehran => '7',
    };
    final uri = Uri.https('api.aladhan.com', '/v1/timings/$formattedDate', {
      'latitude': lat,
      'longitude': lng,
      'method': methodId,
      'school': school,
    });
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return cached;
      final timetable = PrayerTimesResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      if (timetable.code != 200 ||
          timetable.data.date.gregorian.date != formattedDate)
        return cached;
      if (prefs != null) {
        await prefs.setString(key, jsonEncode(timetable.toJson()));
        final cutoff = DateTime.now().subtract(const Duration(days: 31));
        for (final oldKey in prefs.getKeys().where(
          (key) => key.startsWith('prayer_v2:'),
        )) {
          final parts = oldKey.split(':').last.split('-');
          final storedDate = DateTime.tryParse(parts.reversed.join('-'));
          if (storedDate != null && storedDate.isBefore(cutoff))
            await prefs.remove(oldKey);
        }
      }
      return timetable;
    } catch (_) {
      return cached;
    }
  }

  Future<LocationData?> getCachedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble('prayer_times_location_lat');
    final longitude = prefs.getDouble('prayer_times_location_lng');
    return latitude == null || longitude == null
        ? null
        : LocationData(latitude: latitude, longitude: longitude);
  }
}

// Extension to make the model serializable
extension PrayerTimesResponseExtension on PrayerTimesResponse {
  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'status': status,
      'data': {
        'timings': {
          'Fajr': data.timings.fajr,
          'Sunrise': data.timings.sunrise,
          'Dhuhr': data.timings.dhuhr,
          'Asr': data.timings.asr,
          'Maghrib': data.timings.maghrib,
          'Isha': data.timings.isha,
        },
        'date': {
          'readable': data.date.readable,
          'hijri': {
            'date': data.date.hijri.date,
            'day': data.date.hijri.day,
            'month': {
              'number': data.date.hijri.month.number,
              'en': data.date.hijri.month.en,
            },
            'year': data.date.hijri.year,
          },
          'gregorian': {
            'date': data.date.gregorian.date,
            'day': data.date.gregorian.day,
            'month': {
              'number': data.date.gregorian.month.number,
              'en': data.date.gregorian.month.en,
            },
            'year': data.date.gregorian.year,
          },
        },
        'meta': {
          'latitude': data.meta.latitude,
          'longitude': data.meta.longitude,
          'timezone': data.meta.timezone,
        },
      },
    };
  }
}
