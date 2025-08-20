import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/botton_nav_bar.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/screens/application/peogress_timeline.dart';
import 'package:nimo/screens/payment/payment_screen.dart';
import 'package:nimo/screens/pdf/my_pdf_viewer.dart';
import 'package:nimo/screens/schemes/scheme_details_screen.dart';
import 'package:nimo/widgets/loading_button.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

class ApplicationStatusScreen extends StatefulWidget {
  const ApplicationStatusScreen({required this.application, super.key});
  final ApplicationModal application;

  @override
  State<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> {
  int selectedIndex = 2;
  ServiceModel? thisService;
  bool havePaid = false;
  bool success = false;
  bool loading = false;
  Future<void> fetchService() async {
    await Provider.of<Services>(context, listen: false)
        .fetchServiceByIds([widget.application.service![0].id!]).then((value) {
      log("message");
      setState(() {
        thisService = value[0];
        havePaid = widget.application.status == "completed";
      });
    });
  }

  void onDownloadNow() async {
    setState(() {
      loading = true;
      success = false;
    });

    try {
      for (var item in widget.application.response!) {
        final url = item['url'];
        final name = item['name'];

        // Check the file type (e.g., PDF or Image)
        if (url.contains('.pdf')) {
          // Handle PDF download
          await downloadPDF(url: url);
        } else {
          // Handle Image download
          await downloadAndSaveImage(url, context);
        }
      }

      setState(() {
        success = true;
      });
      debugPrint('All files downloaded successfully');
    } catch (e) {
      debugPrint('Error during download: $e');
      setState(() {
        success = false;
      });
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> downloadPDF({required String url}) async {
    // if (await canLaunchUrl(Uri.parse(url))) {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> downloadAndSaveImage(String imageUrl, context) async {
    final response = await http.get(Uri.parse(imageUrl));

    if (response.statusCode == 200) {
      // Get the image data as bytes
      Uint8List bytes = response.bodyBytes;
      String downloadsDirectory =
          (await Directory('/storage/emulated/0/Download').create()).path;
      // Specify the file path where you want to save the image
      File file = await File('${downloadsDirectory}/' +
          DateTime.now().millisecondsSinceEpoch.toString() +
          '.png');
      print(file.path);
      // Write the decoded data to the file.
      try {
        mySnackBar(
            context, '${AppLocalizations.of(context)!.startDownload}...');
        file.writeAsBytes(bytes).then((value) {
          mySnackBar(
              context, '${AppLocalizations.of(context)!.downloadComplete}...');
        });
      } catch (e) {
        mySnackBar(context, '${AppLocalizations.of(context)!.downloadFail}...');

        print(e);
      }
      // String imagePath = downloadsDirectory;

      // Create a File object and write the image bytes to it
      // File imageFile = File(imagePath);
      // await imageFile.writeAsBytes(bytes);
    } else {
      throw Exception('Failed to download image');
    }
  }

  void getStatus() {
    bool docs = widget.application.statusSummary!.docs!['status'];
    bool assigned = widget.application.statusSummary!.assigned!['status'];
    bool approved = widget.application.statusSummary!.approved!['status'];
    debugPrint('docs : $docs\nassigned : $assigned\napproved : $approved');
    if (docs && assigned && approved) {
      debugPrint('all true');
      setState(() {
        selectedIndex = 2;
      });
    } else if (docs && assigned) {
      debugPrint('two true');
      setState(() {
        selectedIndex = 1;
      });
    } else if (docs) {
      debugPrint('one true');
      setState(() {
        selectedIndex = 0;
      });
    }
  }

  Future<void> initData() async {
    setState(() {
      loading = true;
    });

    await fetchService();
    getStatus();
  }

  @override
  void initState() {
    initData().then((value) {
      log("message me Id => => => ${widget.application.id}");
      loading = false;
    });

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final List dataList = [
      {
        'name': AppLocalizations.of(context)!.uploadedDoc,
        'time': widget.application.statusSummary!.docs!['at']
      },
      {
        'name': AppLocalizations.of(context)!.assignedtoManager,
        'time': widget.application.statusSummary!.assigned!['at']
      },
      {
        'name': AppLocalizations.of(context)!.approvedbyManager,
        'time': widget.application.statusSummary!.approved!['at']
      },
    ];

    var size = MediaQuery.of(context).size;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.appStatus,
            centerTitle: true),
      ),
      body: loading
          ? Container(
              height: 250,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(
                    height: 15,
                  ),
                  if (havePaid)
                    ...widget.application.response!.map((e) {
                      return GestureDetector(
                        onTap: () {
                          if (e['url'].contains('.pdf')) {
                            Navigator.push(
                                context,
                                CupertinoPageRoute(
                                  builder: (context) => MyPdf(url: e['url']),
                                ));
                          } else {
                            Navigator.push(
                                context,
                                CupertinoPageRoute(
                                  builder: (context) =>
                                      ImageViewer(image: e['url']),
                                ));
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              vertical: 7, horizontal: 10),
                          decoration: BoxDecoration(
                              color: const Color(0xffD100DD).withOpacity(0.2),
                              border: Border.all(color: myTranspsarent),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                    color: myGrey.withOpacity(0.2),
                                    blurRadius: 20,
                                    spreadRadius: 7)
                              ]),
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 15, horizontal: 10),
                                child: Text(e['name']),
                              ),
                              const Spacer(),
                              Container(
                                height: 25,
                                width: 40,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                    color: myPrimaryColor,
                                    borderRadius: BorderRadius.horizontal(
                                        left: Radius.circular(13))),
                                child: const Icon(
                                  Icons.arrow_right_alt_outlined,
                                  color: myWhite,
                                ),
                              )
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: SchemeCard(
                      showViewMore: false,
                      service: thisService!,
                      categoryName:
                          AppLocalizations.of(context)!.serviceYouApplied,
                    ),
                  ),
                  Container(
                    height: 500,
                    padding: const EdgeInsets.only(left: 15, right: 15),
                    child: SessionsTimeline(
                      dataList: dataList,
                      selectedIndex: selectedIndex,
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: selectedIndex != 2
          ? null
          : FloatingActionButton.extended(
              extendedPadding: EdgeInsets.zero,
              backgroundColor: myTranspsarent,
              onPressed: null,
              label: havePaid
                  ? MyLoadingButton(
                      onTap: () {
                        if (!success) {
                          onDownloadNow();
                        } else {
                          Navigator.pushAndRemoveUntil(
                            context,
                            CupertinoDialogRoute(
                              builder: (ctx) => const BottomNavBar(),
                              context: context,
                            ),
                            (route) => false,
                          );
                        }
                      },
                      loading: loading,
                      success: success,
                      label: 'Download Now',
                      successLable: 'Downloaded',
                      borderRadius: BorderRadius.circular(100),
                      width: size.width * 0.8,
                      buttonColor: myPrimaryColor,
                    )
                  : Column(
                      children: [
                        FutureBuilder<double?>(
                          future: getReferralAmount(
                              FirebaseAuth.instance.currentUser!.uid),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const Text(
                                  'Error fetching referral amount.');
                            } else if (snapshot.hasData &&
                                snapshot.data != null &&
                                snapshot.data! > 0) {
                              return Text(
                                  'Refer Amount Applied: ₹${snapshot.data}');
                            } else {
                              return const Text('No referral amount applied.');
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        SubmitButton(
                          onTap: () async {
                            final id = FirebaseAuth.instance.currentUser!.uid;
                            final referAmount = await getReferralAmount(id);
                            log("message => => $referAmount");

                            int amountToPay = thisService!.discountedPrice!;
                            if (referAmount != null && referAmount > 0) {
                              amountToPay = (amountToPay - referAmount)
                                  .clamp(0, amountToPay)
                                  .toInt();
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RazorpayPayment(
                                  amount: amountToPay,
                                  application: widget.application,
                                  referAmount: referAmount ?? 0.0,
                                ),
                              ),
                            );
                          },
                          lable: AppLocalizations.of(context)!.makePayment,
                          width: size.width * 0.8,
                          borderRadius: 10,
                        ),
                      ],
                    ),
            ),
    );
  }

  Future<double?> getReferralAmount(String uid) async {
    final firestore = FirebaseFirestore.instance;

    try {
      final userDoc = await firestore.collection('users').doc(uid).get();

      if (userDoc.exists) {
        final data = userDoc.data();
        final referAmount = data?['referalAmount'];

        // Log the type and value for debugging
        log("referAmount type: ${referAmount.runtimeType}, value: $referAmount");

        if (referAmount != null) {
          // Attempt to parse referAmount to double
          final parsedReferAmount = double.tryParse(referAmount.toString());
          if (parsedReferAmount != null && parsedReferAmount > 0) {
            return parsedReferAmount;
          }
        }
      }
    } catch (e, stk) {
      debugPrint('Error fetching referral amount: $e $stk');
    }

    return null;
  }
}
