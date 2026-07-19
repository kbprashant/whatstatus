import '../entities/status_item.dart';
import '../repositories/status_repository.dart';

/// Single-purpose use case (SRP): fetch the current list of statuses.
/// Kept as a thin wrapper deliberately - it exists so presentation code
/// depends on an intention-revealing use case rather than the whole
/// repository surface, without adding real complexity.
class GetStatuses {
  final StatusRepository _repository;

  const GetStatuses(this._repository);

  Future<List<StatusItem>> call() => _repository.getStatuses();
}
