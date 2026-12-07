import 'package:package_info_plus/package_info_plus.dart';

abstract final class AppIdentity {
  static String _name = 'Homepanel';

  static String get name => _name;

  static void load(PackageInfo packageInfo) {
    final label = packageInfo.appName.trim();
    if (label.isNotEmpty) _name = label;
  }
}
