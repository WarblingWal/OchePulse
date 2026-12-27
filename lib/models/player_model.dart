class PlayerModel {
  final String id;
  final String ownerDeviceId; // Links to personal user across multiple groups
  final String claimCode; // 6-char code to claim an unclaimed profile
  final String name;
  final String tagline;
  final String photoUrl;
  final int colorValue;

  // Match & Leg Totals
  final int matchesPlayed;
  final int matchesWon;
  final int legsPlayed;
  final int legsWon;

  // Scoring & Averages
  final int totalPointsScored;
  final int totalDartsThrown;
  final double highestMatchAvg;
  final int count100Plus;
  final int count140Plus;
  final int count180s;

  // Checkouts & Best Legs
  final int bestFinish;
  final int bestLegDarts; // 0 means none yet
  final int checkoutAttempts;
  final int checkoutsHit;
  final Map<String, int> doubleHits;

  // Streaks & Extremes
  final int currentStreak;
  final int longestWinStreak;
  final String biggestWin;
  final int biggestWinMargin;
  final String worstLoss;
  final int worstLossMargin;

  // Rivalries & Badges
  final Map<String, int> winsVsOpponent;
  final Map<String, int> lossesVsOpponent;
  final List<String> badges;
  final List<String> trophies;
  final Map<String, int> academyPBs;

  const PlayerModel({
    required this.id,
    this.ownerDeviceId = '',
    this.claimCode = '',
    required this.name,
    this.tagline = 'Ready for the oche!',
    this.photoUrl = '',
    this.colorValue = 0xFF00E676,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.legsPlayed = 0,
    this.legsWon = 0,
    this.totalPointsScored = 0,
    this.totalDartsThrown = 0,
    this.highestMatchAvg = 0.0,
    this.count100Plus = 0,
    this.count140Plus = 0,
    this.count180s = 0,
    this.bestFinish = 0,
    this.bestLegDarts = 0,
    this.checkoutAttempts = 0,
    this.checkoutsHit = 0,
    this.doubleHits = const {},
    this.currentStreak = 0,
    this.longestWinStreak = 0,
    this.biggestWin = '-',
    this.biggestWinMargin = 0,
    this.worstLoss = '-',
    this.worstLossMargin = 0,
    this.winsVsOpponent = const {},
    this.lossesVsOpponent = const {},
    this.badges = const [],
    this.trophies = const [],
    this.academyPBs = const {},
  });

  double get threeDartAverage =>
      totalDartsThrown == 0 ? 0.0 : (totalPointsScored / totalDartsThrown) * 3;

  double get winPercentage =>
      matchesPlayed == 0 ? 0.0 : (matchesWon / matchesPlayed) * 100;

  double get checkoutPercentage =>
      checkoutAttempts == 0 ? 0.0 : (checkoutsHit / checkoutAttempts) * 100;

  String get favouriteDouble {
    if (doubleHits.isEmpty) {
      return '-';
    }
    final sorted = doubleHits.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return '${sorted.first.key} (${sorted.first.value})';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerDeviceId': ownerDeviceId,
      'claimCode': claimCode,
      'name': name,
      'tagline': tagline,
      'photoUrl': photoUrl,
      'colorValue': colorValue,
      'matchesPlayed': matchesPlayed,
      'matchesWon': matchesWon,
      'legsPlayed': legsPlayed,
      'legsWon': legsWon,
      'totalPointsScored': totalPointsScored,
      'totalDartsThrown': totalDartsThrown,
      'highestMatchAvg': highestMatchAvg,
      'count100Plus': count100Plus,
      'count140Plus': count140Plus,
      'count180s': count180s,
      'bestFinish': bestFinish,
      'bestLegDarts': bestLegDarts,
      'checkoutAttempts': checkoutAttempts,
      'checkoutsHit': checkoutsHit,
      'doubleHits': doubleHits,
      'currentStreak': currentStreak,
      'longestWinStreak': longestWinStreak,
      'biggestWin': biggestWin,
      'biggestWinMargin': biggestWinMargin,
      'worstLoss': worstLoss,
      'worstLossMargin': worstLossMargin,
      'winsVsOpponent': winsVsOpponent,
      'lossesVsOpponent': lossesVsOpponent,
      'badges': badges,
      'trophies': trophies,
      'academyPBs': academyPBs,
    };
  }

  factory PlayerModel.fromMap(Map<String, dynamic> map, String docId) {
    return PlayerModel(
      id: docId,
      ownerDeviceId: map['ownerDeviceId'] ?? '',
      claimCode: map['claimCode'] ?? '',
      name: map['name'] ?? 'Player',
      tagline: map['tagline'] ?? 'Ready for the oche!',
      photoUrl: map['photoUrl'] ?? '',
      colorValue: map['colorValue'] ?? 0xFF00E676,
      matchesPlayed: map['matchesPlayed'] ?? 0,
      matchesWon: map['matchesWon'] ?? 0,
      legsPlayed: map['legsPlayed'] ?? 0,
      legsWon: map['legsWon'] ?? 0,
      totalPointsScored: map['totalPointsScored'] ?? 0,
      totalDartsThrown: map['totalDartsThrown'] ?? 0,
      highestMatchAvg: (map['highestMatchAvg'] ?? 0).toDouble(),
      count100Plus: map['count100Plus'] ?? 0,
      count140Plus: map['count140Plus'] ?? 0,
      count180s: map['count180s'] ?? 0,
      bestFinish: map['bestFinish'] ?? 0,
      bestLegDarts: map['bestLegDarts'] ?? 0,
      checkoutAttempts: map['checkoutAttempts'] ?? 0,
      checkoutsHit: map['checkoutsHit'] ?? 0,
      doubleHits: Map<String, int>.from(map['doubleHits'] ?? {}),
      currentStreak: map['currentStreak'] ?? 0,
      longestWinStreak: map['longestWinStreak'] ?? 0,
      biggestWin: map['biggestWin'] ?? '-',
      biggestWinMargin: map['biggestWinMargin'] ?? 0,
      worstLoss: map['worstLoss'] ?? '-',
      worstLossMargin: map['worstLossMargin'] ?? 0,
      winsVsOpponent: Map<String, int>.from(map['winsVsOpponent'] ?? {}),
      lossesVsOpponent: Map<String, int>.from(map['lossesVsOpponent'] ?? {}),
      badges: List<String>.from(map['badges'] ?? []),
      trophies: List<String>.from(map['trophies'] ?? []),
      academyPBs: Map<String, int>.from(map['academyPBs'] ?? {}),
    );
  }
}
