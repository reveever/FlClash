import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import 'common.dart';

const forkRevision = String.fromEnvironment('FORK_REVISION');

String formatAppVersion(String version, {String revision = forkRevision}) {
  if (revision.isEmpty) {
    return version;
  }
  return '$version-$revision';
}

extension PackageInfoExtension on PackageInfo {
  String get displayVersion => formatAppVersion(version);

  String get ua => [
    '$appName/v$version',
    'clash-verge',
    'Platform/${Platform.operatingSystem}',
  ].join(' ');
}
