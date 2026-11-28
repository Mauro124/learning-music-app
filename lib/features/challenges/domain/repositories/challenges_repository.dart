import '../challenge_models.dart';

/// Contrato de repositorio para persistencia de desafíos entre compañeros.
abstract interface class ChallengesRepository {
  Future<List<PeerChallenge>> loadChallenges(List<PeerChallenge> fallback);
  Future<void> saveChallenges(List<PeerChallenge> challenges);
}
