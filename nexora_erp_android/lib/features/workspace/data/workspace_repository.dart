import 'dart:io';

import '../../../core/network/nexora_api_client.dart';
import '../../../core/storage/offline_database.dart';
import '../../../core/storage/secure_session_storage.dart';

class WorkspaceRepository {
  WorkspaceRepository({
    required this._api,
    required this._db,
    required this._storage,
  });

  final NexoraApiClient _api;
  final OfflineDatabase _db;
  final SecureSessionStorage _storage;

  static const _snapshotKey = 'active_workspace';

  /// Keys that are safe to queue offline when connectivity is unavailable.
  /// Administrative actions (approvals, staff creation, password resets, fees)
  /// require live server verification.
  static const Set<String> offlineEligibleKeys = {
    'draft',
    'grades',
    'prefsStudent',
    'prefsTeacher',
    'prefsAdmin',
  };

  Future<Map<String, dynamic>> fetchRemoteWorkspace() async {
    final data = await _api.fetchWorkspace();
    await _db.saveWorkspaceSnapshot(_snapshotKey, data);
    return data;
  }

  Future<({Map<String, dynamic> data, int updatedAt})?> loadCachedWorkspace() {
    return _db.loadWorkspaceSnapshot(_snapshotKey);
  }

  Future<dynamic> postAction(String k, dynamic v) async {
    final res = await _api.postAction(k, v);
    if (k == 'logout') {
      await _db.clearWorkspaceSnapshots();
      await _db.clearSyncQueue();
    }
    return res;
  }

  Future<void> enqueueOfflineSave(String k, dynamic v) async {
    if (!offlineEligibleKeys.contains(k)) {
      throw NexoraApiException(
        'This action requires an active internet connection.',
      );
    }
    await _db.enqueueOperation(k, v);
  }

  Future<int> pendingSyncCount() => _db.pendingCount();

  Future<int> flushSyncQueue() async {
    final ops = await _db.getPendingOperations();
    var synced = 0;
    for (final op in ops) {
      try {
        await _api.postAction(op.opKey, op.payload);
        await _db.removeOperation(op.id);
        synced++;
      } on NexoraApiException catch (e) {
        await _db.markRetryFailure(op.id, e.message);
        if (e.statusCode == 401 || e.statusCode == 403) {
          rethrow;
        }
      }
    }
    return synced;
  }

  Future<Map<String, dynamic>> uploadMedia({
    required File file,
    required String name,
    required String audience,
    required String contentType,
    void Function(int sent, int total)? onProgress,
  }) => _api.uploadMedia(
    file: file,
    name: name,
    audience: audience,
    contentType: contentType,
    onProgress: onProgress,
  );

  Future<void> downloadMedia({
    required String url,
    required String savePath,
    void Function(int received, int total)? onProgress,
  }) => _api.downloadMedia(
    relativeOrAbsoluteUrl: url,
    savePath: savePath,
    onProgress: onProgress,
  );

  Future<String?> getLastDenId() => _storage.getLastDenId();
  Future<void> setLastDenId(String? denId) => _storage.setLastDenId(denId);
  Future<String> getBaseUrl() => _api.getBaseUrl();
  Future<void> setBaseUrl(String? url) => _storage.setApiBaseUrl(url);
}
