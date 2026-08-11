import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 2) {
    stderr.writeln(
      'Usage: dart rename_release_artifacts.dart <directory> <tag>',
    );
    exitCode = 64;
    return;
  }

  final directory = Directory(arguments[0]).absolute;
  final releaseTag = arguments[1];
  final match = RegExp(
    r'^v([0-9]+\.[0-9]+\.[0-9]+)-(r[1-9][0-9]*)$',
  ).firstMatch(releaseTag);

  if (match == null) {
    stderr.writeln('Invalid fork release tag: $releaseTag');
    exitCode = 64;
    return;
  }

  if (!directory.existsSync()) {
    stderr.writeln('Artifact directory does not exist: ${directory.path}');
    exitCode = 66;
    return;
  }

  final upstreamVersion = match.group(1)!;
  final revision = match.group(2)!;
  final forkVersion = '$upstreamVersion-$revision';
  final files = await directory
      .list(followLinks: false)
      .where((entity) => entity is File)
      .cast<File>()
      .toList();
  files.sort((left, right) => left.path.compareTo(right.path));

  if (files.isEmpty) {
    stderr.writeln('No release artifacts found in ${directory.path}');
    exitCode = 66;
    return;
  }

  final invalidNames = files
      .map(_fileName)
      .where(
        (name) =>
            !name.contains(upstreamVersion) && !name.contains(forkVersion),
      )
      .toList();
  if (invalidNames.isNotEmpty) {
    stderr.writeln(
      'Artifacts do not match upstream version $upstreamVersion: '
      '${invalidNames.join(', ')}',
    );
    exitCode = 65;
    return;
  }

  for (final file in files) {
    final name = _fileName(file);
    if (name.contains(forkVersion)) {
      stdout.writeln('Already versioned: $name');
      continue;
    }

    final renamed = name.replaceFirst(upstreamVersion, forkVersion);
    final target = File('${directory.path}${Platform.pathSeparator}$renamed');
    if (target.existsSync()) {
      stderr.writeln('Target artifact already exists: ${target.path}');
      exitCode = 73;
      return;
    }
    await file.rename(target.path);
    stdout.writeln('$name -> $renamed');
  }
}

String _fileName(File file) {
  return file.path.substring(file.parent.path.length + 1);
}
