import 'package:flutter/material.dart';

/// Uygulama içi Türkçe / İngilizce (TR / EN) çeviri yardımcısı.
class AppI18n {
  static bool isEn(BuildContext context) => Localizations.localeOf(context).languageCode == 'en';

  static String t(BuildContext context, String tr, String en) => isEn(context) ? en : tr;
}
