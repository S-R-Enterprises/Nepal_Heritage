import 'package:gal/gal.dart';

enum SaveResult { saved, denied, failed }

/// Small facade so gallery permission handling can be tested without a device.
abstract class GalleryFacade {
  Future<bool> hasPermission({required bool toAlbum});

  Future<bool> requestPermission({required bool toAlbum});

  Future<void> putImage(String path, {String? album});
}

class DeviceGalleryFacade implements GalleryFacade {
  @override
  Future<bool> hasPermission({required bool toAlbum}) =>
      Gal.hasPermission(toAlbum: toAlbum);

  @override
  Future<bool> requestPermission({required bool toAlbum}) =>
      Gal.requestPermission(toAlbum: toAlbum);

  @override
  Future<void> putImage(String path, {String? album}) =>
      Gal.putImage(path, album: album);
}

class GalleryService {
  GalleryService({GalleryFacade? facade})
    : _facade = facade ?? DeviceGalleryFacade();

  static const album = 'Nepal Heritage';

  final GalleryFacade _facade;

  Future<SaveResult> saveToPhone(String filePath) async {
    try {
      if (!await _facade.hasPermission(toAlbum: true)) {
        if (!await _facade.requestPermission(toAlbum: true)) {
          return SaveResult.denied;
        }
      }
      await _facade.putImage(filePath, album: album);
      return SaveResult.saved;
    } on Object {
      return SaveResult.failed;
    }
  }
}
