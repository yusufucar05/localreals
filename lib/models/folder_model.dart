import 'package:photo_manager/photo_manager.dart';

class FolderModel {
  final String id;
  final String name;
  final AssetPathEntity pathEntity; // photo_manager klasör referansı
  final int assetCount;

  FolderModel({
    required this.id,
    required this.name,
    required this.pathEntity,
    required this.assetCount,
  });
}