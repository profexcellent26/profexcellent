import 'package:flutter/material.dart';
import 'package:profexcellent/generated/l10n/app_localizations.dart';
import 'package:profexcellent/common/data/app_language.dart';
import 'package:profexcellent/locator.dart';

AppLocalizations get appText {
  return lookupAppLocalizations(Locale(locator<AppLanguage>().currentLanguage));
}
