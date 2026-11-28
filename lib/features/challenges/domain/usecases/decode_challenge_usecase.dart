import '../entities/peer_challenge.dart';

class DecodeChallengeUseCase {
  const DecodeChallengeUseCase();

  PeerChallenge? call(String raw) => PeerChallenge.decodeFromCodeOrLink(raw);
}
