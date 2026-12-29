class CompetitionFixture {
  final String id;
  final String roundLabel; // e.g. 'Round 1', 'Semi-Final', 'Final', 'Match 1'
  final String player1Id;
  final String player1Name;
  final String player2Id;
  final String player2Name;
  final int player1Sets;
  final int player2Sets;
  final int player1Legs;
  final int player2Legs;
  final String winnerId;
  final bool completed;

  const CompetitionFixture({
    required this.id,
    required this.roundLabel,
    required this.player1Id,
    required this.player1Name,
    required this.player2Id,
    required this.player2Name,
    this.player1Sets = 0,
    this.player2Sets = 0,
    this.player1Legs = 0,
    this.player2Legs = 0,
    this.winnerId = '',
    this.completed = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'roundLabel': roundLabel,
      'player1Id': player1Id,
      'player1Name': player1Name,
      'player2Id': player2Id,
      'player2Name': player2Name,
      'player1Sets': player1Sets,
      'player2Sets': player2Sets,
      'player1Legs': player1Legs,
      'player2Legs': player2Legs,
      'winnerId': winnerId,
      'completed': completed,
    };
  }

  factory CompetitionFixture.fromMap(Map<String, dynamic> map) {
    return CompetitionFixture(
      id: map['id'] ?? '',
      roundLabel: map['roundLabel'] ?? 'Match',
      player1Id: map['player1Id'] ?? '',
      player1Name: map['player1Name'] ?? 'Player 1',
      player2Id: map['player2Id'] ?? '',
      player2Name: map['player2Name'] ?? 'Player 2',
      player1Sets: map['player1Sets'] ?? 0,
      player2Sets: map['player2Sets'] ?? 0,
      player1Legs: map['player1Legs'] ?? 0,
      player2Legs: map['player2Legs'] ?? 0,
      winnerId: map['winnerId'] ?? '',
      completed: map['completed'] ?? false,
    );
  }
}

class CompetitionModel {
  final String id;
  final String name;
  final String format; // 'League', 'Knockout', 'Winner Stays On', 'Round Robin', 'Head to Head'
  final String gameMode; // '501', '301', '101'
  final bool doubleOut;
  final int setsToWin;
  final int legsPerSet;
  final int legsToWin;
  final List<String> participantIds;
  final List<CompetitionFixture> fixtures;
  final String championId;
  final String championName;
  final DateTime createdAt;

  const CompetitionModel({
    required this.id,
    required this.name,
    required this.format,
    this.gameMode = '501',
    this.doubleOut = true,
    this.setsToWin = 1,
    this.legsPerSet = 2,
    this.legsToWin = 2,
    required this.participantIds,
    this.fixtures = const [],
    this.championId = '',
    this.championName = '',
    required this.createdAt,
  });

  bool get isCompleted => championId.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'format': format,
      'gameMode': gameMode,
      'doubleOut': doubleOut,
      'setsToWin': setsToWin,
      'legsPerSet': legsPerSet,
      'legsToWin': legsToWin,
      'participantIds': participantIds,
      'fixtures': fixtures.map((f) => f.toMap()).toList(),
      'championId': championId,
      'championName': championName,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory CompetitionModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawFixtures = List<Map<String, dynamic>>.from(map['fixtures'] ?? []);
    final parsedLegsToWin = map['legsToWin'] ?? 2;
    return CompetitionModel(
      id: docId,
      name: map['name'] ?? 'Competition',
      format: map['format'] ?? 'League',
      gameMode: map['gameMode'] ?? '501',
      doubleOut: map['doubleOut'] ?? true,
      setsToWin: map['setsToWin'] ?? 1,
      legsPerSet: map['legsPerSet'] ?? parsedLegsToWin,
      legsToWin: parsedLegsToWin,
      participantIds: List<String>.from(map['participantIds'] ?? []),
      fixtures: rawFixtures.map(CompetitionFixture.fromMap).toList(),
      championId: map['championId'] ?? '',
      championName: map['championName'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
    );
  }
}
