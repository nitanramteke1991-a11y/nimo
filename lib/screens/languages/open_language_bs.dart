import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/languages/languages_screen.dart';

void openLanguageSheet(context) {
  showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: myTranspsarent,
      context: context,
      builder: (ctx) => const ChooseLanguageScreen(
            asBottomSheet: true,
          ));
}
