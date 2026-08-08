import 'dart:typed_data';

class AppItem {
  final String name;
  final String packageName;
  final Uint8List icon;

  AppItem({
    required this.name,
    required this.packageName,
    required this.icon,
  });
}