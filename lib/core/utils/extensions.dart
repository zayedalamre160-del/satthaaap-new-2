import 'package:flutter/widgets.dart';

extension TranslationExt on BuildContext {
  String tr(String ar, String en) {
    bool isArabic = true;
    try {
      isArabic = Localizations.localeOf(this).languageCode == 'ar';
    } catch (_) {}
    return isArabic ? ar : en;
  }
}
