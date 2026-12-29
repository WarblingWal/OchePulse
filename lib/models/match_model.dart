class MatchModel {
  final String id;
  final String competitionId; // empty string if casual match
  final String competitionName;
  final String gameMode; // e.g. '501', '301', '101', 'Round the Board'
  final bool doubleIn;
  final bool doubleOut;
  final int setsToWin;
  final int legsPerSet;
  final int legsToWin;
  final DateTime playedAt;

  final String player1Id;
  final String player1Name;
  final int player1Sets;
  final int player1Legs;
  final double player1Avg;
  final int player1BestFinish;
  final int player1Darts;
  final int player1Points;
  final int player1Count100;
  final int player1Count140;
  final int player1Count180;
  final int player1CheckoutAttempts;
  final int player1CheckoutsHit;
  final Map<String, int> player1DoublesHit;
  final int player1BestLeg;

  final String player2Id;
  final String player2Name;
  final int player2Sets;
  final int player2Legs;
  final double player2Avg;
  final int player2BestFinish;
  final int player2Darts;
  final int player2Points;
  final int player2Count100;
  final int player2Count140;
  final int player2Count180;
  final int player2CheckoutAttempts;
  final int player2CheckoutsHit;
  final Map<String, int> player2DoublesHit;
  final int player2BestLeg;

  final String winnerId;

  const MatchModel({
    required this.id,
    this.competitionId = '',
    this.competitionName = 'Friendly Match',
    required this.gameMode,
    this.doubleIn = false,
    this.doubleOut = true,
    this.setsToWin = 1,
    this.legsPerSet = 1,
    this.legsToWin = 1,
    required this.playedAt,
    required this.player1Id,
    required this.player1Name,
    this.player1Sets = 0,
    required this.player1Legs,
    required this.player1Avg,
    this.player1BestFinish = 0,
    this.player1Darts = 0,
    this.player1Points = 0,
    this.player1Count100 = 0,
    this.player1Count140 = 0,
    this.player1Count180 = 0,
    this.player1CheckoutAttempts = 0,
    this.player1CheckoutsHit = 0,
    this.player1DoublesHit = const {},
    this.player1BestLeg = 0,
    required this.player2Id,
    required this.player2Name,
    this.player2Sets = 0,
    required this.player2Legs,
    required this.player2Avg,
    this.player2BestFinish = 0,
    this.player2Darts = 0,
    this.player2Points = 0,
    this.player2Count100 = 0,
    this.player2Count140 = 0,
    this.player2Count180 = 0,
    this.player2CheckoutAttempts = 0,
    this.player2CheckoutsHit = 0,
    this.player2DoublesHit = const {},
    this.player2BestLeg = 0,
    required this.winnerId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'competitionId': competitionId,
      'competitionName': competitionName,
      'gameMode': gameMode,
      'doubleIn': doubleIn,
      'doubleOut': doubleOut,
      'setsToWin': setsToWin,
      'legsPerSet': legsPerSet,
      'legsToWin': legsToWin,
      'playedAt': playedAt.millisecondsSinceEpoch,
      'player1Id': player1Id,
      'player1Name': player1Name,
      'player1Sets': player1Sets,
      'player1Legs': player1Legs,
      'player1Avg': player1Avg,
      'player1BestFinish': player1BestFinish,
      'player1Darts': player1Darts,
      'player1Points': player1Points,
      'player1Count100': player1Count100,
      'player1Count140': player1Count140,
      'player1Count180': player1Count180,
      'player1CheckoutAttempts': player1CheckoutAttempts,
      'player1CheckoutsHit': player1CheckoutsHit,
      'player1DoublesHit': player1DoublesHit,
      'player1BestLeg': player1BestLeg,
      'player2Id': player2Id,
      'player2Name': player2Name,
      'player2Sets': player2Sets,
      'player2Legs': player2Legs,
      'player2Avg': player2Avg,
      'player2BestFinish': player2BestFinish,
      'player2Darts': player2Darts,
      'player2Points': player2Points,
      'player2Count100': player2Count100,
      'player2Count140': player2Count140,
      'player2Count180': player2Count180,
      'player2CheckoutAttempts': player2CheckoutAttempts,
      'player2CheckoutsHit': player2CheckoutsHit,
      'player2DoublesHit': player2DoublesHit,
      'player2BestLeg': player2BestLeg,
      'winnerId': winnerId,
    };
  }

  factory MatchModel.fromMap(Map<String, dynamic> map, String docId) {
    final parsedLegsToWin = map['legsToWin'] ?? 1;
    return MatchModel(
      id: docId,
      competitionId: map['competitionId'] ?? '',
      competitionName: map['competitionName'] ?? 'Friendly Match',
      gameMode: map['gameMode'] ?? '501',
      doubleIn: map['doubleIn'] ?? false,
      doubleOut: map['doubleOut'] ?? true,
      setsToWin: map['setsToWin'] ?? 1,
      legsPerSet: map['legsPerSet'] ?? parsedLegsToWin,
      legsToWin: parsedLegsToWin,
      playedAt: DateTime.fromMillisecondsSinceEpoch(map['playedAt'] ?? 0),
      player1Id: map['player1Id'] ?? '',
      player1Name: map['player1Name'] ?? 'Player 1',
      player1Sets: map['player1Sets'] ?? 0,
      player1Legs: map['player1Legs'] ?? 0,
      player1Avg: (map['player1Avg'] ?? 0).toDouble(),
      player1BestFinish: map['player1BestFinish'] ?? 0,
      player1Darts: map['player1Darts'] ?? 0,
      player1Points: map['player1Points'] ?? 0,
      player1Count100: map['player1Count100'] ?? 0,
      player1Count140: map['player1Count140'] ?? 0,
      player1Count180: map['player1Count180'] ?? 0,
      player1CheckoutAttempts: map['player1CheckoutAttempts'] ?? 0,
      player1CheckoutsHit: map['player1CheckoutsHit'] ?? 0,
      player1DoublesHit: Map<String, int>.from(map['player1DoublesHit'] ?? {}),
      player1BestLeg: map['player1BestLeg'] ?? 0,
      player2Id: map['player2Id'] ?? '',
      player2Name: map['player2Name'] ?? 'Player 2',
      player2Sets: map['player2Sets'] ?? 0,
      player2Legs: map['player2Legs'] ?? 0,
      player2Avg: (map['player2Avg'] ?? 0).toDouble(),
      player2BestFinish: map['player2BestFinish'] ?? 0,
      player2Darts: map['player2Darts'] ?? 0,
      player2Points: map['player2Points'] ?? 0,
      player2Count100: map['player2Count100'] ?? 0,
      player2Count140: map['player2Count140'] ?? 0,
      player2Count180: map['player2Count180'] ?? 0,
      player2CheckoutAttempts: map['player2CheckoutAttempts'] ?? 0,
      player2CheckoutsHit: map['player2CheckoutsHit'] ?? 0,
      player2DoublesHit: Map<String, int>.from(map['player2DoublesHit'] ?? {}),
      player2BestLeg: map['player2BestLeg'] ?? 0,
      winnerId: map['winnerId'] ?? '',
    );
  }
}
