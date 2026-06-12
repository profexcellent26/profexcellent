import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr')
  ];

  /// No description provided for @login_title.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login_title;

  /// No description provided for @login_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get login_email;

  /// No description provided for @login_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get login_password;

  /// No description provided for @login_button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login_button;

  /// No description provided for @login_forgot_password.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get login_forgot_password;

  /// No description provided for @forgot_password_title.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgot_password_title;

  /// No description provided for @forgot_password_body.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address. If an account exists, you will receive a code to reset your password.'**
  String get forgot_password_body;

  /// No description provided for @forgot_password_submit.
  ///
  /// In en, this message translates to:
  /// **'Send email'**
  String get forgot_password_submit;

  /// No description provided for @forgot_password_success.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this address, a reset email has been sent. Check your inbox.'**
  String get forgot_password_success;

  /// No description provided for @forgot_password_back_login.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get forgot_password_back_login;

  /// No description provided for @login_register_lead.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? '**
  String get login_register_lead;

  /// No description provided for @login_register_action.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get login_register_action;

  /// No description provided for @teacher_space_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Teacher portal'**
  String get teacher_space_subtitle;

  /// No description provided for @app_brand.
  ///
  /// In en, this message translates to:
  /// **'ProfExcellent'**
  String get app_brand;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @my_groups.
  ///
  /// In en, this message translates to:
  /// **'My Groups'**
  String get my_groups;

  /// No description provided for @students.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get students;

  /// No description provided for @courses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get courses;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @live_classes.
  ///
  /// In en, this message translates to:
  /// **'Live Classes'**
  String get live_classes;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @grades.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get grades;

  /// No description provided for @homework.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get homework;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @salaries.
  ///
  /// In en, this message translates to:
  /// **'Salaries'**
  String get salaries;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @nav_section_main.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get nav_section_main;

  /// No description provided for @nav_section_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get nav_section_manage;

  /// No description provided for @nav_section_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get nav_section_settings;

  /// No description provided for @teacher_panel_label.
  ///
  /// In en, this message translates to:
  /// **'Teacher panel'**
  String get teacher_panel_label;

  /// No description provided for @teacher_role.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get teacher_role;

  /// No description provided for @val_email_required.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get val_email_required;

  /// No description provided for @val_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get val_email_invalid;

  /// No description provided for @val_password_required.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get val_password_required;

  /// No description provided for @error_unknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get error_unknown;

  /// No description provided for @search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search students, groups…'**
  String get search_hint;

  /// No description provided for @menu_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu_tooltip;

  /// No description provided for @notif_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notif_tooltip;

  /// No description provided for @user_profile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get user_profile;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @register_title.
  ///
  /// In en, this message translates to:
  /// **'Teacher registration'**
  String get register_title;

  /// No description provided for @register_step1_title.
  ///
  /// In en, this message translates to:
  /// **'Step 1 — Personal information'**
  String get register_step1_title;

  /// No description provided for @register_step2_title.
  ///
  /// In en, this message translates to:
  /// **'Step 2 — Contact'**
  String get register_step2_title;

  /// No description provided for @register_step3_title.
  ///
  /// In en, this message translates to:
  /// **'Step 3 — Security'**
  String get register_step3_title;

  /// No description provided for @register_photo_hint.
  ///
  /// In en, this message translates to:
  /// **'Upload a photo (required)'**
  String get register_photo_hint;

  /// No description provided for @register_civility.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get register_civility;

  /// No description provided for @register_civility_mr.
  ///
  /// In en, this message translates to:
  /// **'Mr.'**
  String get register_civility_mr;

  /// No description provided for @register_civility_mrs.
  ///
  /// In en, this message translates to:
  /// **'Mrs.'**
  String get register_civility_mrs;

  /// No description provided for @register_first_name.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get register_first_name;

  /// No description provided for @register_last_name.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get register_last_name;

  /// No description provided for @register_level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get register_level;

  /// No description provided for @register_subject.
  ///
  /// In en, this message translates to:
  /// **'Subject taught'**
  String get register_subject;

  /// No description provided for @register_address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get register_address;

  /// No description provided for @register_city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get register_city;

  /// No description provided for @register_phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get register_phone;

  /// No description provided for @register_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get register_password;

  /// No description provided for @register_password_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get register_password_confirm;

  /// No description provided for @register_terms.
  ///
  /// In en, this message translates to:
  /// **'I accept the terms of use'**
  String get register_terms;

  /// No description provided for @register_btn_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get register_btn_next;

  /// No description provided for @register_btn_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get register_btn_back;

  /// No description provided for @register_btn_submit.
  ///
  /// In en, this message translates to:
  /// **'Create my account'**
  String get register_btn_submit;

  /// No description provided for @register_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get register_dialog_title;

  /// No description provided for @register_dialog_body.
  ///
  /// In en, this message translates to:
  /// **'Your account was created successfully. You can sign in now.'**
  String get register_dialog_body;

  /// No description provided for @register_dialog_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get register_dialog_ok;

  /// No description provided for @register_error_terms.
  ///
  /// In en, this message translates to:
  /// **'Please accept the terms'**
  String get register_error_terms;

  /// No description provided for @register_error_password.
  ///
  /// In en, this message translates to:
  /// **'Invalid password or confirmation mismatch'**
  String get register_error_password;

  /// No description provided for @register_error_fill_step.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all required fields'**
  String get register_error_fill_step;

  /// No description provided for @register_error_photo.
  ///
  /// In en, this message translates to:
  /// **'Photo is required'**
  String get register_error_photo;

  /// No description provided for @val_first_name_required.
  ///
  /// In en, this message translates to:
  /// **'First name is required'**
  String get val_first_name_required;

  /// No description provided for @val_last_name_required.
  ///
  /// In en, this message translates to:
  /// **'Last name is required'**
  String get val_last_name_required;

  /// No description provided for @val_level_required.
  ///
  /// In en, this message translates to:
  /// **'Level is required'**
  String get val_level_required;

  /// No description provided for @val_subject_required.
  ///
  /// In en, this message translates to:
  /// **'Subject is required'**
  String get val_subject_required;

  /// No description provided for @val_address_required.
  ///
  /// In en, this message translates to:
  /// **'Address is required'**
  String get val_address_required;

  /// No description provided for @val_city_required.
  ///
  /// In en, this message translates to:
  /// **'City is required'**
  String get val_city_required;

  /// No description provided for @val_phone_required.
  ///
  /// In en, this message translates to:
  /// **'Phone is required'**
  String get val_phone_required;

  /// No description provided for @fullscreen_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreen_tooltip;

  /// No description provided for @exit_fullscreen_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get exit_fullscreen_tooltip;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
