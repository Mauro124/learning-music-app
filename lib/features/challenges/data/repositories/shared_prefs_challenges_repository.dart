import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/challenge_models.dart';
import '../../domain/repositories/challenges_repository.dart';

class SharedPrefsChallengesRepository implements ChallengesRepository {
  static const String _storageKey = 'peer_challenges_v2';

  @override
  Future<List<PeerChallenge>> loadChallenges(
    List<PeerChallenge> fallback,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return fallback;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => PeerChallenge.fromJson(e as Map<String, dynamic>))
          .toList();
      return list.isNotEmpty ? list : fallback;
    } catch (_) {
      return fallback;
    }
  }

  @override
  Future<void> saveChallenges(List<PeerChallenge> challenges) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(challenges.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
