import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:package_info_plus/package_info_plus.dart';

enum UpdateState { none, recommended, critical }

class AppUpdateInfo {
  final String remoteVersion;
  final String currentVersion;
  final UpdateState state;
  final bool hasNewVersion;

  const AppUpdateInfo({
    required this.remoteVersion,
    required this.currentVersion,
    required this.state,
    required this.hasNewVersion,
  });
}

class RemoteConfigService {
  static const _keyVersion = 'version';
  static const _keyUpdateState = 'update_state';

  static const _defaults = {
    _keyVersion: '',
    _keyUpdateState: 'none',
  };

  final FirebaseRemoteConfig _remoteConfig;

  RemoteConfigService(this._remoteConfig);

  static Future<RemoteConfigService> init() async {
    final remoteConfig = FirebaseRemoteConfig.instance;
    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await remoteConfig.setDefaults(_defaults);
    await remoteConfig.fetchAndActivate();
    return RemoteConfigService(remoteConfig);
  }

  Future<AppUpdateInfo> checkForUpdate() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    final remoteVersion = _remoteConfig.getString(_keyVersion);
    final stateStr = _remoteConfig.getString(_keyUpdateState).toLowerCase();

    final state = switch (stateStr) {
      'critical' => UpdateState.critical,
      'recommended' => UpdateState.recommended,
      _ => UpdateState.none,
    };

    final hasNewVersion = remoteVersion.isNotEmpty &&
        _isNewerVersion(remoteVersion, currentVersion);

    return AppUpdateInfo(
      remoteVersion: remoteVersion,
      currentVersion: currentVersion,
      state: state,
      hasNewVersion: hasNewVersion,
    );
  }

  /// Returns true if [remote] is strictly newer than [current].
  bool _isNewerVersion(String remote, String current) {
    final r = _parseVersion(remote);
    final c = _parseVersion(current);
    for (var i = 0; i < r.length && i < c.length; i++) {
      if (r[i] > c[i]) return true;
      if (r[i] < c[i]) return false;
    }
    return r.length > c.length;
  }

  List<int> _parseVersion(String v) =>
      v.split('.').map((s) => int.tryParse(s) ?? 0).toList();
}
