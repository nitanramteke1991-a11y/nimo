import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/about/about_us_screen.dart';
import 'package:nimo/screens/feedback/feedback_screen.dart';
import 'package:nimo/screens/plansScreen/plan_screen.dart';
import 'package:nimo/screens/policies/about_us_screen.dart';
import 'package:nimo/screens/application/all_applications_sreen.dart';
import 'package:nimo/screens/help/help_center_screen.dart';
import 'package:nimo/screens/refer/refer_and_earn.dart';
import 'package:nimo/screens/splashscreen/splash_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/screens/wallet/walletScreen.dart';
import 'package:provider/provider.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  fetchUserData() async {
    // // final authprov = Provider.of<Auth>(context, listen: false);
    // if (authprov.isLogin) {
    //   await authprov.getuserDetails();
    // }
  }

  void logoutUser(BuildContext context) {
    final authprov = Provider.of<UserAuth>(context, listen: false);
    showMyDialoge(
        onYes: () async {
          await authprov.logOutUser().then((value) {
            loadingSnacbar(context);
            Future.delayed(const Duration(seconds: 3), () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                  context,
                  CupertinoPageRoute(
                      builder: (ctx) => const MySplashScreen(
                            screenTime: 10,
                          )),
                  (route) => false);
            });
          });
        },
        context: context,
        content: Text(
          'Do you really want to logout ?',
          style: textstyle15,
        ));
  }

  @override
  void initState() {
    fetchUserData();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: myWhite,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.menu,
            leading: false,
            appBarColor: myPrimaryColor,
            titlecolor: myWhite),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(children: [
            const SizedBox(
              height: 7,
            ),
            // profileListTile(
            //     title: AppLocalizations.of(context)!
            //         .myDash(AppLocalizations.of(context)!.profile),
            //     onTap: () async {}),
            profileListTile(
                title: AppLocalizations.of(context)!.myApplications,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => const AllApplicationsScreen()));
                }),

            // profileListTile(title: 'Payment Integration'),
            profileListTile(
                title: AppLocalizations.of(context)!.aboutus,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => const AboutUSScreen()));
                }),

            profileListTile(
                title: AppLocalizations.of(context)!.addReview,
                onTap: () {
                  // launchUrl(Uri.parse('tel:${storeData['phoneNo']}'));
                  showModalBottomSheet(
                    context: context,
                    builder: (context) {
                      return FeedBackScreen();
                    },
                  );
                }),

            profileListTile(
                title: AppLocalizations.of(context)!.helpsupport,
                onTap: () {
                  Navigator.push(context,
                      CupertinoPageRoute(builder: (ctx) => const HelpCenter()));
                }),

            profileListTile(
                title: AppLocalizations.of(context)!.plans,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => const PlanDetailsScreen()));
                }),
            profileListTile(
                title: AppLocalizations.of(context)!.referAndEarn,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                        
                          builder: (ctx) => const ReferAndEarnScreen()));
                }),
            profileListTile(
                title: AppLocalizations.of(context)!.wallet,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => const WalletScreen()));
                }),
            // profileListTile(title: AppLocalizations.of(context)!.settings),
            // profileListTile(
            //     title: AppLocalizations.of(context)!.appStatus,
            //     onTap: () {
            //       Navigator.push(
            //           context,
            //           CupertinoPageRoute(
            //               builder: (ctx) => const ApplicationStatusScreen()));
            //     }),
            profileListTile(
                title: AppLocalizations.of(context)!.termsandCondition,
                onTap: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (context) => termsAndCondtionScreen()));
                }),
            Consumer<UserAuth>(builder: (ctx, auth, _) {
              return profileListTile(
                  title: AppLocalizations.of(context)!.deleteAccount,
                  onTap: () async {
                    await auth.deletUser(context);
                  });
            }),

            Consumer<LocalProvider>(
              builder: (context, local, child) {
                return profileListTile(
                    onTap: () {
                      logoutUser(context);
                    },
                    title: AppLocalizations.of(context)!.logout,
                    value: local.appVersion ?? '1.0.0',
                    titlecolor: myWhite,
                    color: Colors.pink,
                    showRightArrow: false);
              },
            )
          ]),
        ),
      ),
    );
  }
}

Widget profileListTile(
    {title,
    onTap,
    color = myPrimaryColor,
    showRightArrow = true,
    titlecolor = myBlack,
    String? value}) {
  return InkWell(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: color == myPrimaryColor
              ? myPrimaryColor.withOpacity(0.1)
              : myPrimaryColor,
          borderRadius: BorderRadius.circular(5)),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(color: titlecolor),
          ),
          const Spacer(),
          if (value != null)
            Text(
              "Version $value",
              style: TextStyle(color: titlecolor),
            ),
        ],
      ),
    ),
  );
}
