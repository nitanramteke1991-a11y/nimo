import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:nimo/constant/constants.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/providers/category_provider.dart';

import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:nimo/screens/schemes/inside_schemes.dart';

class MySchemesScreen extends StatefulWidget {
  const MySchemesScreen({super.key});

  @override
  State<MySchemesScreen> createState() => _MySchemesScreenState();
}

class _MySchemesScreenState extends State<MySchemesScreen> {
  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    List myTabs = [
      AppLocalizations.of(context)!.categories,
      AppLocalizations.of(context)!.stateUT,
      AppLocalizations.of(context)!.centralMinis
    ];
    String selectedTab = myTabs[selectedIndex];
    return Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(
              context: context,
              title: AppLocalizations.of(context)!.myschemes,
              trailing: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: langButton(onTap: () {
                    openLanguageSheet(context);
                  })))),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: CustomScrollView(slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: myPrimaryColor.withOpacity(0.1),
              ),
              child: const TextField(
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: Icon(CupertinoIcons.search))),
            ),
            const SizedBox(
              height: 25,
            ),
            DefaultTabController(
                length: 3,
                child: TabBar(
                  indicatorColor: myTranspsarent,
                  labelPadding: EdgeInsets.zero,
                  onTap: (index) {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  tabs: myTabs.map((tab) {
                    return Container(
                      height: 60,
                      alignment: Alignment.center,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                          color: selectedTab == tab
                              ? myPrimaryColor.withOpacity(0.1)
                              : myWhite,
                          borderRadius: BorderRadius.circular(5),
                          boxShadow: [
                            BoxShadow(
                                color: myGrey.withOpacity(0.2),
                                blurRadius: 10,
                                spreadRadius: 1)
                          ]),
                      child: Text(
                        tab,
                        textAlign: TextAlign.center,
                        style: textstyle15,
                      ),
                    );
                  }).toList(),
                )),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 8,
              itemBuilder: (ctx, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                          context,
                          CupertinoPageRoute(
                              builder: (ctx) => InsideSchemesScreen(
                                    category: CategoriesModel(),
                                  )));
                    },
                    child: myListTileTwo(
                        borderradius: 9,
                        tileColor: selectedIndex == 1
                            ? myPrimaryColor.withOpacity(0.1)
                            : myTranspsarent,
                        nullHeight: true,
                        title: 'Agriculture, Rural & Environment',
                        subtitle: const Text(
                          '44 Schemes',
                          style: TextStyle(
                              color: Colors.green, fontWeight: FontWeight.w600),
                        ),
                        leadingColor: myTranspsarent,
                        leadingHeight: 80,
                        leadingWidth: 100,
                        leadingchild: Container(
                          height: 80,
                          width: 100,
                          decoration: BoxDecoration(
                            color: selectedIndex == 1 ? null : myWhite,
                            borderRadius: BorderRadius.circular(5),
                            boxShadow: [
                              if (selectedIndex != 1)
                                BoxShadow(
                                    color: myGrey.withOpacity(0.2),
                                    blurRadius: 10,
                                    spreadRadius: 1),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Image.asset('assets/icons/are.png'),
                            ),
                          ),
                        )),
                  ),
                );
              },
            )
          ]))
        ]),
      ),
    );
  }
}
