import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_storage.dart';

class UploadService {
  final Map<String, FakeUploadTask> _uploadTasks = {};
  static UploadService instance = UploadService();

  static Future<void> upload({
    required String taskId,
    required File file,
    required String path,
    required void Function(FakeTaskSnapshot) onUploadDone,
    required void Function() onUploadError,
  }) async {
    final uploadTask = await ProviderContainer()
        .read(firebaseStorageRepoProvider)
        .uploadFileToFirebase(file, path);

    instance._uploadTasks[taskId] = uploadTask;
    uploadTask.then<void>(
      (snapshot) {
        onUploadDone(snapshot);
        instance._uploadTasks.remove(taskId);
      },
      onError: (_) => onUploadError(),
    );
  }

  static Future<void> cancelUpload(String taskId) async {
    final task = instance._uploadTasks[taskId];
    if (task == null) return;
    await task.cancel();
    instance._uploadTasks.remove(taskId);
  }

  static Stream<FakeTaskSnapshot>? getUploadStream(String taskId) {
    final task = instance._uploadTasks[taskId];
    if (task == null) return null;
    return task.snapshotEvents;
  }
}
