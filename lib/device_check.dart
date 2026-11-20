import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

class DeviceStatus {
  final bool rooted, emulator;
  const DeviceStatus(this.rooted, this.emulator);
  bool get secure => !rooted && !emulator;
}

const _suPaths = [
  '/system/bin/su',
  '/system/xbin/su',
  '/sbin/su',
  '/su/bin/su',
  '/data/local/su',
  '/data/local/bin/su',
  '/data/local/xbin/su',
  '/system/sd/xbin/su',
  '/system/app/Superuser.apk',
  '/data/adb/magisk',
];

/// Heuristic root/emulator check: su binaries, test-keys builds, and the
/// OS-reported physical-device flag.
// ponytail: file/flag heuristics only; use Play Integrity if bypass-resistance matters
Future<DeviceStatus> checkDevice() async {
  final info = await DeviceInfoPlugin().androidInfo;
  final rooted = info.tags.contains('test-keys') || _suPaths.any((p) => File(p).existsSync());
  return DeviceStatus(rooted, !info.isPhysicalDevice);
}
