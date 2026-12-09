class LuckyGardenState {
  const LuckyGardenState({
    this.coins = 0,
    this.waterDrops = 0,
    this.plantXp = 0,
    this.totalWaterings = 0,
    this.streakDays = 0,
    this.lastRewardDateKey,
  });

  static const stageThresholds = [0, 50, 150, 300, 500];
  static const stageTitles = [
    'Hạt giống',
    'Nảy mầm',
    'Cây non',
    'Ra hoa',
    'Cây tài lộc',
  ];

  final int coins;
  final int waterDrops;
  final int plantXp;
  final int totalWaterings;
  final int streakDays;
  final String? lastRewardDateKey;

  int get stage {
    for (var i = stageThresholds.length - 1; i >= 0; i--) {
      if (plantXp >= stageThresholds[i]) return i;
    }
    return 0;
  }

  String get stageTitle => stageTitles[stage];

  int? get nextStageXp =>
      stage + 1 < stageThresholds.length ? stageThresholds[stage + 1] : null;

  double get stageProgress {
    final currentMin = stageThresholds[stage];
    final next = nextStageXp;
    if (next == null) return 1.0;
    return ((plantXp - currentMin) / (next - currentMin)).clamp(0.0, 1.0);
  }

  static String dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  LuckyGardenState rewardForEntry(DateTime at) {
    final todayKey = dateKey(at);
    if (lastRewardDateKey == todayKey) {
      return copyWith(coins: coins + 5);
    }
    final yesterdayKey = dateKey(DateTime(at.year, at.month, at.day - 1));
    final nextStreak = lastRewardDateKey == yesterdayKey ? streakDays + 1 : 1;
    return copyWith(
      coins: coins + 15,
      waterDrops: waterDrops + 1,
      streakDays: nextStreak,
      lastRewardDateKey: todayKey,
    );
  }

  LuckyGardenState waterPlant() {
    if (waterDrops <= 0) return this;
    return copyWith(
      coins: coins + 10,
      waterDrops: waterDrops - 1,
      plantXp: plantXp + 25,
      totalWaterings: totalWaterings + 1,
    );
  }

  LuckyGardenState copyWith({
    int? coins,
    int? waterDrops,
    int? plantXp,
    int? totalWaterings,
    int? streakDays,
    String? lastRewardDateKey,
  }) {
    return LuckyGardenState(
      coins: coins ?? this.coins,
      waterDrops: waterDrops ?? this.waterDrops,
      plantXp: plantXp ?? this.plantXp,
      totalWaterings: totalWaterings ?? this.totalWaterings,
      streakDays: streakDays ?? this.streakDays,
      lastRewardDateKey: lastRewardDateKey ?? this.lastRewardDateKey,
    );
  }

  Map<String, Object?> toMap() => {
    'coins': coins,
    'waterDrops': waterDrops,
    'plantXp': plantXp,
    'totalWaterings': totalWaterings,
    'streakDays': streakDays,
    if (lastRewardDateKey != null) 'lastRewardDateKey': lastRewardDateKey,
  };

  static LuckyGardenState fromMap(Map data) => LuckyGardenState(
    coins: ((data['coins'] as int?) ?? 0).clamp(0, 100000000),
    waterDrops: ((data['waterDrops'] as int?) ?? 0).clamp(0, 1000000),
    plantXp: ((data['plantXp'] as int?) ?? 0).clamp(0, 100000000),
    totalWaterings: ((data['totalWaterings'] as int?) ?? 0).clamp(0, 10000000),
    streakDays: ((data['streakDays'] as int?) ?? 0).clamp(0, 100000),
    lastRewardDateKey: data['lastRewardDateKey'] as String?,
  );
}
