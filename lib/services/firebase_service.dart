import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/academy_task_model.dart';
import '../models/competition_model.dart';
import '../models/group_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Live active group ID notifier (empty string until user creates/joins a group)
  static final ValueNotifier<String> activeGroupIdNotifier =
      ValueNotifier<String>('');

  static String _cachedDeviceId = '';

  static String get currentDeviceId => _cachedDeviceId;
  static String get activeGroupId => activeGroupIdNotifier.value;

  /// Initialize local device user ID and restore last active group (if any)
  static Future<void> initLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    var devId = prefs.getString('ochepulse_device_id');
    if (devId == null || devId.isEmpty) {
      final rand = Random();
      devId =
          'user_${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(99999)}';
      await prefs.setString('ochepulse_device_id', devId);
    }
    _cachedDeviceId = devId;

    final savedGroup = prefs.getString('ochepulse_active_group');
    if (savedGroup != null && savedGroup.isNotEmpty) {
      activeGroupIdNotifier.value = savedGroup;
    }
  }

  /// Switch active group and persist choice locally
  static Future<void> switchActiveGroup(String groupId) async {
    activeGroupIdNotifier.value = groupId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ochepulse_active_group', groupId);
  }

  CollectionReference<Map<String, dynamic>> get _groupsRef =>
      _db.collection('leagues');

  DocumentReference<Map<String, dynamic>> get _userGlobalProfileRef => _db
      .collection('global_users')
      .doc(_cachedDeviceId.isEmpty ? 'guest' : _cachedDeviceId);

  DocumentReference<Map<String, dynamic>> get _leagueDoc =>
      _groupsRef.doc(activeGroupId.isEmpty ? '_none_' : activeGroupId);

  CollectionReference<Map<String, dynamic>> get _playersRef =>
      _leagueDoc.collection('players');

  CollectionReference<Map<String, dynamic>> get _matchesRef =>
      _leagueDoc.collection('matches');

  CollectionReference<Map<String, dynamic>> get _competitionsRef =>
      _leagueDoc.collection('competitions');

  /// Generate a clean alphanumeric code (default 6 characters, e.g. BULL26)
  String _generateCode([int length = 6]) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    return List.generate(
      length,
      (_) => chars[rand.nextInt(chars.length)],
    ).join();
  }

  /// Watch all groups this device belongs to
  Stream<List<GroupModel>> watchMyGroups() {
    return _groupsRef.snapshots().map((snapshot) {
      final groups = <GroupModel>[];
      for (final doc in snapshot.docs) {
        final g = GroupModel.fromMap(doc.data(), doc.id);
        final isMember =
            g.memberDeviceIds.contains(_cachedDeviceId) ||
            g.adminDeviceId == _cachedDeviceId;
        if (isMember) {
          groups.add(g);
        }
      }
      groups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return groups;
    });
  }

  /// Watch the currently selected group document (to check Admin status & join code)
  Stream<GroupModel?> watchCurrentGroup() {
    if (activeGroupId.isEmpty) {
      return Stream.value(null);
    }
    return _leagueDoc.snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return GroupModel.fromMap(doc.data()!, doc.id);
    });
  }

  /// Create a brand-new group with a 6-character join code & make creator the Admin
  Future<GroupModel> createGroup(String name) async {
    final docRef = _groupsRef.doc();
    final code = _generateCode();
    final group = GroupModel(
      id: docRef.id,
      name: name.trim().isEmpty ? 'New Darts Group' : name.trim(),
      joinCode: code,
      adminDeviceId: _cachedDeviceId,
      memberDeviceIds: [_cachedDeviceId],
      createdAt: DateTime.now(),
    );
    await docRef.set(group.toMap());
    await switchActiveGroup(docRef.id);
    return group;
  }

  /// Join an existing group by its 6-character code
  Future<GroupModel?> joinGroupByCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return null;
    }

    final query = await _groupsRef
        .where('joinCode', isEqualTo: code)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return null;
    }

    final doc = query.docs.first;
    final group = GroupModel.fromMap(doc.data(), doc.id);
    final members = Set<String>.from(group.memberDeviceIds);
    if (_cachedDeviceId.isNotEmpty) {
      members.add(_cachedDeviceId);
    }

    await doc.reference.update({'memberDeviceIds': members.toList()});
    await switchActiveGroup(doc.id);
    return group;
  }

  /// Admin-only: delete a player from the active group
  Future<void> deletePlayer(String playerId) async {
    await _playersRef.doc(playerId).delete();
  }

  /// Admin-only: delete a mistaken competition
  Future<void> deleteCompetition(String competitionId) async {
    await _competitionsRef.doc(competitionId).delete();
  }

  /// Admin-only: delete a mistaken match result
  Future<void> deleteMatch(String matchId) async {
    await _matchesRef.doc(matchId).delete();
  }

  /// Get or generate this device's personal recovery passcode (e.g. OCH-94K2)
  Future<String> getOrCreatePersonalRecoveryCode() async {
    final snap = await _userGlobalProfileRef.get();
    final existing = snap.data()?['recoveryCode'] as String? ?? '';
    if (existing.isNotEmpty) {
      return existing;
    }
    final newCode = 'OCH-${_generateCode(4)}';
    await _userGlobalProfileRef.set({
      'recoveryCode': newCode,
    }, SetOptions(merge: true));
    return newCode;
  }

  /// Restore a player's device identity, groups & Academy stats on a new phone
  Future<bool> restoreProfileByCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return false;
    }

    final userQuery = await _db
        .collection('global_users')
        .where('recoveryCode', isEqualTo: code)
        .limit(1)
        .get();

    String targetDeviceId = '';
    if (userQuery.docs.isNotEmpty) {
      targetDeviceId = userQuery.docs.first.id;
    } else {
      final playerQuery = await _db
          .collectionGroup('players')
          .where('claimCode', isEqualTo: code)
          .limit(1)
          .get();
      if (playerQuery.docs.isNotEmpty) {
        targetDeviceId =
            playerQuery.docs.first.data()['ownerDeviceId'] as String? ?? '';
      }
    }

    if (targetDeviceId.isEmpty) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ochepulse_device_id', targetDeviceId);
    _cachedDeviceId = targetDeviceId;

    final allLeagues = await _groupsRef.get();
    for (final doc in allLeagues.docs) {
      final g = GroupModel.fromMap(doc.data(), doc.id);
      if (g.memberDeviceIds.contains(targetDeviceId) ||
          g.adminDeviceId == targetDeviceId) {
        await switchActiveGroup(doc.id);
        return true;
      }
    }
    return true;
  }

  /// Claim an unclaimed player profile using its 6-character claimCode (Option B)
  Future<bool> claimPlayerProfile({
    required String playerId,
    required String enteredCode,
  }) async {
    final cleanCode = enteredCode.trim().toUpperCase();
    if (cleanCode.isEmpty || _cachedDeviceId.isEmpty) {
      return false;
    }

    final playerRef = _playersRef.doc(playerId);
    final snap = await playerRef.get();
    if (!snap.exists || snap.data() == null) {
      return false;
    }

    final data = snap.data()!;
    final storedCode = (data['claimCode'] as String? ?? '').toUpperCase();
    final existingOwner = data['ownerDeviceId'] as String? ?? '';

    if (existingOwner.isNotEmpty || storedCode != cleanCode) {
      return false;
    }

    await getOrCreatePersonalRecoveryCode();

    final globalSnap = await _userGlobalProfileRef.get();
    final globalPBs = Map<String, int>.from(
      globalSnap.data()?['academyPBs'] ?? {},
    );
    final globalBadges = Set<String>.from(globalSnap.data()?['badges'] ?? []);

    final playerPBs = Map<String, int>.from(data['academyPBs'] ?? {});
    final playerBadges = Set<String>.from(data['badges'] ?? []);

    final mergedPBs = <String, int>{...playerPBs};
    globalPBs.forEach((taskId, darts) {
      final prev = mergedPBs[taskId] ?? 0;
      if (prev == 0 || (darts > 0 && darts < prev)) {
        mergedPBs[taskId] = darts;
      }
    });
    final mergedBadges = {...playerBadges, ...globalBadges}.toList();

    await playerRef.update({
      'ownerDeviceId': _cachedDeviceId,
      'academyPBs': mergedPBs,
      'badges': mergedBadges,
    });

    await _userGlobalProfileRef.set({
      'academyPBs': mergedPBs,
      'badges': mergedBadges,
    }, SetOptions(merge: true));

    return true;
  }

  /// Admin-only: regenerate a player's 6-character claimCode
  Future<String> regeneratePlayerClaimCode(String playerId) async {
    final newCode = _generateCode();
    await _playersRef.doc(playerId).update({'claimCode': newCode});
    return newCode;
  }

  /// Real-time stream of all players in the active group
  Stream<List<PlayerModel>> watchPlayers() {
    return _playersRef.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => PlayerModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Real-time stream of recent matches in the active group
  Stream<List<MatchModel>> watchRecentMatches({int limit = 20}) {
    return _matchesRef
        .orderBy('playedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => MatchModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  /// Real-time stream of all matches belonging to a single competition
  Stream<List<MatchModel>> watchCompetitionMatches(String competitionId) {
    return _matchesRef
        .where('competitionId', isEqualTo: competitionId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => MatchModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.playedAt.compareTo(a.playedAt));
          return list;
        });
  }

  /// Real-time stream of all competitions in the active group
  Stream<List<CompetitionModel>> watchCompetitions() {
    return _competitionsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CompetitionModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  /// Save an Academy task completion & sync personal Academy PBs across all groups
  Future<void> recordAcademyCompletion({
    required String playerId,
    required AcademyTask task,
    required int dartsThrown,
  }) async {
    final playerRef = _playersRef.doc(playerId);
    final snap = await playerRef.get();
    if (!snap.exists) {
      return;
    }

    final player = PlayerModel.fromMap(snap.data()!, snap.id);
    final newPBs = Map<String, int>.from(player.academyPBs);
    final prevBest = newPBs[task.id] ?? 0;

    if (prevBest == 0 || dartsThrown < prevBest) {
      newPBs[task.id] = dartsThrown;
    }

    final newBadges = Set<String>.from(player.badges);
    newBadges.add('Academy Graduate');

    if (task.id == 'exp_89') {
      newBadges.add('Maximum 180');
    }
    if (task.id == 'exp_90') {
      newBadges.add('The Big Fish (170)');
    }

    final begDone = AcademyTask.beginnerTasks.every(
      (t) => newPBs.containsKey(t.id),
    );
    final intDone = AcademyTask.intermediateTasks.every(
      (t) => newPBs.containsKey(t.id),
    );
    final expDone = AcademyTask.expertTasks.every(
      (t) => newPBs.containsKey(t.id),
    );

    if (begDone) {
      newBadges.add('Bronze Academy Crest');
    }
    if (intDone) {
      newBadges.add('Silver Academy Crest');
    }
    if (expDone) {
      newBadges.add('Gold Academy Crest');
    }

    await playerRef.update({
      'academyPBs': newPBs,
      'badges': newBadges.toList(),
    });

    // Sync personal Academy progress & badges across any other group where this user has a profile
    if (player.ownerDeviceId.isNotEmpty) {
      await _db.collection('global_users').doc(player.ownerDeviceId).set({
        'academyPBs': newPBs,
        'badges': newBadges.toList(),
      }, SetOptions(merge: true));

      final otherProfiles = await _db
          .collectionGroup('players')
          .where('ownerDeviceId', isEqualTo: player.ownerDeviceId)
          .get();

      for (final otherDoc in otherProfiles.docs) {
        if (otherDoc.reference.path != playerRef.path) {
          await otherDoc.reference.update({
            'academyPBs': newPBs,
            'badges': newBadges.toList(),
          });
        }
      }
    }
  }

  /// Create a new competition and generate its initial fixtures
  Future<CompetitionModel> createCompetition({
    required String name,
    required String format,
    required String gameMode,
    required bool doubleOut,
    int setsToWin = 1,
    int? legsPerSet,
    required int legsToWin,
    required List<PlayerModel> participants,
  }) async {
    final docRef = _competitionsRef.doc();
    final fixtures = _generateInitialFixtures(format, participants);
    final effectiveLegsPerSet = legsPerSet ?? legsToWin;

    final comp = CompetitionModel(
      id: docRef.id,
      name: name.trim(),
      format: format,
      gameMode: gameMode,
      doubleOut: doubleOut,
      setsToWin: setsToWin,
      legsPerSet: effectiveLegsPerSet,
      legsToWin: effectiveLegsPerSet,
      participantIds: participants.map((p) => p.id).toList(),
      fixtures: fixtures,
      createdAt: DateTime.now(),
    );

    await docRef.set(comp.toMap());
    return comp;
  }

  List<CompetitionFixture> _generateInitialFixtures(
    String format,
    List<PlayerModel> players,
  ) {
    final List<CompetitionFixture> list = [];
    int counter = 1;

    if (format == 'Head to Head' && players.length >= 2) {
      list.add(
        CompetitionFixture(
          id: 'fix_1',
          roundLabel: 'Head-to-Head Showdown',
          player1Id: players[0].id,
          player1Name: players[0].name,
          player2Id: players[1].id,
          player2Name: players[1].name,
        ),
      );
      return list;
    }

    if (format == 'Knockout') {
      final shuffled = List<PlayerModel>.from(players)..shuffle();
      if (shuffled.length >= 4) {
        list.add(
          CompetitionFixture(
            id: 'sf_1',
            roundLabel: 'Semi-Final 1',
            player1Id: shuffled[0].id,
            player1Name: shuffled[0].name,
            player2Id: shuffled[1].id,
            player2Name: shuffled[1].name,
          ),
        );
        list.add(
          CompetitionFixture(
            id: 'sf_2',
            roundLabel: 'Semi-Final 2',
            player1Id: shuffled[2].id,
            player1Name: shuffled[2].name,
            player2Id: shuffled[3].id,
            player2Name: shuffled[3].name,
          ),
        );
      } else if (shuffled.length >= 2) {
        list.add(
          CompetitionFixture(
            id: 'final_1',
            roundLabel: 'Final',
            player1Id: shuffled[0].id,
            player1Name: shuffled[0].name,
            player2Id: shuffled[1].id,
            player2Name: shuffled[1].name,
          ),
        );
      }
      return list;
    }

    if (format == 'Winner Stays On' && players.length >= 2) {
      list.add(
        CompetitionFixture(
          id: 'wso_1',
          roundLabel: 'King of the Oche #1',
          player1Id: players[0].id,
          player1Name: players[0].name,
          player2Id: players[1].id,
          player2Name: players[1].name,
        ),
      );
      return list;
    }

    final rounds = format == 'League' ? 2 : 1;
    for (int r = 1; r <= rounds; r++) {
      for (int i = 0; i < players.length; i++) {
        for (int j = i + 1; j < players.length; j++) {
          final pA = r.isOdd ? players[i] : players[j];
          final pB = r.isOdd ? players[j] : players[i];
          list.add(
            CompetitionFixture(
              id: 'fix_$counter',
              roundLabel: rounds > 1
                  ? 'Leg $r • Match $counter'
                  : 'Match $counter',
              player1Id: pA.id,
              player1Name: pA.name,
              player2Id: pB.id,
              player2Name: pB.name,
            ),
          );
          counter++;
        }
      }
    }
    return list;
  }

  /// Crown a champion on a competition & award the trophy to their profile
  Future<void> crownCompetitionChampion({
    required String competitionId,
    required String competitionName,
    required String championId,
    required String championName,
  }) async {
    await _competitionsRef.doc(competitionId).update({
      'championId': championId,
      'championName': championName,
    });

    final playerRef = _playersRef.doc(championId);
    final snap = await playerRef.get();
    if (snap.exists) {
      final trophies = List<String>.from(snap.data()?['trophies'] ?? []);
      final trophyTitle = '$competitionName Champion';
      if (!trophies.contains(trophyTitle)) {
        trophies.add(trophyTitle);
        await playerRef.update({'trophies': trophies});
      }
    }
  }

  /// Create a brand-new player profile (optionally linked to this device's global Academy stats)
  Future<PlayerModel> createPlayer({
    required String name,
    required String tagline,
    required int colorValue,
    bool linkToMyDevice = false,
    Uint8List? imageBytes,
  }) async {
    final docRef = _playersRef.doc();
    String photoUrl = '';

    if (imageBytes != null) {
      photoUrl = await uploadPlayerPhoto(docRef.id, imageBytes);
    }

    // Pull existing global Academy PBs & badges if linking to this user's personal profile
    Map<String, int> inheritedPBs = {};
    List<String> inheritedBadges = [];
    if (linkToMyDevice && _cachedDeviceId.isNotEmpty) {
      await getOrCreatePersonalRecoveryCode();
      final globalSnap = await _userGlobalProfileRef.get();
      if (globalSnap.exists && globalSnap.data() != null) {
        inheritedPBs = Map<String, int>.from(
          globalSnap.data()!['academyPBs'] ?? {},
        );
        inheritedBadges = List<String>.from(globalSnap.data()!['badges'] ?? []);
      }
    }

    final claimCode = _generateCode();
    final player = PlayerModel(
      id: docRef.id,
      ownerDeviceId: linkToMyDevice ? _cachedDeviceId : '',
      name: name.trim(),
      tagline: tagline.trim().isEmpty ? 'Ready for the oche!' : tagline.trim(),
      photoUrl: photoUrl,
      colorValue: colorValue,
      academyPBs: inheritedPBs,
      badges: inheritedBadges,
    );

    final playerMap = player.toMap()..['claimCode'] = claimCode;
    await docRef.set(playerMap);
    return player;
  }

  /// Update an existing player's name, tagline, colour, or photo
  Future<void> updatePlayerProfile({
    required String playerId,
    required String name,
    required String tagline,
    required int colorValue,
    Uint8List? newImageBytes,
  }) async {
    final Map<String, dynamic> updates = {
      'name': name.trim(),
      'tagline': tagline.trim().isEmpty
          ? 'Ready for the oche!'
          : tagline.trim(),
      'colorValue': colorValue,
    };

    if (newImageBytes != null) {
      final url = await uploadPlayerPhoto(playerId, newImageBytes);
      updates['photoUrl'] = url;
    }

    await _playersRef.doc(playerId).update(updates);
  }

  /// Upload profile picture bytes to Firebase Storage
  Future<String> uploadPlayerPhoto(String playerId, Uint8List bytes) async {
    final ref = _storage.ref().child(
      'leagues/$activeGroupId/avatars/$playerId.jpg',
    );
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return await ref.getDownloadURL();
  }

  /// Save a completed match, update player stats, and advance competition fixtures
  Future<void> recordCompletedMatch(
    MatchModel match, {
    String fixtureId = '',
  }) async {
    final matchDoc = _matchesRef.doc();
    final savedMatch = MatchModel(
      id: matchDoc.id,
      competitionId: match.competitionId,
      competitionName: match.competitionName,
      gameMode: match.gameMode,
      doubleIn: match.doubleIn,
      doubleOut: match.doubleOut,
      setsToWin: match.setsToWin,
      legsPerSet: match.legsPerSet,
      legsToWin: match.legsToWin,
      playedAt: match.playedAt,
      player1Id: match.player1Id,
      player1Name: match.player1Name,
      player1Sets: match.player1Sets,
      player1Legs: match.player1Legs,
      player1Avg: match.player1Avg,
      player1BestFinish: match.player1BestFinish,
      player1Darts: match.player1Darts,
      player1Points: match.player1Points,
      player1Count100: match.player1Count100,
      player1Count140: match.player1Count140,
      player1Count180: match.player1Count180,
      player1CheckoutAttempts: match.player1CheckoutAttempts,
      player1CheckoutsHit: match.player1CheckoutsHit,
      player1DoublesHit: match.player1DoublesHit,
      player1BestLeg: match.player1BestLeg,
      player2Id: match.player2Id,
      player2Name: match.player2Name,
      player2Sets: match.player2Sets,
      player2Legs: match.player2Legs,
      player2Avg: match.player2Avg,
      player2BestFinish: match.player2BestFinish,
      player2Darts: match.player2Darts,
      player2Points: match.player2Points,
      player2Count100: match.player2Count100,
      player2Count140: match.player2Count140,
      player2Count180: match.player2Count180,
      player2CheckoutAttempts: match.player2CheckoutAttempts,
      player2CheckoutsHit: match.player2CheckoutsHit,
      player2DoublesHit: match.player2DoublesHit,
      player2BestLeg: match.player2BestLeg,
      winnerId: match.winnerId,
    );

    final isCompetitive = match.competitionId.isNotEmpty;

    await _db.runTransaction((tx) async {
      final p1Ref = _playersRef.doc(match.player1Id);
      final p2Ref = _playersRef.doc(match.player2Id);
      final p1Snap = await tx.get(p1Ref);
      final p2Snap = await tx.get(p2Ref);

      tx.set(matchDoc, savedMatch.toMap());

      if (p1Snap.exists) {
        final p1Data = p1Snap.data()!;
        final p1 = PlayerModel.fromMap(p1Data, p1Snap.id);
        final updatedP1 = _applyMatchToPlayer(
          player: p1,
          isCompetitive: isCompetitive,
          wonMatch: match.winnerId == p1.id,
          legsFor: match.player1Legs,
          legsAgainst: match.player2Legs,
          opponentId: match.player2Id,
          opponentName: match.player2Name,
          matchAvg: match.player1Avg,
          bestFinish: match.player1BestFinish,
          dartsThrown: match.player1Darts,
          pointsScored: match.player1Points,
          c100: match.player1Count100,
          c140: match.player1Count140,
          c180: match.player1Count180,
          coAttempts: match.player1CheckoutAttempts,
          coHits: match.player1CheckoutsHit,
          doublesHit: match.player1DoublesHit,
          bestLeg: match.player1BestLeg,
        );
        final map1 = updatedP1.toMap();
        if (p1Data.containsKey('claimCode')) {
          map1['claimCode'] = p1Data['claimCode'];
        }
        tx.update(p1Ref, map1);
      }

      if (p2Snap.exists) {
        final p2Data = p2Snap.data()!;
        final p2 = PlayerModel.fromMap(p2Data, p2Snap.id);
        final updatedP2 = _applyMatchToPlayer(
          player: p2,
          isCompetitive: isCompetitive,
          wonMatch: match.winnerId == p2.id,
          legsFor: match.player2Legs,
          legsAgainst: match.player1Legs,
          opponentId: match.player1Id,
          opponentName: match.player1Name,
          matchAvg: match.player2Avg,
          bestFinish: match.player2BestFinish,
          dartsThrown: match.player2Darts,
          pointsScored: match.player2Points,
          c100: match.player2Count100,
          c140: match.player2Count140,
          c180: match.player2Count180,
          coAttempts: match.player2CheckoutAttempts,
          coHits: match.player2CheckoutsHit,
          doublesHit: match.player2DoublesHit,
          bestLeg: match.player2BestLeg,
        );
        final map2 = updatedP2.toMap();
        if (p2Data.containsKey('claimCode')) {
          map2['claimCode'] = p2Data['claimCode'];
        }
        tx.update(p2Ref, map2);
      }
    });

    if (isCompetitive) {
      await _advanceCompetitionAfterMatch(match, fixtureId: fixtureId);
    }
  }

  Future<void> _advanceCompetitionAfterMatch(
    MatchModel match, {
    required String fixtureId,
  }) async {
    final compRef = _competitionsRef.doc(match.competitionId);
    final snap = await compRef.get();
    if (!snap.exists) {
      return;
    }

    final comp = CompetitionModel.fromMap(snap.data()!, snap.id);
    final updatedFixtures = List<CompetitionFixture>.from(comp.fixtures);

    int idx = updatedFixtures.indexWhere((f) => f.id == fixtureId);
    if (idx == -1) {
      idx = updatedFixtures.indexWhere(
        (f) =>
            !f.completed &&
            ((f.player1Id == match.player1Id &&
                    f.player2Id == match.player2Id) ||
                (f.player1Id == match.player2Id &&
                    f.player2Id == match.player1Id)),
      );
    }

    if (idx != -1) {
      final old = updatedFixtures[idx];
      final p1IsFirst = old.player1Id == match.player1Id;
      updatedFixtures[idx] = CompetitionFixture(
        id: old.id,
        roundLabel: old.roundLabel,
        player1Id: old.player1Id,
        player1Name: old.player1Name,
        player2Id: old.player2Id,
        player2Name: old.player2Name,
        player1Sets: p1IsFirst ? match.player1Sets : match.player2Sets,
        player2Sets: p1IsFirst ? match.player2Sets : match.player1Sets,
        player1Legs: p1IsFirst ? match.player1Legs : match.player2Legs,
        player2Legs: p1IsFirst ? match.player2Legs : match.player1Legs,
        winnerId: match.winnerId,
        completed: true,
      );
    }

    final winnerName = match.winnerId == match.player1Id
        ? match.player1Name
        : match.player2Name;

    if (comp.format == 'Knockout') {
      final sfs = updatedFixtures
          .where((f) => f.roundLabel.startsWith('Semi-Final') && f.completed)
          .toList();
      final hasFinal = updatedFixtures.any((f) => f.roundLabel == 'Final');
      if (sfs.length == 2 && !hasFinal) {
        final w1Id = sfs[0].winnerId;
        final w1Name = w1Id == sfs[0].player1Id
            ? sfs[0].player1Name
            : sfs[0].player2Name;
        final w2Id = sfs[1].winnerId;
        final w2Name = w2Id == sfs[1].player1Id
            ? sfs[1].player1Name
            : sfs[1].player2Name;
        updatedFixtures.add(
          CompetitionFixture(
            id: 'final_1',
            roundLabel: 'Final',
            player1Id: w1Id,
            player1Name: w1Name,
            player2Id: w2Id,
            player2Name: w2Name,
          ),
        );
      } else if (hasFinal && updatedFixtures.last.completed) {
        await crownCompetitionChampion(
          competitionId: comp.id,
          competitionName: comp.name,
          championId: match.winnerId,
          championName: winnerName,
        );
      }
    } else if (comp.format == 'Winner Stays On') {
      final nextIndex =
          (updatedFixtures.length + 1) % comp.participantIds.length;
      final nextChallengerId = comp.participantIds[nextIndex];
      final challengerSnap = await _playersRef.doc(nextChallengerId).get();
      final challengerName = challengerSnap.data()?['name'] ?? 'Challenger';
      updatedFixtures.add(
        CompetitionFixture(
          id: 'wso_${updatedFixtures.length + 1}',
          roundLabel: 'King of the Oche #${updatedFixtures.length + 1}',
          player1Id: match.winnerId,
          player1Name: winnerName,
          player2Id: nextChallengerId,
          player2Name: challengerName,
        ),
      );
    } else if (comp.format == 'Head to Head') {
      await crownCompetitionChampion(
        competitionId: comp.id,
        competitionName: comp.name,
        championId: match.winnerId,
        championName: winnerName,
      );
    }

    await compRef.update({
      'fixtures': updatedFixtures.map((f) => f.toMap()).toList(),
    });
  }

  PlayerModel _applyMatchToPlayer({
    required PlayerModel player,
    required bool isCompetitive,
    required bool wonMatch,
    required int legsFor,
    required int legsAgainst,
    required String opponentId,
    required String opponentName,
    required double matchAvg,
    required int bestFinish,
    required int dartsThrown,
    required int pointsScored,
    required int c100,
    required int c140,
    required int c180,
    required int coAttempts,
    required int coHits,
    required Map<String, int> doublesHit,
    required int bestLeg,
  }) {
    final newDoubles = Map<String, int>.from(player.doubleHits);
    doublesHit.forEach((dbl, hitCount) {
      newDoubles[dbl] = (newDoubles[dbl] ?? 0) + hitCount;
    });

    final newWinsVs = Map<String, int>.from(player.winsVsOpponent);
    final newLossesVs = Map<String, int>.from(player.lossesVsOpponent);
    int newStreak = player.currentStreak;
    int newLongestStreak = player.longestWinStreak;
    String biggestWin = player.biggestWin;
    int biggestWinMargin = player.biggestWinMargin;
    String worstLoss = player.worstLoss;
    int worstLossMargin = player.worstLossMargin;

    // Only competitive matches affect W/L records, rivalries, streaks, and worst loss
    if (isCompetitive) {
      if (wonMatch) {
        newWinsVs[opponentId] = (newWinsVs[opponentId] ?? 0) + 1;
      } else {
        newLossesVs[opponentId] = (newLossesVs[opponentId] ?? 0) + 1;
      }

      newStreak = wonMatch ? player.currentStreak + 1 : 0;
      if (newStreak > newLongestStreak) {
        newLongestStreak = newStreak;
      }

      final int margin = (legsFor - legsAgainst).abs();
      if (wonMatch && (margin >= biggestWinMargin || biggestWin == '-')) {
        biggestWinMargin = margin;
        biggestWin = '$legsFor-$legsAgainst vs $opponentName';
      }
      if (!wonMatch && (margin >= worstLossMargin || worstLoss == '-')) {
        worstLossMargin = margin;
        worstLoss = '$legsFor-$legsAgainst vs $opponentName';
      }
    }

    int updatedBestLeg = player.bestLegDarts;
    if (bestLeg > 0 && (updatedBestLeg == 0 || bestLeg < updatedBestLeg)) {
      updatedBestLeg = bestLeg;
    }

    final newBadges = Set<String>.from(player.badges);
    if (isCompetitive && wonMatch) {
      newBadges.add('First Victory');
    }
    if (c180 > 0 || player.count180s > 0) {
      newBadges.add('Maximum 180');
    }
    if (bestFinish >= 100 || player.bestFinish >= 100) {
      newBadges.add('Ton+ Checkout');
    }
    if (bestFinish == 170 || player.bestFinish == 170) {
      newBadges.add('The Big Fish (170)');
    }
    if (newLongestStreak >= 3) {
      newBadges.add('Hat-Trick Streak');
    }

    return PlayerModel(
      id: player.id,
      ownerDeviceId: player.ownerDeviceId,
      name: player.name,
      tagline: player.tagline,
      photoUrl: player.photoUrl,
      colorValue: player.colorValue,
      matchesPlayed: isCompetitive
          ? player.matchesPlayed + 1
          : player.matchesPlayed,
      matchesWon: (isCompetitive && wonMatch)
          ? player.matchesWon + 1
          : player.matchesWon,
      legsPlayed: isCompetitive
          ? player.legsPlayed + legsFor + legsAgainst
          : player.legsPlayed,
      legsWon: isCompetitive ? player.legsWon + legsFor : player.legsWon,
      totalPointsScored: player.totalPointsScored + pointsScored,
      totalDartsThrown: player.totalDartsThrown + dartsThrown,
      highestMatchAvg: matchAvg > player.highestMatchAvg
          ? matchAvg
          : player.highestMatchAvg,
      count100Plus: player.count100Plus + c100,
      count140Plus: player.count140Plus + c140,
      count180s: player.count180s + c180,
      bestFinish: bestFinish > player.bestFinish
          ? bestFinish
          : player.bestFinish,
      bestLegDarts: updatedBestLeg,
      checkoutAttempts: player.checkoutAttempts + coAttempts,
      checkoutsHit: player.checkoutsHit + coHits,
      doubleHits: newDoubles,
      currentStreak: newStreak,
      longestWinStreak: newLongestStreak,
      biggestWin: biggestWin,
      biggestWinMargin: biggestWinMargin,
      worstLoss: worstLoss,
      worstLossMargin: worstLossMargin,
      winsVsOpponent: newWinsVs,
      lossesVsOpponent: newLossesVs,
      badges: newBadges.toList(),
      trophies: player.trophies,
      academyPBs: player.academyPBs,
    );
  }
}
