class AppPreferences {
  const AppPreferences({
    this.hideTotalBalance = false,
    this.weekStartDay = DateTime.monday,
    this.themePaletteId = 'emerald',
    this.darkMode = false,
    this.textScale = 1.0,
    this.baseCurrencyCode = 'VND',
    this.exchangeRatesToVnd = const {},
    this.dailyReminderEnabled = false,
    this.reminderHour = 20,
    this.reminderMinute = 0,
    this.persistentShortcutEnabled = false,
    this.recurringReminderEnabled = false,
  });

  static const supportedPalettes = ['emerald', 'ocean', 'amber', 'rose'];
  static const supportedTextScales = [0.9, 1.0, 1.15];

  final bool hideTotalBalance;
  final int weekStartDay;
  final String themePaletteId;
  final bool darkMode;
  final double textScale;
  final String baseCurrencyCode;
  final Map<String, double> exchangeRatesToVnd;
  final bool dailyReminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool persistentShortcutEnabled;
  final bool recurringReminderEnabled;

  AppPreferences copyWith({
    bool? hideTotalBalance,
    int? weekStartDay,
    String? themePaletteId,
    bool? darkMode,
    double? textScale,
    String? baseCurrencyCode,
    Map<String, double>? exchangeRatesToVnd,
    bool? dailyReminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? persistentShortcutEnabled,
    bool? recurringReminderEnabled,
  }) {
    return AppPreferences(
      hideTotalBalance: hideTotalBalance ?? this.hideTotalBalance,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      themePaletteId: themePaletteId ?? this.themePaletteId,
      darkMode: darkMode ?? this.darkMode,
      textScale: textScale ?? this.textScale,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      exchangeRatesToVnd: exchangeRatesToVnd ?? this.exchangeRatesToVnd,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      persistentShortcutEnabled:
          persistentShortcutEnabled ?? this.persistentShortcutEnabled,
      recurringReminderEnabled:
          recurringReminderEnabled ?? this.recurringReminderEnabled,
    );
  }

  Map<String, Object?> toMap() => {
    'hideTotalBalance': hideTotalBalance,
    'weekStartDay': weekStartDay,
    'themePaletteId': themePaletteId,
    'darkMode': darkMode,
    'textScale': textScale,
    'baseCurrencyCode': baseCurrencyCode,
    if (exchangeRatesToVnd.isNotEmpty) 'exchangeRatesToVnd': exchangeRatesToVnd,
    'dailyReminderEnabled': dailyReminderEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'persistentShortcutEnabled': persistentShortcutEnabled,
    'recurringReminderEnabled': recurringReminderEnabled,
  };

  static AppPreferences fromMap(Map data) {
    final rawWeekStart = data['weekStartDay'] as int?;
    final weekStartDay = rawWeekStart == DateTime.sunday
        ? DateTime.sunday
        : DateTime.monday;
    final rawPalette = data['themePaletteId'] as String?;
    final palette = supportedPalettes.contains(rawPalette)
        ? rawPalette!
        : 'emerald';
    final rawScale = (data['textScale'] as num?)?.toDouble() ?? 1.0;
    final textScale = rawScale.clamp(0.85, 1.3).toDouble();
    final rawRates = data['exchangeRatesToVnd'] as Map?;
    final rates = <String, double>{
      if (rawRates != null)
        for (final entry in rawRates.entries)
          if (entry.key is String && entry.value is num)
            entry.key as String: (entry.value as num).toDouble(),
    };
    return AppPreferences(
      hideTotalBalance: (data['hideTotalBalance'] as bool?) ?? false,
      weekStartDay: weekStartDay,
      themePaletteId: palette,
      darkMode: (data['darkMode'] as bool?) ?? false,
      textScale: textScale,
      baseCurrencyCode: (data['baseCurrencyCode'] as String?) ?? 'VND',
      exchangeRatesToVnd: Map.unmodifiable(rates),
      dailyReminderEnabled: (data['dailyReminderEnabled'] as bool?) ?? false,
      reminderHour: ((data['reminderHour'] as int?) ?? 20).clamp(0, 23),
      reminderMinute: ((data['reminderMinute'] as int?) ?? 0).clamp(0, 59),
      persistentShortcutEnabled:
          (data['persistentShortcutEnabled'] as bool?) ?? false,
      recurringReminderEnabled:
          (data['recurringReminderEnabled'] as bool?) ?? false,
    );
  }
}
