import '../entities/practice_overview.dart';
import '../repositories/practice_repository.dart';

class SaveUserNameUseCase {
  const SaveUserNameUseCase(this._repository);

  final PracticeRepository _repository;

  Future<PracticeOverview> call(PracticeOverview current, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return current;
    final next = current.copyWith(userName: trimmed);
    await _repository.saveOverview(next);
    return next;
  }
}
