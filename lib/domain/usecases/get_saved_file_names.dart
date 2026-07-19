import '../repositories/status_repository.dart';

class GetSavedFileNames {
  final StatusRepository _repository;

  const GetSavedFileNames(this._repository);

  Future<Set<String>> call() => _repository.getSavedFileNames();
}
