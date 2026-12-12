import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class RemoteConfigService extends ChangeNotifier {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // ── Config state ─────────────────────────────────────────────────────
  bool _maintenanceMode = false;
  String _maintenanceMessage = '';
  bool _forceUpdate = false;
  String _forceUpdateMessage = '';
  String _minSupportedVersion = '1.0.0';
  Map<String, bool> _disabledFeatures = {};
  String? _forcedTheme;
  String? _forcedLanguage;
  bool _bannerEnabled = false;
  String _bannerMessage = '';
  String _bannerType = 'info';
  List<Map<String, dynamic>> _announcements = [];
  List<Map<String, dynamic>> _pushMessages = [];
  bool _isInitialized = false;

  // Getters
  bool get isInitialized => _isInitialized;
  bool get maintenanceMode => _maintenanceMode;
  String get maintenanceMessage => _maintenanceMessage;
  bool get forceUpdate => _forceUpdate;
  String get forceUpdateMessage => _forceUpdateMessage;
  String get minSupportedVersion => _minSupportedVersion;
  Map<String, bool> get disabledFeatures => _disabledFeatures;
  String? get forcedTheme => _forcedTheme;
  String? get forcedLanguage => _forcedLanguage;
  bool get bannerEnabled => _bannerEnabled;
  String get bannerMessage => _bannerMessage;
  String get bannerType => _bannerType;
  List<Map<String, dynamic>> get announcements => _announcements;
  List<Map<String, dynamic>> get pushMessages => _pushMessages;

  /// Returns true if the admin has disabled this feature
  bool isFeatureDisabled(String featureKey) =>
      _disabledFeatures[featureKey] == true;

  /// Returns count of currently disabled features
  int get disabledCount => _disabledFeatures.values.where((v) => v).length;

  // ── Callbacks (for specific actions like showing block screens) ──────
  VoidCallback? onMaintenanceModeChanged;
  VoidCallback? onForceUpdateRequired;
  VoidCallback? onNewAnnouncement;
  VoidCallback? onNewPushMessage;

  StreamSubscription? _configSub;
  StreamSubscription? _announcementSub;
  StreamSubscription? _pushSub;

  // ── Initialize ───────────────────────────────────────────────────────
  Future<void> initialize() async {
    try {
      // Listen to app config — this is the SINGLE source of truth
      _configSub = _db
          .collection('app_config')
          .doc('current')
          .snapshots()
          .listen((snapshot) {
            if (!snapshot.exists) return;
            final data = snapshot.data()!;

            // Snapshot old values to detect changes
            final oldMaintenance = _maintenanceMode;
            final oldForceUpdate = _forceUpdate;

            // ── Update ALL fields from Firestore ────────────────────────
            _maintenanceMode = data['maintenance_mode'] == true;
            _maintenanceMessage = _asString(data['maintenance_message']) ?? '';
            _forceUpdate = data['force_update'] == true;
            _forceUpdateMessage = _asString(data['force_update_message']) ?? '';
            _minSupportedVersion =
                _asString(data['min_supported_version']) ?? '1.0.0';
            final features = data['disabled_features'];
            _disabledFeatures = features is Map
                ? {
                    for (final entry in features.entries)
                      if (entry.key is String && entry.value is bool)
                        entry.key as String: entry.value as bool,
                  }
                : {};
            _forcedTheme = _asString(data['forced_theme']);
            _forcedLanguage = _asString(data['forced_language']);
            _bannerEnabled = data['banner_enabled'] == true;
            _bannerMessage = _asString(data['banner_message']) ?? '';
            _bannerType = _asString(data['banner_type']) ?? 'info';

            _isInitialized = true;

            // ── Fire specific callbacks for blocking screens ────────────
            if (oldMaintenance != _maintenanceMode) {
              onMaintenanceModeChanged?.call();
            }
            if (!oldForceUpdate && _forceUpdate) {
              onForceUpdateRequired?.call();
            }

            // ── Notify ALL listeners (banner, theme, features, etc.) ────
            //    This makes Provider.of<RemoteConfigService> in the UI
            //    trigger a rebuild whenever ANY config field changes.
            notifyListeners();
          }, onError: _reportStreamError);

      // Listen to active announcements
      _announcementSub = _db
          .collection('announcements')
          .where('active', isEqualTo: true)
          .snapshots()
          .listen((snapshot) {
            _announcements = snapshot.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
            if (_announcements.isNotEmpty) onNewAnnouncement?.call();
          }, onError: _reportStreamError);

      // Listen to push messages
      _pushSub = _db
          .collection('push_messages')
          .where('status', isEqualTo: 'sent')
          .orderBy('created_at', descending: true)
          .snapshots()
          .listen((snapshot) {
            final newMsgs = snapshot.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
            if (newMsgs.length > _pushMessages.length) {
              onNewPushMessage?.call();
            }
            _pushMessages = newMsgs;
          }, onError: _reportStreamError);
    } catch (e) {
      debugPrint('RemoteConfigService initialize error: $e');
    }
  }

  String? _asString(Object? value) => value is String ? value : null;

  void _reportStreamError(Object error, StackTrace stack) {
    debugPrint('Remote configuration is unavailable: ${error.runtimeType}');
  }

  // ── Language override helper ─────────────────────────────────────────
  /// Called from main.dart to apply admin-forced language.
  /// Only acts if the admin has set a forced language.
  /// Your SettingsService needs this method — add it there.
  void setLanguageIfOverridden(String language) {
    // This is a signal to SettingsService to override the user's
    // language preference. The actual implementation lives in
    // SettingsService (see note below).
    debugPrint('Admin forced language: $language');
  }

  // ── Device check ─────────────────────────────────────────────────────
  Future<bool> isDeviceBlocked(String deviceId) async {
    try {
      final doc = await _db.collection('blocked_devices').doc(deviceId).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  // ── Version check ────────────────────────────────────────────────────
  Future<bool> isVersionSupported() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final current = info.version;
      return _compareVersions(current, _minSupportedVersion) >= 0;
    } catch (_) {
      return true;
    }
  }

  int _compareVersions(String a, String b) {
    final aParts = a.split('.').map(int.parse).toList();
    final bParts = b.split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      final aVal = i < aParts.length ? aParts[i] : 0;
      final bVal = i < bParts.length ? bParts[i] : 0;
      if (aVal != bVal) return aVal.compareTo(bVal);
    }
    return 0;
  }

  @override
  void dispose() {
    _configSub?.cancel();
    _announcementSub?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }
}
