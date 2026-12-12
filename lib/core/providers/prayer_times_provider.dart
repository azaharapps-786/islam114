import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    show AppLifecycleState, DateUtils, WidgetsBinding;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../../data/models/prayer_times_model.dart';
import '../enums/calculation_method.dart';
import '../services/azan_player_service.dart';
import '../services/azan_settings_service.dart';
import '../services/location_service.dart';
import '../services/prayer_times_service.dart';

class PrayerTimesProvider extends ChangeNotifier {
  PrayerTimesProvider({
    PrayerTimesService prayerTimesService = const PrayerTimesService(),
    LocationService locationService = const LocationService(),
  }) : _service = prayerTimesService,
       _locationService = locationService;

  final PrayerTimesService _service;
  final LocationService _locationService;
  final _azanSettings = AzanSettingsService();
  AzanPlayerService get _azanPlayer => AzanPlayerService();

  List<PrayerTime> _times = const [];
  List<PrayerTime> get prayerTimes => _times;
  PrayerTime? _next;
  PrayerTime? get nextPrayer => _next;
  DateTime? _nextInstant;
  bool get nextIsTomorrow =>
      _nextInstant != null && !_sameDay(_nextInstant!, today);
  Timer? _timer;
  String? _lastAzan;
  static final bool _timeZonesReady = (() {
    timezone_data.initializeTimeZones();
    return true;
  })();
  timezone.Location? _timeZone;
  String get timeZoneName => _timeZone?.name.replaceAll('_', ' ') ?? '';

  DateTime get _now =>
      _timeZone == null ? DateTime.now() : timezone.TZDateTime.now(_timeZone!);
  DateTime get today {
    final now = _now;
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DateTime get currentDate => _date;

  LocationData? _location;
  LocationData? get currentLocation => _location;
  String _locationName = '';
  String get locationName => _locationName;
  bool _loading = false;
  bool get isLoading => _loading;
  String? _error;
  String? get errorMessage => _error;
  bool _disposed = false;
  bool _initialized = false;
  int _request = 0;
  bool _hanafi = false;
  bool get hanafi => _hanafi;
  CalculationMethod _method = CalculationMethod.ummAlQura;
  List<({String name, DateTime time})> _todayEvents = [];
  bool _deviceLocation = false;

  bool get azanEnabled => _azanSettings.azanEnabled;
  Map<String, bool> get prayerAzanEnabled => _azanSettings.prayerAzanEnabled;

  Future<void> initialize(CalculationMethod method) async {
    if (_initialized) {
      if (_method != method) await changeMethod(method);
      return;
    }
    _initialized = true;
    _method = method;
    final request = ++_request;
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedLocation = await _service.getCachedLocation();
      if (!_isCurrent(request)) return;
      _hanafi = prefs.getBool('prayer_hanafi') ?? false;
      _location = storedLocation;
      _locationName =
          prefs.getString('prayer_location_label') ??
          (storedLocation == null ? '' : _label(storedLocation));
      _deviceLocation = prefs.getBool('prayer_device_location') ?? false;
      if (storedLocation != null) {
        await _load();
      } else {
        _notify();
      }
    } catch (_) {
      if (_isCurrent(request)) _notify();
    }
  }

  String _label(LocationData position) =>
      '${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)}';

  Future<void> refreshRegion() async {
    final request = ++_request;
    _loading = true;
    _error = null;
    _notify();
    try {
      final position = await _locationService.locate();
      if (!_isCurrent(request)) return;
      await _setLocation(position.latitude, position.longitude, device: true);
    } catch (error) {
      if (!_isCurrent(request)) return;
      _loading = false;
      _error = error is LocationUnavailable
          ? error.message
          : 'Could not get your location. Try again or enter coordinates.';
      _notify();
    }
  }

  Future<void> updateLocation(double latitude, double longitude) =>
      _setLocation(latitude, longitude, device: false);

