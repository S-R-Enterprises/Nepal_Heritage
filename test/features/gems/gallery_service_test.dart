import 'package:flutter_test/flutter_test.dart';

import 'package:nepal_heritage/features/gems/data/gallery_service.dart';

class _FakeGallery implements GalleryFacade {
  bool hasPermissionResult = true;
  bool requestPermissionResult = true;
  bool throwOnPut = false;
  int permissionChecks = 0;
  int permissionRequests = 0;
  String? savedPath;
  String? savedAlbum;

  @override
  Future<bool> hasPermission({required bool toAlbum}) async {
    permissionChecks++;
    return hasPermissionResult;
  }

  @override
  Future<bool> requestPermission({required bool toAlbum}) async {
    permissionRequests++;
    return requestPermissionResult;
  }

  @override
  Future<void> putImage(String path, {String? album}) async {
    savedPath = path;
    savedAlbum = album;
    if (throwOnPut) throw StateError('gallery failed');
  }
}

void main() {
  late _FakeGallery facade;
  late GalleryService service;

  setUp(() {
    facade = _FakeGallery();
    service = GalleryService(facade: facade);
  });

  test('saves the cleaned JPEG into the Nepal Heritage album', () async {
    expect(
      await service.saveToPhone('/cache/shot.jpg'),
      SaveResult.saved,
    );
    expect(facade.savedPath, '/cache/shot.jpg');
    expect(facade.savedAlbum, GalleryService.album);
    expect(facade.permissionRequests, 0);
  });

  test('asks once when gallery access is missing', () async {
    facade.hasPermissionResult = false;
    expect(await service.saveToPhone('/cache/shot.jpg'), SaveResult.saved);
    expect(facade.permissionRequests, 1);
  });

  test('a denied permission does not copy the photo', () async {
    facade
      ..hasPermissionResult = false
      ..requestPermissionResult = false;
    expect(await service.saveToPhone('/cache/shot.jpg'), SaveResult.denied);
    expect(facade.savedPath, isNull);
  });

  test('a storage failure is reported without throwing', () async {
    facade.throwOnPut = true;
    expect(await service.saveToPhone('/cache/shot.jpg'), SaveResult.failed);
  });
}
