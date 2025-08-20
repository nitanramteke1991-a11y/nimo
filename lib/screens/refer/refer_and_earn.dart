import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter/src/widgets/placeholder.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';
// import 'package:share/share.dart';

class ReferAndEarnScreen extends StatefulWidget {
  const ReferAndEarnScreen({super.key});

  @override
  State<ReferAndEarnScreen> createState() => _ReferAndEarnScreenState();
}

class _ReferAndEarnScreenState extends State<ReferAndEarnScreen> {
  void checkData() async {
    final userProv = Provider.of<UserProv>(context, listen: false);
    if (userProv.currentUserDetails == null) {
      await userProv.getuserDetails();
    }
  }

  @override
  void initState() {
    checkData();

    super.initState();
  }

  void copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    // var exRateProvider = Provider.of<CurrencyProvider>(context);
    final userProv = Provider.of<UserProv>(context);
    return SafeArea(
        child: Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(
              context: context,
              title: AppLocalizations.of(context)!.referAndEarn)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset('assets/images/refer-friends.png'),
            const SizedBox(height: 20),
            userProv.currentUserDetails.phoneNo!.isEmpty
                ? const SizedBox(
                    width: double.infinity,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: myPrimaryColor,
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 5, horizontal: 10),
                          decoration: BoxDecoration(
                              color: myPrimaryColor,
                              borderRadius: BorderRadius.circular(5)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                  child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppLocalizations.of(context)!
                                        .shareInviteLink,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    userProv.currentUserDetails.referralCode
                                        .toString(),
                                    style: const TextStyle(
                                      color: Color.fromARGB(255, 52, 201, 109),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(
                                    height: 10,
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          onTap: () async {
                                            if (userProv.currentUserDetails
                                                    .referralLink !=
                                                null) {
                                              await Share.share(
                                                      "Hey! Join this NIMO app using my referral code: ${userProv.currentUserDetails.referralCode!}.\nClick here to sign up: ${userProv.currentUserDetails.referralLink}")
                                                  .then((value) {});
                                            } else {
                                              mySnackBar(
                                                  context,
                                                  AppLocalizations.of(context)!
                                                      .linkNOtFound);
                                            }
                                          },
                                          //https://nimo.page.link/jyX9AUpizGjX52Qz8
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                                color: const Color.fromARGB(
                                                    255, 11, 35, 80),
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.share_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  AppLocalizations.of(context)!
                                                      .tapToShare,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold),
                                                )
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () {
                                            if (userProv.currentUserDetails
                                                    .referralCode !=
                                                null) {
                                              copyToClipboard(
                                                  "Hey! Join this amazing app using my referral code: ${userProv.currentUserDetails.referralCode!}.\nClick here to sign up: ${userProv.currentUserDetails.referralLink}");
                                              mySnackBar(
                                                  context,
                                                  AppLocalizations.of(context)!
                                                      .linkCopied);
                                            } else {
                                              mySnackBar(
                                                  context,
                                                  AppLocalizations.of(context)!
                                                      .linkNOtFound);
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                                color: const Color.fromARGB(
                                                    255, 11, 35, 80),
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.copy_outlined,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  AppLocalizations.of(context)!
                                                      .tapToCopy,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold),
                                                )
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              )),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        // Consumer<UserAuth>(
                        //   builder: (context, value, child) {
                        //     return Text(
                        //         'referel id : ${value.refereelId.toString()}');
                        //   },
                        // ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 10),
                          decoration: BoxDecoration(
                              border: Border.all(
                                color: myPrimaryColor,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(5)),
                          child: Text(
                            AppLocalizations.of(context)!.referMsg,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: myPrimaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        )
                      ],
                    ),
                  )
          ],
        ),
      ),
    ));
  }
}
