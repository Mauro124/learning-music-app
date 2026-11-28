import '../entities/peer_challenge.dart';
import '../repositories/challenges_repository.dart';

class SaveChallengeUseCase {
  const SaveChallengeUseCase(this._repository);

  final ChallengesRepository _repository;

  Future<List<PeerChallenge>> call(
    List<PeerChallenge> current,
    PeerChallenge challenge,
  ) async {
    final idx = current.indexWhere((c) => c.code == challenge.code);
    final List<PeerChallenge> next;
    if (idx == -1) {
      next = [challenge, ...current];
    } else {
      next = [...current];
      next[idx] = challenge;
    }
    await _repository.saveChallenges(next);
    return next;
  }
}
