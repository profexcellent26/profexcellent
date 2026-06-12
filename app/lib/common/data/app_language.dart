import 'package:shared_preferences/shared_preferences.dart';

import '../../legacy/app/widgets/authentication_widget/country_code_widget/code_country.dart';
import '../../config/assets.dart';

class AppLanguage{
  
  late String currentLanguage;
  List<String> rtlLanguage = ['ar'];

  bool isRtl() => rtlLanguage.contains(currentLanguage.toLowerCase());

  List<CountryCode> appLanguagesData = [
    CountryCode(
      name: "Français",
      code: "FR",
      dialCode: '+33',
      flagUri: '${AppAssets.flags}${"fr".toLowerCase()}.png',
    ),

    CountryCode(
      name: "English (US)",
      code: "EN",
      dialCode: '+1',
      flagUri: '${AppAssets.flags}${"en".toLowerCase()}.png',
    ),
    
    CountryCode(
      name: "العربية",
      code: "AR",
      dialCode: '+966',
      flagUri: '${AppAssets.flags}${"sa".toLowerCase()}.png',
    ),
  ];

  Future saveLanguage(String data) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', data);
    await getLanguage();
    return true;
  }

  Future getLanguage() async {    
    SharedPreferences prefs = await SharedPreferences.getInstance();
    currentLanguage = prefs.getString('language') ?? 'fr';
    return currentLanguage;
  }

}