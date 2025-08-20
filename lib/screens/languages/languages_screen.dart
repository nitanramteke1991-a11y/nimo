import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:nimo/constant/constants.dart';
import 'package:nimo/dummydata.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/login/login_screen.dart';
import 'package:nimo/screens/splashscreen/splash_screen.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';
import 'package:translator/translator.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class ChooseLanguageScreen extends StatefulWidget {
  const ChooseLanguageScreen({this.asBottomSheet = false, super.key});
  final bool asBottomSheet;

  @override
  State<ChooseLanguageScreen> createState() => _ChooseLanguageScreenState();
}

class _ChooseLanguageScreenState extends State<ChooseLanguageScreen> {
  GoogleTranslator translator = GoogleTranslator();

  Map selectedlanguage = dummyLang[1];

  @override
  void initState() {
    final loc = Provider.of<LocalProvider>(context, listen: false);

    selectedlanguage = dummyLang
        .firstWhere((element) => element['code'] == loc.locale.languageCode);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final loc = Provider.of<LocalProvider>(context);
    var size = MediaQuery.of(context).size;

    return Container(
      decoration: bottomSheetDecoration,
      height: size.height * 0.75,
      child: Column(
        children: [
          if (widget.asBottomSheet)
            BottomSheetHeader(label: AppLocalizations.of(context)!.language),
          Expanded(
            child: Scaffold(
              backgroundColor: widget.asBottomSheet ? myTranspsarent : myWhite,
              appBar: !widget.asBottomSheet
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(60),
                      child: AppLogo(
                        height: 40,
                      ))
                  : null,
              body: CustomScrollView(slivers: [
                SliverList(
                    delegate: SliverChildListDelegate([
                  const SizedBox(
                    height: 10,
                  ),
                  if (!widget.asBottomSheet)
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: MyboldText(
                          text: AppLocalizations.of(context)!.language,
                          size: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: dummyLang.length,
                      itemBuilder: (ctx, index) {
                        bool isSelected = selectedlanguage == dummyLang[index];
                        return Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: myListTileTwo(
                              onTap: () {
                                setState(() {
                                  selectedlanguage = dummyLang[index];
                                });
                              },
                              borderColor: isSelected ? myPrimaryColor : myGrey,
                              borderradius: 12,
                              title: dummyLang[index]['style'],
                              titleStyle: textstyle18,
                              subtitle: Text(
                                dummyLang[index]['name'],
                                style: textstyle15,
                              ),
                              // leadingHeight: 20,
                              leadingColor: myTranspsarent,
                              leadingchild: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  isSelected
                                      ? const Icon(
                                          CupertinoIcons
                                              .largecircle_fill_circle,
                                          color: myPrimaryColor,
                                        )
                                      : const Icon(CupertinoIcons.circle),
                                ],
                              ),
                              trailing: Image.asset(dummyLang[index]['icon'])),
                        );
                      }),
                  const SizedBox(
                    height: 100,
                  )
                ]))
              ]),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerFloat,
              floatingActionButton: FloatingActionButton.extended(
                  backgroundColor: myPrimaryColor,
                  onPressed: null,
                  label: SubmitButton(
                      color: myTranspsarent,
                      width: 250,
                      onTap: () {
                        loc.setLocal(Locale(selectedlanguage['code']));

                        if (!widget.asBottomSheet) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (ctx) => const MySplashScreen(
                                        screenTime: 0,
                                      )));
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      lable: widget.asBottomSheet
                          ? "Select language"
                          : "Continue")),
            ),
          ),
        ],
      ),
    );
  }
}
