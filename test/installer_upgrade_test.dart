import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows installer clean-replaces the previous app without touching documents', () {
    final iss = File('installer/windows.iss').readAsStringSync();
    expect(iss, contains('AppId={{8F3C2A71-6B14-4E9A-9C21-7A1E4B90D2F1}'));
    expect(iss, contains('UsePreviousAppDir=yes'));
    expect(iss, contains('CloseApplications=force'));
    expect(iss, contains('RestartApplications=no'));
    expect(iss, contains('[InstallDelete]'));
    expect(iss, contains(r'Type: filesandordirs; Name: "{app}\*"'));
    expect(iss, contains('CurStepChanged'));
    expect(iss.toLowerCase(), isNot(contains('{userdocs}')));
    expect(iss.toLowerCase(), isNot(contains('documents\\')));
    final code = iss.split('[Code]').last;
    for (final line in code.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        expect(trimmed.substring(1, trimmed.length - 1), isNot(contains('{')),
            reason: 'Pascal { } comments cannot contain nested braces such as {app}');
      }
    }
  });

  test('macOS pkg preinstall removes the previous app bundle in place', () {
    final script = File('installer/macos/scripts/preinstall').readAsStringSync();
    final packager = File('scripts/package_macos.sh').readAsStringSync();
    expect(script, contains('osascript'));
    expect(script, contains('pkill'));
    expect(script, contains('|| true'));
    expect(script, contains('rm -rf "/Applications/KotaPro Studio.app"'));
    expect(packager, contains('--scripts'));
    expect(packager, contains('studio.kotapro.studio'));
    expect(packager, contains('KotaPro Studio.app'));
  });

  test('Android Lite keeps a stable application id for in-place upgrades', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "studio.kotapro.lite"'));
  });
}
