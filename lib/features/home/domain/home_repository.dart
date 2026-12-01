import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/domain/home_models.dart';

abstract interface class HomeRepository {
  Future<Result<HomeSnapshot, AppFailure>> loadHome();

  Future<Result<FolderSummary, AppFailure>> createFolder({
    required String name,
    required String colorHex,
  });

  Future<Result<FolderSummary, AppFailure>> toggleFolderAutoSync({
    required String folderId,
    required bool enabled,
  });

  Future<Result<LaptopLinkStatus, AppFailure>> setLinkStatus(
    LaptopLinkStatus status,
  );
}
