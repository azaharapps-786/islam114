import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';

import '../constants/app_constants.dart';
import '../enums/calculation_method.dart';

class SettingsService with ChangeNotifier {
  SharedPreferences? _prefs;
  bool _disposed = false;
  Future<void>? _load;
  bool _reduceMotion = false;
  bool _showReadingCard = true;
  bool _largeCounter = true;
  String _accent = 'emerald';
  int _daroodSections = 7;
  String? _daroodLanguage;
  bool _prayer24Hour = true;

  bool get reduceMotion => _reduceMotion;
  bool get showReadingCard => _showReadingCard;
  bool get largeCounter => _largeCounter;
  String get accent => _accent;
  int get daroodSections => _daroodSections;
  String? get daroodLanguage => _daroodLanguage;
  bool get prayer24Hour => _prayer24Hour;

  Future<void> setReduceMotion(bool value) =>
      _setBool('reduce_motion', value, () => _reduceMotion = value);
  Future<void> setShowReadingCard(bool value) =>
      _setBool('show_reading_card', value, () => _showReadingCard = value);
  Future<void> setLargeCounter(bool value) =>
      _setBool('large_counter', value, () => _largeCounter = value);
  Future<void> setPrayer24Hour(bool value) =>
      _setBool('prayer_24_hour', value, () => _prayer24Hour = value);

  Future<void> _setBool(String key, bool value, VoidCallback apply) async {
    await loadSettings();
    if (_disposed) return;
    apply();
    notifyListeners();
    await _prefs?.setBool(key, value);
  }

  Future<void> setAccent(String value) async {
    await loadSettings();
    if (_disposed) return;
    _accent = value;
    notifyListeners();
    await _prefs?.setString('accent', value);
  }

  Future<void> setDaroodSections(int value) async {
    await loadSettings();
    if (_disposed || value < 1 || value > 7) return;
    _daroodSections = value;
    notifyListeners();
    await _prefs?.setInt('darood_sections', value);
  }

  Future<void> setDaroodLanguage(String? value) async {
    await loadSettings();
    if (_disposed) return;
    _daroodLanguage = value;
    notifyListeners();
    if (value == null) {
      await _prefs?.remove('darood_language');
    } else {
      await _prefs?.setString('darood_language', value);
    }
  }

  ThemeMode _themeMode = ThemeMode.system;
  double _fontScale = 1.0;
  CalculationMethod _calculationMethod = CalculationMethod.ummAlQura;
  bool _showArabic = true;
  Color _backgroundColor = const Color(0xFFE8F5E8);

  // Global Language Selection
  String _selectedLanguage = 'english';

  // Separate settings for Quran and Tafseer
  Map<String, SurahDisplaySettings> _surahDisplaySettings = {};
  Map<String, SurahDisplaySettings> _tafseerDisplaySettings = {};

  // Bookmarked verses
  List<Map<String, dynamic>> _bookmarkedVerses = [];

  // ===== NEW: Last Read Marks =====
  Map<String, Map<String, dynamic>> _lastReadMarks = {};

  // Getters
  ThemeMode get themeMode => _themeMode;
  double get fontScale => _fontScale;
  CalculationMethod get calculationMethod => _calculationMethod;
  bool get showArabic => _showArabic;
  Color get backgroundColor => _backgroundColor;
  Map<String, SurahDisplaySettings> get surahDisplaySettings =>
      _surahDisplaySettings;
  String get selectedLanguage => _selectedLanguage;
  Map<String, Map<String, dynamic>> get lastReadMarks => _lastReadMarks;

  Future<void> loadSettings() => _load ??= _safeReadSettings();

