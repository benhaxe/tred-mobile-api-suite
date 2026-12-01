import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class AppCloudStorageService {
  AppCloudStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<UploadTask> uploadFile({
    String? fileBucket,
    required String filePath,
  }) async {
    final file = File(filePath);
    return _storage.ref(fileBucket).putFile(
          file,
          SettableMetadata(contentType: 'image/png'),
        );
  }

  Future<String> getDownloadUrl({String? downloadPath}) async {
    return _storage.ref(downloadPath).getDownloadURL();
  }
}
