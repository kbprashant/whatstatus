import '../entities/status_item.dart';
import '../repositories/status_repository.dart';

class SaveStatus {
  final StatusRepository _repository;

  const SaveStatus(this._repository);

  Future<String> call(StatusItem item) => _repository.saveStatus(item);
}