  Future<void> _setLocation(
    double latitude,
    double longitude, {
    required bool device,
  }) async {
    if (!latitude.isFinite ||
        latitude.abs() > 90 ||
        !longitude.isFinite ||
        longitude.abs() > 180)
      return;
    final location = LocationData(latitude: latitude, longitude: longitude);
    _location = location;
    _locationName = _label(location);
    _deviceLocation = device;
    _timeZone = null;
    _date = today;
    final loading = _load();
    final request = _request;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!_isCurrent(request)) return;
      await Future.wait([
        prefs.setDouble('prayer_times_location_lat', latitude),
        prefs.setDouble('prayer_times_location_lng', longitude),
        prefs.setBool('prayer_device_location', device),
        prefs.setString('prayer_location_label', _locationName),
      ]);
      final label = await _locationService.getLocationName(latitude, longitude);
      if (!_disposed && identical(_location, location)) {
        _locationName = label;
        _notify();
        await prefs.setString('prayer_location_label', label);
      }
    } catch (_) {
      // The current location can still be used when saving fails.
    }
    await loading;
  }

  Future<void> changeDate(DateTime value) async {
    final date = DateUtils.dateOnly(value);
    if (date.isBefore(_offset(today, -7)) || date.isAfter(_offset(today, 7)))
      return;
    _date = date;
    await _load();
  }

  Future<void> changeMethod(CalculationMethod method) async {
    if (method == _method) return;
    _method = method;
    await _load();
  }

  Future<void> changeSchool(bool value) async {
    if (_hanafi == value) return;
    _hanafi = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('prayer_hanafi', value);
    } catch (_) {
      // Keep using the selected school for the current session.
    }
    if (!_disposed) await _load();
  }

  Future<void> refreshPrayerTimes() => _load(refresh: true);

  Future<void> _load({bool refresh = false}) async {
    final location = _location;
    final request = ++_request;
    _error = null;
    _times = [];
    _todayEvents = [];
    _next = null;
    _nextInstant = null;
    _timer?.cancel();
    _loading = location != null;
    _notify();
    if (location == null) return;

    var date = _date;
    final method = _method;
    final school = _hanafi;
    Future<PrayerTimesResponse?> fetch(DateTime day, {bool renew = false}) =>
        _service.getPrayerTimesByCoordinates(
          location.latitude,
          location.longitude,
          date: day,
          method: method,
          hanafi: school,
          refresh: renew,
        );

    try {
      final wasToday = _sameDay(date, today);
      var result = await fetch(date, renew: refresh);
      if (!_isCurrent(request)) return;
      if (result == null) {
        _error =
            'Prayer times could not be loaded. Check your connection and try again.';
        return;
      }
      if (_timeZonesReady)
        _timeZone = timezone.getLocation(result.data.meta.timezone);
      // A remote location can be on a different calendar day from the device.
      if (wasToday && !_sameDay(date, today)) {
        date = _date = today;
        result = await fetch(date);
        if (!_isCurrent(request)) return;
        if (result == null) {
          _error = 'Prayer times are unavailable for this date.';
          return;
        }
      }

      final current = result.data.timings;
      _times = [
        PrayerTime(name: 'Fajr', time: current.fajr),
        PrayerTime(name: 'Sunrise', time: current.sunrise),
        PrayerTime(name: 'Dhuhr', time: current.dhuhr),
        PrayerTime(name: 'Asr', time: current.asr),
        PrayerTime(name: 'Maghrib', time: current.maghrib),
        PrayerTime(name: 'Isha', time: current.isha),
      ];
      final isToday = _sameDay(date, today);
      if (isToday) {
        _todayEvents = [
          for (final time in _times)
            if (time.name != 'Sunrise')
              (name: time.name, time: _instant(date, time.time)),
        ];
        _updateNext();
        _timer = Timer.periodic(const Duration(seconds: 10), (_) => _tick());
      }
      _loading = false;
      _notify();
      final tomorrow = _offset(date, 1);
      final nextDay = await fetch(tomorrow);
      if (!_isCurrent(request) || nextDay == null) return;
      final nextFajr = _instant(tomorrow, nextDay.data.timings.fajr);
      final maghrib = _instant(date, current.maghrib);
      final night = nextFajr.difference(maghrib);
      if (!night.isNegative) {
        final lastThird = maghrib.add(
          Duration(seconds: night.inSeconds * 2 ~/ 3),
        );
        _times = [
          ..._times,
          PrayerTime(
            name: 'Last third of night',
            time: DateFormat('HH:mm').format(lastThird),
          ),
        ];
      }
      if (isToday) {
        _todayEvents.add((name: 'Fajr', time: nextFajr));
        _updateNext();
      }
    } catch (_) {
      if (_isCurrent(request) && _times.isEmpty) {
        _error = 'Prayer times could not be read for these coordinates.';
      }
    } finally {
      if (_isCurrent(request)) {
        _loading = false;
        _notify();
      }
    }
  }

  DateTime _instant(DateTime day, String time) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(time);
    if (match == null) throw const FormatException('Unrecognized prayer time');
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59)
      throw const FormatException('Invalid prayer time');
    return timezone.TZDateTime(
      _timeZone!,
      day.year,
      day.month,
      day.day,
      hour,
      minute,
    );
  }

  void _updateNext() {
    final now = _now;
    final upcoming = _todayEvents
        .where((event) => event.time.isAfter(now))
        .firstOrNull;
    _nextInstant = upcoming?.time;
    _next = upcoming == null
        ? null
        : PrayerTime(
            name: upcoming.name,
            time: DateFormat('HH:mm').format(upcoming.time),
          );
  }

  void _tick() {
    if (_disposed) return;
    final previous = _nextInstant;
    final now = _now;
    if (_deviceLocation &&
        azanEnabled &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      for (final event in _todayEvents) {
        final delay = now.difference(event.time).inSeconds;
        final key = '${event.name}:${event.time.millisecondsSinceEpoch}';
        if (delay >= 0 &&
            delay < 20 &&
            _lastAzan != key &&
            _azanSettings.isAzanEnabledForPrayer(event.name)) {
          _lastAzan = key;
          unawaited(_playAzan(event.name));
          break;
        }
      }
    }
    if (!_sameDay(_date, now)) {
      _date = today;
      unawaited(_load());
      return;
    }
    _updateNext();
    if (previous != _nextInstant) _notify();
  }

  Future<void> setAzanEnabled(bool enabled) async {
    await _azanSettings.setAzanEnabled(enabled);
    _notify();
  }

  Future<void> setPrayerAzanEnabled(String prayer, bool enabled) async {
    await _azanSettings.setPrayerAzanEnabled(prayer, enabled);
    _notify();
  }

  Future<void> _playAzan(String prayer) async {
    try {
      await _azanPlayer.playAzan(prayerName: prayer);
    } catch (_) {
      // A platform audio failure does not interrupt the schedule.
    }
  }

  bool _isCurrent(int request) => !_disposed && _request == request;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  DateTime _offset(DateTime day, int offset) =>
      DateTime(day.year, day.month, day.day + offset);
  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
