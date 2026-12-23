import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/network/nexora_api_client.dart';
import '../../../core/storage/offline_database.dart';
import '../../../core/storage/secure_session_storage.dart';
import '../data/workspace_repository.dart';
import '../domain/workspace_state.dart';

final secureStorageProvider = Provider<SecureSessionStorage>(
  (ref) => SecureSessionStorage(),
);

final apiClientProvider = Provider<NexoraApiClient>(
  (ref) => NexoraApiClient(storage: ref.watch(secureStorageProvider)),
);

final workspaceRepoProvider = Provider<WorkspaceRepository>(
  (ref) => WorkspaceRepository(
    api: ref.watch(apiClientProvider),
    db: OfflineDatabase.instance,
    storage: ref.watch(secureStorageProvider),
  ),
);

final workspaceProvider =
    StateNotifierProvider<WorkspaceController, WorkspaceState>((ref) {
      return WorkspaceController(ref.watch(workspaceRepoProvider));
    });

class WorkspaceController extends StateNotifier<WorkspaceState> {
  WorkspaceController(this._repo) : super(const WorkspaceState()) {
    _init();
  }

  final WorkspaceRepository _repo;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  Future<void> _init() async {
    final results = await Connectivity().checkConnectivity();
    final offline = results.every((r) => r == ConnectivityResult.none);
    state = state.copyWith(isOffline: offline);

    _connSub = Connectivity().onConnectivityChanged.listen((list) async {
      final nowOffline = list.every((r) => r == ConnectivityResult.none);
      final wasOffline = state.isOffline;
      state = state.copyWith(isOffline: nowOffline);
      if (wasOffline && !nowOffline && !state.signedOut) {
        await syncPendingQueue();
        await refresh();
      }
    });

    await refresh();
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    final pendingCount = await _repo.pendingSyncCount();
    try {
      final data = await _repo.fetchRemoteWorkspace();
      state = state.copyWith(
        loading: false,
        isOffline: false,
        signedOut: data['signedOut'] == true,
        mustChange: data['mustChange'] == true,
        pendingSyncCount: pendingCount,
        lastSyncedAt: DateTime.now().millisecondsSinceEpoch,
        raw: data,
        clearError: true,
      );
      if (!state.signedOut && pendingCount > 0) {
        await syncPendingQueue();
      }
    } on NexoraApiException catch (e) {
      final cached = await _repo.loadCachedWorkspace();
      if (cached != null) {
        state = state.copyWith(
          loading: false,
          isOffline: true,
          signedOut: cached.data['signedOut'] == true,
          mustChange: cached.data['mustChange'] == true,
          pendingSyncCount: pendingCount,
          lastSyncedAt: cached.updatedAt,
          raw: cached.data,
          errorMessage: e.message,
        );
      } else {
        state = state.copyWith(
          loading: false,
          isOffline: e.statusCode != 401,
          signedOut: true,
          pendingSyncCount: pendingCount,
          errorMessage: e.statusCode == 401 ? null : e.message,
          clearError: e.statusCode == 401,
        );
      }
    }
  }

  Future<bool> login({
    required String role,
    required String id,
    required String password,
    required bool remember,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _repo.postAction('login', {
        'role': role,
        'id': id.trim(),
        'password': password,
        'remember': remember,
      });
      if (role == 'Student') {
        await _repo.setLastDenId(id.trim().toUpperCase());
      }
      await refresh();
      if (state.signedOut && state.errorMessage == null) {
        state = state.copyWith(
          busy: false,
          errorMessage: 'Session could not start. Check server configuration.',
        );
        return false;
      }
      state = state.copyWith(busy: false);
      return true;
    } on NexoraApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String nextPassword,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _repo.postAction('change', {
        'password': currentPassword,
        'next': nextPassword,
      });
      await refresh();
      state = state.copyWith(busy: false, toastMessage: 'Password updated');
      return true;
    } on NexoraApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return false;
    }
  }

  Future<Map<String, dynamic>?> recoverPassword({
    required String enrol,
    required String email,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final res = await _repo.postAction('recover', {
        'enrol': enrol.trim(),
        'email': email.trim(),
      });
      state = state.copyWith(busy: false);
      return res is Map<String, dynamic>
          ? res
          : Map<String, dynamic>.from(res as Map);
    } on NexoraApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return null;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(busy: true);
    try {
      await _repo.postAction('logout', {});
    } catch (_) {
      // Clear local session regardless of network availability
    }
    state = const WorkspaceState(loading: false, signedOut: true);
  }

  Future<bool> saveKey(
    String k,
    dynamic v, {
    String successMessage = 'Changes saved',
    bool queueIfOffline = false,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _repo.postAction(k, v);
      final updatedRaw = Map<String, dynamic>.from(state.raw)..[k] = v;
      state = state.copyWith(
        busy: false,
        raw: updatedRaw,
        toastMessage: successMessage,
      );
      if (state.role == 'Admin') {
        await refresh();
      }
      return true;
    } on NexoraApiException catch (e) {
      if (queueIfOffline &&
          e.statusCode == null &&
          WorkspaceRepository.offlineEligibleKeys.contains(k)) {
        await _repo.enqueueOfflineSave(k, v);
        final count = await _repo.pendingSyncCount();
        final updatedRaw = Map<String, dynamic>.from(state.raw)..[k] = v;
        state = state.copyWith(
          busy: false,
          isOffline: true,
          pendingSyncCount: count,
          raw: updatedRaw,
          toastMessage: 'Saved locally · Will sync when online',
        );
        return true;
      }
      state = state.copyWith(
        busy: false,
        errorMessage: e.message,
        toastMessage: e.message,
      );
      return false;
    }
  }

  Future<Map<String, dynamic>?> manageAction(String k, dynamic v) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final res = await _repo.postAction(k, v);
      await refresh();
      state = state.copyWith(
        busy: false,
        toastMessage: res is Map && res['den'] != null
            ? null
            : 'Record updated',
      );
      return res is Map ? Map<String, dynamic>.from(res) : {'ok': true};
    } on NexoraApiException catch (e) {
      state = state.copyWith(
        busy: false,
        errorMessage: e.message,
        toastMessage: e.message,
      );
      return null;
    }
  }

  Future<void> syncPendingQueue() async {
    try {
      final synced = await _repo.flushSyncQueue();
      final count = await _repo.pendingSyncCount();
      state = state.copyWith(
        pendingSyncCount: count,
        toastMessage: synced > 0 ? 'Synced $synced offline change(s)' : null,
      );
    } catch (e) {
      state = state.copyWith(toastMessage: NexoraErrorMapper.toUserMessage(e));
    }
  }

  void clearToast() => state = state.copyWith(clearToast: true);
  void clearError() => state = state.copyWith(clearError: true);
}
