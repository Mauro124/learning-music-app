import '../entities/peer_challenge.dart';
import '../repositories/challenges_repository.dart';

class CompleteChallengeUseCase {
  const CompleteChallengeUseCase(this._repository);

  final ChallengesRepository _repository;

  Future<List<PeerChallenge>> call(
    List<PeerChallenge> current, {
    required String code,
    required int accuracy,
    required int completedSeconds,
  }) async {
    final idx = current.indexWhere((c) => c.code == code);
    if (idx == -1) return current;
    final next = [...current];
    next[idx] = next[idx].copyWith(
      completedAccuracy: accuracy,
      completedSeconds: completedSeconds,
    );
    await _repository.saveChallenges(next);
    return next;
  }
}
