import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter/src/widgets/placeholder.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_svg/svg.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/about/full_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/screens/menu/menu.dart';
import 'package:nimo/widgets/html_editor.dart';

class termsAndCondtionScreen extends StatefulWidget {
  const termsAndCondtionScreen({super.key});
  static const route = '/termsAndCondtionScreen';

  @override
  State<termsAndCondtionScreen> createState() => _termsAndCondtionScreenState();
}

class _termsAndCondtionScreenState extends State<termsAndCondtionScreen> {
  bool loading = false;
  Map data = {};

  void fetchPolicies() async {
    loadingSnacbar(context);
    await FirebaseFirestore.instance
        .collection('settings')
        .doc('about')
        .get()
        .then((value) {
      setState(() {
        data = value.data() as Map;
      });
      Navigator.pop(context);
    });
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchPolicies();
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    List keyValues = [
      {
        "title": AppLocalizations.of(context)!.privacyPolicy,
        "data": data['privacyPolicy'] ?? ''
      },
      // {"title": "Refund Policy", "data": ""},
      // {"title": "Shipping Policies", "data": ""},
      {
        "title": AppLocalizations.of(context)!.termsandCondition,
        "data": data['termsandCondition']
      },
      {"title": AppLocalizations.of(context)!.rules, "data": data['rules']}
    ];
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(45),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.termsandCondition,
            centerTitle: true),
      ),
      body: ListView(
        children: [
          const SizedBox(
            height: 10,
          ),
          // const AppLogo(
          //   width: 100,
          // ),
          const SizedBox(
            height: 10,
          ),
          // SizedBox(
          //   height: 20,
          //   child: SvgPicture.asset(
          //     'assets/icons/logo_text.svg',
          //     color: myprimaryColor,
          //   ),
          // ),
          const SizedBox(
            height: 20,
          ),
          if (loading)
            ...[1, 2, 3].map((e) {
              return Container();

              // myListTileTwo(
              //   height: 70,
              //   title: 'null/',
              //   trailing: ShimmerContainer(height: 30, width: 30),
              // );
            }).toList(),
          ...keyValues.map((e) {
            return profileListTile(
              onTap: () {
                Navigator.push(
                    context,
                    CupertinoPageRoute(
                        builder: (ctx) => Scaffold(
                              appBar: PreferredSize(
                                  preferredSize: Size.fromHeight(45),
                                  child:
                                      myAppBar(context: context, title: ' ')),
                              body: MYHtmlEditor(
                                readOnly: true,
                                initialHtmlText: e['data'],
                                getHtmlText: (htmlText) async {
                                  //  await  uploadData(context,data: htmlText, field: e['field']);
                                },
                              ),
                            )));
              },
              // showLeading: false,

              title: e['title'],
            );
          }),
        ],
      ),
    );
  }
}
