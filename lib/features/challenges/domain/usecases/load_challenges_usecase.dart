import '../entities/peer_challenge.dart';
import '../repositories/challenges_repository.dart';

class LoadChallengesUseCase {
  const LoadChallengesUseCase(this._repository);

  final ChallengesRepository _repository;

  Future<List<PeerChallenge>> call(List<PeerChallenge> fallback) {
    return _repository.loadChallenges(fallback);
  }
}
