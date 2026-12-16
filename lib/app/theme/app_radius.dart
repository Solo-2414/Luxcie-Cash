import 'package:material_ui/material_ui.dart';

abstract final class AppRadius {
  static const card = BorderRadius.all(Radius.circular(20));
  static const control = BorderRadius.all(Radius.circular(14));
  static const sheet = BorderRadius.vertical(top: Radius.circular(28));
  static const pill = StadiumBorder();
}
