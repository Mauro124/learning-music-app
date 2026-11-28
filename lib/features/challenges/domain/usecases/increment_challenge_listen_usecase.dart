import '../entities/peer_challenge.dart';
import '../repositories/challenges_repository.dart';

class IncrementChallengeListenUseCase {
  const IncrementChallengeListenUseCase(this._repository);

  final ChallengesRepository _repository;

  Future<List<PeerChallenge>> call(
    List<PeerChallenge> current,
    String code,
  ) async {
    final idx = current.indexWhere((c) => c.code == code);
    if (idx == -1) return current;
    final next = [...current];
    next[idx] = next[idx].copyWith(listensUsed: next[idx].listensUsed + 1);
    await _repository.saveChallenges(next);
    return next;
  }
}
