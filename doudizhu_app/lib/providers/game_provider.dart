import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/session.dart';
import '../models/round.dart';
import '../services/database_service.dart';
import '../utils/score_calculator.dart';

class AllTimeStat {
  final int sessionsPlayed;
  final int totalScore;
  final int roundsPlayed;
  final int wins;

  const AllTimeStat({
    required this.sessionsPlayed,
    required this.totalScore,
    required this.roundsPlayed,
    required this.wins,
  });
}

class GameProvider extends ChangeNotifier {
  final DatabaseService _db;
  final _uuid = const Uuid();

  Session? _currentSession;
  List<GameRound> _currentRounds = [];
  List<Session> _allSessions = [];
  List<GameRound> _allRounds = [];

  GameProvider(this._db);

  Session? get currentSession => _currentSession;
  List<GameRound> get currentRounds => _currentRounds;
  List<Session> get allSessions => _allSessions;

  Map<String, AllTimeStat> get allTimeStats {
    final stats = <String, AllTimeStat>{};
    AllTimeStat ensure(String playerId) =>
        stats[playerId] ??
        const AllTimeStat(sessionsPlayed: 0, totalScore: 0, roundsPlayed: 0, wins: 0);
    for (final session in _allSessions) {
      for (final playerId in session.playerIds) {
        final s = ensure(playerId);
        stats[playerId] = AllTimeStat(
          sessionsPlayed: s.sessionsPlayed + 1,
          totalScore: s.totalScore,
          roundsPlayed: s.roundsPlayed,
          wins: s.wins,
        );
      }
    }
    for (final round in _allRounds) {
      for (final entry in round.scores.entries) {
        final s = ensure(entry.key);
        stats[entry.key] = AllTimeStat(
          sessionsPlayed: s.sessionsPlayed,
          totalScore: s.totalScore + entry.value,
          roundsPlayed: s.roundsPlayed + 1,
          wins: s.wins + (entry.value > 0 ? 1 : 0),
        );
      }
    }
    return stats;
  }

  List<GameRound> get recentRounds {
    if (_currentRounds.length <= 3) return _currentRounds;
    return _currentRounds.sublist(_currentRounds.length - 3);
  }

  Map<String, int> get totalScores {
    final scores = <String, int>{};
    for (final round in _currentRounds) {
      for (final entry in round.scores.entries) {
        scores[entry.key] = (scores[entry.key] ?? 0) + entry.value;
      }
    }
    return scores;
  }

  static Map<String, int> cumulativeScoresUpTo(List<GameRound> rounds, int index) {
    final scores = <String, int>{};
    for (var i = 0; i <= index && i < rounds.length; i++) {
      for (final entry in rounds[i].scores.entries) {
        scores[entry.key] = (scores[entry.key] ?? 0) + entry.value;
      }
    }
    return scores;
  }

  Future<void> loadLatestSession() async {
    _currentSession = await _db.getLatestSession();
    if (_currentSession != null) {
      _currentRounds = await _db.getRoundsForSession(_currentSession!.id);
    }
    notifyListeners();
  }

  Future<void> loadAllSessions() async {
    _allSessions = await _db.getAllSessions();
    _allRounds = await _db.getAllRounds();
    notifyListeners();
  }

  Future<void> createNewSession(List<String> playerIds) async {
    final session = Session(
      id: _uuid.v4(),
      createdAt: DateTime.now(),
      playerIds: playerIds,
    );
    await _db.createSession(session);
    _currentSession = session;
    _currentRounds = [];
    notifyListeners();
  }

  Future<void> addRound({
    required String landlordId,
    required List<String> farmerIds,
    required bool isLandlordWin,
    required bool spring,
    required bool blind,
    required int kickCount,
    required String? kickFarmerId,
    required int bombCount,
  }) async {
    if (_currentSession == null) return;

    final result = calculateRoundScores(
      isLandlordWin: isLandlordWin,
      spring: spring,
      blind: blind,
      kickCount: kickCount,
      bombCount: bombCount,
    );

    final scores = <String, int>{};
    final String farmerA;
    final String farmerB;

    if (kickCount > 0 && kickFarmerId != null) {
      farmerA = kickFarmerId;
      farmerB = farmerIds.firstWhere((id) => id != kickFarmerId);
    } else {
      farmerA = farmerIds[0];
      farmerB = farmerIds[1];
    }

    scores[landlordId] = result.landlordScore;
    scores[farmerA] = result.farmerAScore;
    scores[farmerB] = result.farmerBScore;

    final round = GameRound(
      id: _uuid.v4(),
      sessionId: _currentSession!.id,
      roundIndex: _currentRounds.length + 1,
      landlordId: landlordId,
      farmerIds: farmerIds,
      isLandlordWin: isLandlordWin,
      spring: spring,
      blind: blind,
      kickCount: kickCount,
      kickFarmerId: kickFarmerId,
      bombCount: bombCount,
      scores: scores,
    );

    await _db.createRound(round);
    _currentRounds.add(round);
    notifyListeners();
  }

  Future<void> loadSessionDetail(String sessionId) async {
    final sessions = await _db.getAllSessions();
    _currentSession = sessions.firstWhere((s) => s.id == sessionId);
    _currentRounds = await _db.getRoundsForSession(sessionId);
    notifyListeners();
  }
}
