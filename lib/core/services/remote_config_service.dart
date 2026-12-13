import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../utils/app_version.dart';

/// One read-only live configuration stream. Administrative writes live on the server.
class RemoteConfigService extends ChangeNotifier {
  bool _disposed = false;
  bool _initialized = false;
  bool _maintenance = false;
  DateTime? _maintenanceUntil;
  String _maintenanceMessage = '';
  bool _forceUpdate = false;
  String _forceUpdateMessage = '';
  String _minimum = '1.0.0';
  Uri? _updateUrl;
  Map<String, bool> _disabled = {};
  Map<String, String> _notices = {};
  bool _banner = false;
  String _bannerMessage = '';
  String _bannerType = 'info';
  StreamSubscription? _configSub;
  Timer? _expiry;
  Future<PackageInfo>? _packageInfo;

  bool get isInitialized => _initialized;
  bool get maintenanceMode =>
      _maintenance &&
      _maintenanceUntil != null &&
      _maintenanceUntil!.isAfter(DateTime.now());
  DateTime? get maintenanceUntil => _maintenanceUntil;
  String get maintenanceMessage => _maintenanceMessage.isEmpty
      ? 'Maintenance is in progress. Please try again later.'
      : _maintenanceMessage;
  bool get forceUpdate => _forceUpdate;
  String get forceUpdateMessage => _forceUpdateMessage;
  String get minSupportedVersion => _minimum;
  Uri? get updateUrl => _updateUrl;
  bool get bannerEnabled => _banner;
  String get bannerMessage => _bannerMessage;
  String get bannerType => _bannerType;
  bool isFeatureDisabled(String key) =>
      key != 'settings' && key != 'more_options' && _disabled[key] == true;
  String? featureNotice(String key) => _notices[key];

  Future<void> initialize() async {
    if (_disposed || _configSub != null) return;
    try {
      _configSub = FirebaseFirestore.instance
          .doc('app_config/current')
          .snapshots()
          .listen(
            (snapshot) {
              if (!_disposed)
                applyConfig(snapshot.data() ?? <String, dynamic>{});
            },
            onError: (Object error, StackTrace stack) {
              debugPrint(
                'Remote configuration unavailable: ${error.runtimeType}',
              );
            },
          );
    } catch (error) {
      debugPrint('Remote initialization unavailable: ${error.runtimeType}');
    }
  }

  void applyConfig(Map<String, dynamic> data) {
    if (_disposed) return;
    _maintenance = data['maintenance_mode'] == true;
    _maintenanceMessage = _string(data['maintenance_message']);
    final until = data['maintenance_until'];
    _maintenanceUntil = until is int && until > 0 && until < 8640000000000000
        ? DateTime.fromMillisecondsSinceEpoch(until)
        : null;
    _forceUpdate = data['force_update'] == true;
    _forceUpdateMessage = _string(data['force_update_message']);
    _minimum = data['min_supported_version'] is String
        ? data['min_supported_version'] as String
        : '1.0.0';
    final url = Uri.tryParse(_string(data['update_url']));
    _updateUrl =
        url != null &&
            url.scheme == 'https' &&
            url.host.isNotEmpty &&
            url.userInfo.isEmpty
        ? url
        : null;
    final disabled = data['disabled_features'];
    _disabled = disabled is Map
        ? {
            for (final entry in disabled.entries)
              if (entry.key is String && entry.value is bool)
                entry.key as String: entry.value as bool,
          }
        : {};
    final notices = data['feature_notices'];
    _notices = notices is Map
        ? {
            for (final entry in notices.entries)
              if (entry.key is String &&
                  entry.value is String &&
                  (entry.value as String).trim().isNotEmpty)
                entry.key as String: (entry.value as String).trim(),
          }
        : {};
    _banner = data['banner_enabled'] == true;
    _bannerMessage = _string(data['banner_message']);
    _bannerType = ['info', 'warning', 'success'].contains(data['banner_type'])
        ? data['banner_type'] as String
        : 'info';
    _initialized = true;
    _scheduleExpiry();
    notifyListeners();
  }

  void _scheduleExpiry() {
    _expiry?.cancel();
    final until = _maintenanceUntil;
    if (!_maintenance || until == null) return;
    final remaining = until.difference(DateTime.now());
    if (remaining > Duration.zero) {
      _expiry = Timer(remaining, () {
        if (!_disposed) notifyListeners();
      });
    }
  }

  void refreshMaintenance() {
    if (!_disposed) {
      _scheduleExpiry();
      notifyListeners();
    }
  }

  String _string(Object? value) => value is String ? value : '';

  Future<bool> isVersionSupported() async {
    try {
      final info = await (_packageInfo ??= PackageInfo.fromPlatform());
      return compareAppVersions(info.version, _minimum) >= 0;
    } catch (_) {
      return true;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    _configSub?.cancel();
    super.dispose();
  }
}
