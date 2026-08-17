part of '../action.dart';

@Riverpod(keepAlive: true)
class CoreAction extends _$CoreAction {
  int _requestedRestartRevision = 0;
  Future<void>? _restartOperation;

  @override
  void build() {}

  Future<void> initCore() async {
    final isInit = await coreController.isInit;

    final version = ref.read(versionProvider);
    if (!isInit) {
      final res = await coreController.init(version);
      commonPrint.log('init result: $res');
    } else {
      await ref.read(proxiesActionProvider.notifier).updateGroups();
    }
  }

  Future<void> startCore() async {
    ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
    try {
      await coreController.start();
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      await initCore();
    } catch (error) {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
      globalState.showNotifier(error.toString());
    }
  }

  @protected
  Future<CoreLifecycleResult> restartLifecycle() {
    return coreController.restart();
  }

  @protected
  Future<CoreLifecycleResult> startLifecycle() {
    return coreController.start();
  }

  @protected
  Future<CoreLifecycleResult> stopLifecycle() {
    return coreController.stop();
  }

  @protected
  bool get supportsHelperPortUpdate => windows != null;

  @protected
  Future<bool> isHelperPortAvailable(int port) {
    return windows!.isPortAvailable(port);
  }

  @protected
  Future<AuthorizeCode> installHelperPort(int port) {
    return windows!.registerService(port: port, force: true);
  }

  @protected
  Future<bool> persistHelperPort(int port) {
    return preferences.saveHelperPort(port);
  }

  @protected
  void useHelperPort(int port) {
    windows?.useHelperPort(port);
    globalState.helperPort = port;
  }

  @protected
  String get helperPortUpdateFailedMessage =>
      currentAppLocalizations.helperPortUpdateFailed;

  Future<void> restartCore() {
    _requestedRestartRevision++;
    final activeOperation = _restartOperation;
    if (activeOperation != null) {
      return activeOperation;
    }

    final operation = _runRestartWorker();
    _restartOperation = operation;
    return operation;
  }

  Future<void> _runRestartWorker() async {
    try {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
      await restartLifecycle();
      await _initializeAndApplyLatestIntent();
    } catch (_) {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
      rethrow;
    } finally {
      _restartOperation = null;
    }
  }

  Future<void> _initializeAndApplyLatestIntent() async {
    ref.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    await initCore();

    var appliedRevision = 0;
    while (appliedRevision < _requestedRestartRevision) {
      final revision = _requestedRestartRevision;
      if (ref.read(isStartProvider)) {
        await ref
            .read(setupActionProvider.notifier)
            .setRunning(true, initialize: true);
      } else {
        await ref.read(setupActionProvider.notifier).applyProfile(force: true);
      }
      appliedRevision = revision;
    }
  }

  Future<Result<bool>> updateHelperPort(int port) async {
    final activeOperation = _restartOperation;
    if (activeOperation != null) {
      await activeOperation;
    }

    if (!supportsHelperPortUpdate) {
      return Result.error(currentAppLocalizations.helperPortUpdateFailed);
    }
    final currentPort = globalState.helperPort;
    if (port == currentPort) {
      return Result.success(true);
    }
    if (!isValidHelperPort(port)) {
      return Result.error(
        currentAppLocalizations.portTip(currentAppLocalizations.helperPort),
      );
    }
    final patchConfig = ref.read(patchClashConfigProvider);
    if (isHelperPortConflict(port, [
      patchConfig.mixedPort,
      patchConfig.port,
      patchConfig.socksPort,
      patchConfig.redirPort,
      patchConfig.tproxyPort,
    ])) {
      return Result.error(currentAppLocalizations.helperPortConflictTip);
    }
    if (!await isHelperPortAvailable(port)) {
      return Result.error(currentAppLocalizations.helperPortOccupiedTip(port));
    }

    _requestedRestartRevision++;
    late Result<bool> result;
    final operation =
        _runHelperPortUpdate(currentPort: currentPort, nextPort: port).then((
          value,
        ) {
          result = value;
        });
    _restartOperation = operation;
    try {
      await operation;
      return result;
    } finally {
      if (identical(_restartOperation, operation)) {
        _restartOperation = null;
      }
    }
  }

  Future<Result<bool>> _runHelperPortUpdate({
    required int currentPort,
    required int nextPort,
  }) async {
    ref.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
    try {
      await stopLifecycle();
      final result = await _replaceHelperPort(
        currentPort: currentPort,
        nextPort: nextPort,
      );
      await startLifecycle();
      await _initializeAndApplyLatestIntent();
      return result;
    } catch (_) {
      ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
      rethrow;
    }
  }

  Future<Result<bool>> _replaceHelperPort({
    required int currentPort,
    required int nextPort,
  }) async {
    try {
      final installResult = await installHelperPort(nextPort);
      if (installResult == AuthorizeCode.error) {
        await _restoreHelperPort(currentPort);
        return Result.error(helperPortUpdateFailedMessage);
      }
      if (!await persistHelperPort(nextPort)) {
        await _restoreHelperPort(currentPort);
        return Result.error(helperPortUpdateFailedMessage);
      }
      useHelperPort(nextPort);
      return Result.success(true);
    } catch (_) {
      await _restoreHelperPort(currentPort);
      return Result.error(helperPortUpdateFailedMessage);
    }
  }

  Future<void> _restoreHelperPort(int port) async {
    try {
      await installHelperPort(port);
    } catch (_) {
      // The direct Core fallback remains available when Helper rollback fails.
    } finally {
      useHelperPort(port);
    }
  }
}
