import 'package:flutter/material.dart';
import 'package:nimo/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalProvider extends ChangeNotifier {
  String? appVersion;

  Locale _locale = const Locale('en');

  Locale get locale {
    return _locale;
  }

  void setLocal(Locale localee) async {
    final prefs = await SharedPreferences.getInstance();
    if (!L10n.all.contains(localee)) return;
    await prefs.setString('lang', localee.languageCode);
    _locale = localee;
    notifyListeners();
  }

  void clareLocale(localee) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('lang');

    _locale = const Locale('en');
    notifyListeners();
  }

  void updateVersion(String version){
    appVersion = version;
    notifyListeners();
  }
}