  Future<void> _safeReadSettings() async {
    try {
      await _readSettings();
    } catch (error) {
      // Keep stored data untouched if an old or damaged preference has a wrong type.
      debugPrint(
        'Some local settings could not be restored: ${error.runtimeType}',
      );
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _readSettings() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (error) {
      debugPrint('Local settings unavailable: ${error.runtimeType}');
      return;
    }
    if (_disposed) return;

    _selectedLanguage = _prefs?.getString('selected_language_key') ?? 'english';
    _reduceMotion = _prefs?.getBool('reduce_motion') ?? false;
    _showReadingCard = _prefs?.getBool('show_reading_card') ?? true;
    _largeCounter = _prefs?.getBool('large_counter') ?? true;
    _accent = _prefs?.getString('accent') ?? 'emerald';
    _daroodSections = (_prefs?.getInt('darood_sections') ?? 7).clamp(1, 7);
    _daroodLanguage = _prefs?.getString('darood_language');
    _prayer24Hour = _prefs?.getBool('prayer_24_hour') ?? true;
    final themeIndex = _prefs?.getInt(AppConstants.themeKey);
    if (themeIndex != null &&
        themeIndex >= 0 &&
        themeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[themeIndex];
    }
    _fontScale = (_prefs?.getDouble(AppConstants.fontScaleKey) ?? 1.0).clamp(
      0.8,
      1.6,
    );

    final calculationMethodString =
        _prefs?.getString(AppConstants.calculationMethodKey) ?? 'ummAlQura';
    _calculationMethod = CalculationMethod.values.firstWhere(
      (method) =>
          method.name == calculationMethodString ||
          method.toString() == calculationMethodString,
      orElse: () => CalculationMethod.ummAlQura,
    );

    _showArabic = _prefs?.getBool('show_arabic_key') ?? true;

    final bgColorStr = _prefs?.getString('background_color_key');
    final storedColor = int.tryParse(bgColorStr ?? '');
    if (storedColor != null) _backgroundColor = Color(storedColor);

    _initializeDisplaySettings();
    await _loadDisplaySettings();
    await _loadTafseerDisplaySettings();
    await _loadBookmarkedVerses();
    await _loadLastReadMarks();

    if (!_disposed) notifyListeners();
  }

  Future<void> setSelectedLanguage(String lang) async {
    await loadSettings();
    if (_disposed || _selectedLanguage == lang) return;
    _selectedLanguage = lang;
    notifyListeners();
    await _prefs?.setString('selected_language_key', lang);
  }

  SurahDisplaySettings getSurahDisplaySettings(
    String language,
    bool isTafseer,
  ) {
    if (isTafseer) {
      return _tafseerDisplaySettings[language] ??
          SurahDisplaySettings.defaultForTafseer(language);
    } else {
      return _surahDisplaySettings[language] ??
          SurahDisplaySettings.defaultFor(language);
    }
  }

  SurahDisplaySettings getTafseerDisplaySettings(String language) {
    return _tafseerDisplaySettings[language] ??
        SurahDisplaySettings.defaultForTafseer(language);
  }

  // ── FIX #1 & #2: Force Consumer<SettingsService> rebuild on navigation ──
  /// Forces a rebuild of widgets listening to SettingsService.
  /// Used by SurahDetailPage when navigating with a new language/tafseer mode,
  /// to ensure VerseCard's Consumer<SettingsService> picks up the correct
  /// display settings (showTafseer, showTranslation, additionalTranslations, etc.)
  /// on the very first frame instead of only after some other settings change.
  void refreshDisplaySettings() {
    if (!_disposed) notifyListeners();
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    await loadSettings();
    if (_disposed || _themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setInt(AppConstants.themeKey, mode.index);
  }

  Future<void> updateFontScale(double newScale) async {
    _fontScale = newScale;
    if (!_disposed) notifyListeners();
    await _prefs?.setDouble(AppConstants.fontScaleKey, newScale);
  }

  CalculationMethod getCalculationMethod() {
    return _calculationMethod;
  }

  Future<void> setCalculationMethod(CalculationMethod method) async {
    _calculationMethod = method;
    if (!_disposed) notifyListeners();
    await _prefs?.setString(
      AppConstants.calculationMethodKey,
      method.toString(),
    );
  }

  Future<void> setShowArabic(bool value) async {
    _showArabic = value;
    await _prefs?.setBool('show_arabic_key', value);
    if (!_disposed) notifyListeners();
  }

  Future<void> setBackgroundColor(Color value) async {
    _backgroundColor = value;
    await _prefs?.setString(
      'background_color_key',
      value.toARGB32().toString(),
    );
    if (!_disposed) notifyListeners();
  }

  void _initializeDisplaySettings() {
    final languages = ['english', 'assamese', 'hindi', 'bengali', 'arabic'];
    for (final language in languages) {
      _surahDisplaySettings[language] = SurahDisplaySettings.defaultFor(
        language,
      );
      _tafseerDisplaySettings[language] =
          SurahDisplaySettings.defaultForTafseer(language);
    }
  }

  Future<void> _loadDisplaySettings() async {
    final languages = ['english', 'assamese', 'hindi', 'bengali', 'arabic'];
    for (final language in languages) {
      final settingsJson = _prefs?.getString(
        'surah_display_settings_$language',
      );
      if (settingsJson != null) {
        try {
          final Map<String, dynamic> settingsMap = json.decode(settingsJson);
          _surahDisplaySettings[language] = SurahDisplaySettings.fromJson(
            settingsMap,
          );
        } catch (e) {
          debugPrint('Error loading display settings for $language: $e');
        }
      }
    }
  }

  Future<void> _loadTafseerDisplaySettings() async {
    final languages = ['english', 'assamese', 'hindi', 'bengali', 'arabic'];
    for (final language in languages) {
      final settingsJson = _prefs?.getString(
        'tafseer_display_settings_$language',
      );
      if (settingsJson != null) {
        try {
          final Map<String, dynamic> settingsMap = json.decode(settingsJson);
          _tafseerDisplaySettings[language] = SurahDisplaySettings.fromJson(
            settingsMap,
          );
        } catch (e) {
          debugPrint(
            'Error loading Tafseer display settings for $language: $e',
          );
        }
      }
    }
  }

  Future<void> _loadBookmarkedVerses() async {
    final bookmarksJson = _prefs?.getString('bookmarked_verses');
    if (bookmarksJson != null) {
      try {
        final List<dynamic> bookmarksList = json.decode(bookmarksJson);
        _bookmarkedVerses = bookmarksList
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } catch (e) {
        debugPrint('Error loading bookmarked verses: $e');
        _bookmarkedVerses = [];
      }
    }
  }

  // ===== NEW: Last Read Marks Methods =====

  Future<void> _loadLastReadMarks() async {
    final marksJson = _prefs?.getString('last_read_marks');
    if (marksJson != null) {
      try {
        final Map<String, dynamic> marksMap = json.decode(marksJson);
        _lastReadMarks = marksMap.map(
          (key, value) => MapEntry(key, Map<String, dynamic>.from(value)),
        );
      } catch (e) {
        debugPrint('Error loading last read marks: $e');
        _lastReadMarks = {};
      }
    }
  }

  Future<void> _saveLastReadMarks() async {
    await _writeString('last_read_marks', json.encode(_lastReadMarks));
  }

  /// Mark a Quran verse as last read for a specific surah
  /// Automatically unmarks any previous verse in the same surah
  Future<void> markQuranLastRead({
    required int surahNumber,
    required int verseNumber,
    required String surahName,
    String language = 'english',
    bool isTafseer = false,
  }) async {
    final modeSuffix = isTafseer ? '_tafseer' : '';
    final key = 'quran${modeSuffix}_$surahNumber';

    _lastReadMarks[key] = {
      'itemNumber': verseNumber,
      'itemName': surahName,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'type': isTafseer ? 'quran_tafseer' : 'quran',
      'surahNumber': surahNumber,
      'language': language,
      'isTafseer': isTafseer,
    };

    await _saveLastReadMarks();
    if (!_disposed) notifyListeners();
  }

  /// Mark a Hadith as last read for a specific chapter
  /// Automatically unmarks any previous hadith in the same chapter
  Future<void> markHadithLastRead({
    required String bookKey,
    required int chapterId,
    required int hadithNumber,
    required String chapterName,
  }) async {
    final key = '${bookKey}_$chapterId';

    _lastReadMarks[key] = {
      'itemNumber': hadithNumber,
      'itemName': chapterName,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'type': 'hadith',
      'bookKey': bookKey,
      'chapterId': chapterId,
    };

    await _saveLastReadMarks();
    if (!_disposed) notifyListeners();
  }

  /// Get last read mark for a specific Quran surah
  Map<String, dynamic>? getLastReadQuran(
    int surahNumber, {
    bool isTafseer = false,
  }) {
    final modeSuffix = isTafseer ? '_tafseer' : '';
    return _lastReadMarks['quran${modeSuffix}_$surahNumber'];
  }

  /// Get last read mark for a specific Hadith chapter
  Map<String, dynamic>? getLastReadHadith(String bookKey, int chapterId) {
    return _lastReadMarks['${bookKey}_$chapterId'];
  }

  /// Get any last read mark (for surah/chapter list pages)
  /// Returns the most recent one
  Map<String, dynamic>? getMostRecentLastReadMark() {
    if (_lastReadMarks.isEmpty) return null;

    final sorted = _lastReadMarks.entries.toList()
      ..sort(
        (a, b) => (b.value['timestamp'] as int).compareTo(
          a.value['timestamp'] as int,
        ),
      );

    return {'key': sorted.first.key, ...sorted.first.value};
  }

  Map<String, dynamic>? getMostRecentQuranMark() {
    Map<String, dynamic>? latest;
    for (final mark in _lastReadMarks.values) {
      if (mark['surahNumber'] is! int || mark['itemNumber'] is! int) continue;
      final timestamp = mark['timestamp'];
      if (timestamp is! int) continue;
      if (latest == null || timestamp > (latest['timestamp'] as int)) {
        latest = mark;
      }
    }
    return latest;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Find which surah number has a last read mark (for scrolling in list)
  int? getSurahNumberWithLastRead({bool isTafseer = false}) {
    final modeSuffix = isTafseer ? '_tafseer' : '';
    final prefix = 'quran${modeSuffix}_';

    for (final entry in _lastReadMarks.entries) {
      if (entry.key.startsWith(prefix)) {
        return entry.value['surahNumber'] as int?;
      }
    }
    return null;
  }

  /// Find which chapter ID has a last read mark (for scrolling in list)
  int? getChapterIdWithLastRead(String bookKey) {
    final prefix = '${bookKey}_';

    for (final entry in _lastReadMarks.entries) {
      if (entry.key.startsWith(prefix)) {
        return entry.value['chapterId'] as int?;
      }
    }
    return null;
  }

  /// Clear last read mark for a specific Quran surah
  Future<void> clearLastReadQuran(
    int surahNumber, {
    bool isTafseer = false,
  }) async {
    final modeSuffix = isTafseer ? '_tafseer' : '';
    _lastReadMarks.remove('quran${modeSuffix}_$surahNumber');
    await _saveLastReadMarks();
    if (!_disposed) notifyListeners();
  }

  /// Clear last read mark for a specific Hadith chapter
  Future<void> clearLastReadHadith(String bookKey, int chapterId) async {
    _lastReadMarks.remove('${bookKey}_$chapterId');
    await _saveLastReadMarks();
    if (!_disposed) notifyListeners();
  }

  /// Check if a specific verse is marked as last read
  bool isQuranVerseLastRead(
    int surahNumber,
    int verseNumber, {
    bool isTafseer = false,
  }) {
    final mark = getLastReadQuran(surahNumber, isTafseer: isTafseer);
    if (mark == null) return false;
    return mark['itemNumber'] == verseNumber;
  }

  /// Check if a specific hadith is marked as last read
  bool isHadithLastRead(String bookKey, int chapterId, int hadithNumber) {
    final mark = getLastReadHadith(bookKey, chapterId);
    if (mark == null) return false;
    return mark['itemNumber'] == hadithNumber;
  }

  // ===== END: Last Read Marks Methods =====

  Future<void> _writeString(String key, String value) async {
    try {
      await _prefs?.setString(key, value);
    } catch (error) {
      debugPrint('Local settings could not be saved: ${error.runtimeType}');
    }
  }

  void updateSurahDisplaySettings(
    String language,
    SurahDisplaySettings settings,
  ) {
    _surahDisplaySettings[language] = settings;
    unawaited(
      _writeString(
        'surah_display_settings_$language',
        json.encode(settings.toJson()),
      ),
    );
    if (!_disposed) notifyListeners();
  }

  void updateTafseerDisplaySettings(
    String language,
    SurahDisplaySettings settings,
  ) {
    _tafseerDisplaySettings[language] = settings;
    unawaited(
      _writeString(
        'tafseer_display_settings_$language',
        json.encode(settings.toJson()),
      ),
    );
    if (!_disposed) notifyListeners();
  }

  void toggleBookmark({
    required int surahNumber,
    required int verseNumber,
    required Map<String, dynamic> verseData,
    required String language,
    required bool isTafseer,
  }) {
    final bookmarkKey =
        '$surahNumber:$verseNumber:$language:${isTafseer ? 'tafseer' : 'quran'}';
    final wasBookmarked = isBookmarked(
      surahNumber,
      verseNumber,
      language,
      isTafseer,
    );

    if (wasBookmarked) {
      _bookmarkedVerses.removeWhere((verse) => verse['key'] == bookmarkKey);
    } else {
      _bookmarkedVerses.add({
        'key': bookmarkKey,
        'surahNumber': surahNumber,
        'verseNumber': verseNumber,
        'verseData': verseData,
        'language': language,
        'isTafseer': isTafseer,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    }
    unawaited(
      _writeString('bookmarked_verses', json.encode(_bookmarkedVerses)),
    );
    if (!_disposed) notifyListeners();
  }

  bool isBookmarked(
    int surahNumber,
    int verseNumber,
    String language,
    bool isTafseer,
  ) {
    final bookmarkKey =
        '$surahNumber:$verseNumber:$language:${isTafseer ? 'tafseer' : 'quran'}';
    return _bookmarkedVerses.any((verse) => verse['key'] == bookmarkKey);
  }

  List<Map<String, dynamic>> getBookmarkedVerses() {
    return List.from(_bookmarkedVerses);
  }
}

class SurahDisplaySettings {
  final bool showArabic;
  final bool showTranslation;
  final bool showTransliteration;
  final bool showTafseer;
  final Map<String, bool> additionalTranslations;
  final Map<String, bool> additionalTransliterations;
  final Map<String, bool> additionalTafseers;

  const SurahDisplaySettings({
    required this.showArabic,
    required this.showTranslation,
    required this.showTransliteration,
    required this.showTafseer,
    required this.additionalTranslations,
    required this.additionalTransliterations,
    required this.additionalTafseers,
  });

  factory SurahDisplaySettings.defaultFor(String language) {
    final isArabic = language == 'arabic';

    return SurahDisplaySettings(
      showArabic: true,
      showTranslation: !isArabic,
      showTransliteration: false,
      showTafseer: false,
      additionalTranslations: {},
      additionalTransliterations: {},
      additionalTafseers: {},
    );
  }

  factory SurahDisplaySettings.defaultForTafseer(String language) {
    return SurahDisplaySettings(
      showArabic: true,
      showTranslation: language != 'arabic',
      showTransliteration: false,
      showTafseer: true,
      additionalTranslations: {},
      additionalTransliterations: {},
      additionalTafseers: {},
    );
  }

  SurahDisplaySettings copyWith({
    bool? showArabic,
    bool? showTranslation,
    bool? showTransliteration,
    bool? showTafseer,
    Map<String, bool>? additionalTranslations,
    Map<String, bool>? additionalTransliterations,
    Map<String, bool>? additionalTafseers,
  }) {
    return SurahDisplaySettings(
      showArabic: showArabic ?? this.showArabic,
      showTranslation: showTranslation ?? this.showTranslation,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showTafseer: showTafseer ?? this.showTafseer,
      additionalTranslations:
          additionalTranslations ?? this.additionalTranslations,
      additionalTransliterations:
          additionalTransliterations ?? this.additionalTransliterations,
      additionalTafseers: additionalTafseers ?? this.additionalTafseers,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'showArabic': showArabic,
      'showTranslation': showTranslation,
      'showTransliteration': showTransliteration,
      'showTafseer': showTafseer,
      'additionalTranslations': additionalTranslations,
      'additionalTransliterations': additionalTransliterations,
      'additionalTafseers': additionalTafseers,
    };
  }

  factory SurahDisplaySettings.fromJson(Map<String, dynamic> json) {
    return SurahDisplaySettings(
      showArabic: json['showArabic'] ?? true,
      showTranslation: json['showTranslation'] ?? true,
      showTransliteration: json['showTransliteration'] ?? true,
      showTafseer: json['showTafseer'] ?? false,
      additionalTranslations: Map<String, bool>.from(
        json['additionalTranslations'] ?? {},
      ),
      additionalTransliterations: Map<String, bool>.from(
        json['additionalTransliterations'] ?? {},
      ),
      additionalTafseers: Map<String, bool>.from(
        json['additionalTafseers'] ?? {},
      ),
    );
  }

  bool get hasVisibleContent {
    return showArabic ||
        showTranslation ||
        showTransliteration ||
        showTafseer ||
        additionalTranslations.values.any((enabled) => enabled) ||
        additionalTransliterations.values.any((enabled) => enabled) ||
        additionalTafseers.values.any((enabled) => enabled);
  }
}
