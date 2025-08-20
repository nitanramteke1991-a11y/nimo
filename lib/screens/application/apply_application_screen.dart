import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/screens/application/add_documents.dart';
import 'package:nimo/screens/pdf/my_pdf_viewer.dart';
import 'package:nimo/screens/schemes/scheme_details_screen.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';

class ApplyApplicationScreen extends StatefulWidget {
  const ApplyApplicationScreen(
      {required this.banner,
      required this.isApplyScreen,
      this.service,
      this.fromData,
      super.key});
  final BannerModel banner;
  final ServiceModel? service;
  final bool isApplyScreen;
  final List? fromData;

  @override
  State<ApplyApplicationScreen> createState() => _ApplyApplicationScreenState();
}

class _ApplyApplicationScreenState extends State<ApplyApplicationScreen> {
  ServiceModel? service;
  bool loading = false;
  bool uploadLoading = false;
  bool isPDf = false;
  List<UploadedDocs> uploadedDocList = [];
  Future<void> fetchService() async {
    setState(() {
      loading = true;
    });
    if (widget.service == null) {
      try {
        await Provider.of<Services>(context, listen: false)
            .fetchServiceById(widget.banner.links!.id![0])
            .then((value) {
          debugPrint('service name : ${value.name}');
          if (value.isPDf ?? false) {}

          setState(() {
            service = value;
            loading = false;
          });
        });
      } catch (e) {
        debugPrint(
            "error found at fetchService() / apply_application_screen.dart\nerror : $e");
        mySnackBar(context, "Somthing went wrong !");
        setState(() {
          loading = false;
        });
      }
    } else {
      setState(() {
        service = widget.service;
        loading = false;
      });
    }
  }

  Future<String> getImageLink(applicationId, File takemImage) async {
    String imageUrl = '';

    final ref =
        FirebaseStorage.instance.ref().child('application').child('images');

    await ref.child("$applicationId.jpg").putFile(takemImage);
    final imageurl = await ref.child("$applicationId.jpg").getDownloadURL();
    setState(() {
      imageUrl = imageurl;
    });
    debugPrint(imageUrl);
    return imageurl;
  }

  Future<void> getDocsImageLink(applicationId) async {
    for (var item in uploadedDocList) {
      if (item.docs!.front != null) {
        await getImageLink("$applicationId-${item.name}-front",
                File(item.docs!.front!.url!))
            .then((value) {
          setState(() {
            item.docs!.front!.url = value;
          });
        });
      }
      if (item.docs!.back != null) {
        await getImageLink(
                "$applicationId-${item.name}-back", File(item.docs!.back!.url!))
            .then((value) {
          setState(() {
            item.docs!.back!.url = value;
          });
        });
      }
    }
  }

  bool canApply() {
    int totalDocs = 0;
    int requireDocs = 0;
    if (service == null) {
      return false;
    }

    for (var item in service!.requiredDocs!) {
      if (item.mandatory!.front!) {
        requireDocs++;
      }
      if (item.mandatory!.back!) {
        requireDocs++;
      }
    }
    debugPrint("$requireDocs Document Required");
    for (var item in uploadedDocList) {
      if (item.docs!.front != null) {
        totalDocs++;
      }
      if (item.docs!.back != null) {
        totalDocs++;
      }
    }
    debugPrint("$totalDocs total Document ");
    return totalDocs == requireDocs;
  }

  Future<void> uploadApplication(applicationId) async {
    final user =
        Provider.of<UserProv>(context, listen: false).currentUserDetails;
    String source = Platform.isAndroid ? 'android' : 'ios';
    ApplicationModal application = ApplicationModal(
      id: applicationId,
      status: 'pending',
      formData: widget.fromData,
      createdBy: CreatedBy(
        id: user.id,
        name: user.name,
        phoneNo: user.phoneNo,
      ),
      createdAt: DateTime.now(),
      service: [
        Service(
            id: service!.id,
            name: service!.name,
            price: service!.price,
            discountedPrice: service!.discountedPrice),
      ],
      uploadedDocs: uploadedDocList,
      metaData: {'source': source},
      statusSummary: StatusSummary(
        docs: {'status': true, 'at': DateTime.now()},
        approved: {
          'status': false,
        },
        assigned: {
          'status': false,
        },
      ),
    );

    await Provider.of<Applications>(context, listen: false)
        .uploadService(application);
  }

  Future<void> onSave() async {
    setState(() {
      uploadLoading = true;
    });
    var applicationId =
        FirebaseFirestore.instance.collection('applications').doc().id;
    try {
      await getDocsImageLink(applicationId).then((value) async {
        await uploadApplication(applicationId).then((value) {
          debugPrint('service upload successfully !');
          showMyDialoge(
              context: context,
              content:
                  Text(AppLocalizations.of(context)!.applocationUploadSuccess),
              no: "",
              yes: AppLocalizations.of(context)!.okay,
              onYes: () {
                Navigator.pop(context);
                Navigator.pop(context);
                Navigator.pop(context);
              });
          setState(() {
            uploadLoading = false;
          });
        });
      });
    } catch (e) {
      debugPrint(
          'error found at uloadApplication() / apply_application_screen.dart \nerror : $e');
      mySnackBar(context, AppLocalizations.of(context)!.somthingWentWrong);
      setState(() {
        uploadLoading = false;
      });
    }
  }

  void openImage(imagelink) {
    var size = MediaQuery.of(context).size;
    Navigator.push(
        context,
        CupertinoPageRoute(
            builder: (ctx) => Scaffold(
                  appBar: PreferredSize(
                    preferredSize: const Size.fromHeight(50),
                    child: myAppBar(context: context, title: " "),
                  ),
                  body: SizedBox(
                      height: size.height,
                      width: size.width,
                      child: showImage(fit: BoxFit.contain, imagelink)),
                )));
  }

  Widget showPDf(pdflink) {
    if (pdflink!.contains('.pdf')) {
      return MyPdf(url: pdflink!);
    } else {
      return ImageViewer(image: pdflink);
    }
  }

  @override
  void initState() {
    fetchService();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    if (service?.isPDf ?? false) {
      return showPDf(service?.pdflink);
    }
    if (widget.isApplyScreen) {
      return Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(context: context, title: " "),
        ),
        body: loading
            ? Container(
                height: 200,
                alignment: Alignment.center,
                child: const CircularProgressIndicator())
            : Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10.0),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // if (widget.isApplyScreen)
                      //   MyboldText(
                      //       text: AppLocalizations.of(context)!.aboutService),
                      // if (widget.isApplyScreen)
                      //   const SizedBox(
                      //     height: 5,
                      //   ),
                      // if (widget.isApplyScreen)
                      // // SchemeDetailsScreen(categoryName: "", service: service!),
                      //   SchemeCard(
                      //       service: service!,
                      //       categoryName: widget.banner.subtitle!),
                      MyboldText(
                          text: AppLocalizations.of(context)!.yourDocument),
                      const SizedBox(
                        height: 10,
                      ),
                      Container(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: myPrimaryColor),
                        padding: const EdgeInsets.all(27),
                        child: Row(
                          children: [
                            myIconButton(
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      CupertinoPageRoute(
                                          builder: (ctx) => AddDocumentsScreen(
                                                initialDocsList:
                                                    uploadedDocList,
                                                documnets:
                                                    service!.requiredDocs!,
                                                getDocsList: (docs) {
                                                  setState(() {
                                                    uploadedDocList = docs;
                                                  });
                                                },
                                              )));
                                },
                                size: 80,
                                radiuspre: 10,
                                borderColor: myWhite,
                                icon: myIconButton(
                                  onTap: null,
                                  radiuspre: 10,
                                  size: 60,
                                  color: myWhite,
                                  icon: Icon(
                                    canApply() ? Icons.check : Icons.add,
                                    size: 40,
                                    color: myPrimaryColor,
                                  ),
                                )),
                            const SizedBox(
                              width: 30,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  MyboldText(
                                    text: AppLocalizations.of(context)!
                                        .uploadaDoc,
                                    color: myWhite,
                                    size: 17,
                                  ),
                                  const SizedBox(
                                    height: 6,
                                  ),
                                  Text(
                                    AppLocalizations.of(context)!
                                        .canUploadDocBy,
                                    style: TextStyle(
                                        color: myWhite.withOpacity(0.6),
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      Wrap(
                        children: uploadedDocList.map((e) {
                          return Row(
                            children: [
                              if (e.docs!.front != null)
                                Container(
                                  height: size.width * 0.6,
                                  width: size.width * 0.4,
                                  margin: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: myGrey.withOpacity(0.8))),
                                  child: GestureDetector(
                                    onTap: () {
                                      openImage(e.docs!.front!.url!
                                                  .contains('http') ||
                                              e.docs!.front!.url!
                                                      .contains('https') &&
                                                  e.docs!.front!.url!
                                                      .contains('://')
                                          ? e.docs!.front!.url!
                                          : File(e.docs!.front!.url!));
                                    },
                                    child: showImage(
                                        e.docs!.front!.url!.contains('http') ||
                                                e.docs!.front!.url!
                                                        .contains('https') &&
                                                    e.docs!.front!.url!
                                                        .contains('://')
                                            ? e.docs!.front!.url!
                                            : File(e.docs!.front!.url!)),
                                  ),
                                ),
                              if (e.docs!.back != null)
                                Container(
                                  height: size.width * 0.6,
                                  width: size.width * 0.4,
                                  margin: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: myGrey.withOpacity(0.8))),
                                  child: GestureDetector(
                                    onTap: () {
                                      openImage(
                                          e.docs!.back!.url!.contains('http') ||
                                                  e.docs!.back!.url!
                                                          .contains('https') &&
                                                      e.docs!.back!.url!
                                                          .contains('://')
                                              ? e.docs!.back!.url!
                                              : File(e.docs!.back!.url!));
                                    },
                                    child: showImage(
                                        e.docs!.back!.url!.contains('http') ||
                                                e.docs!.back!.url!
                                                        .contains('https') &&
                                                    e.docs!.back!.url!
                                                        .contains('://')
                                            ? e.docs!.back!.url!
                                            : File(e.docs!.back!.url!)),
                                  ),
                                ),
                            ],
                          );
                        }).toList(),
                      ),
                      // SubmitButton(
                      //     onTap: () async {
                      //       // for (var item in uploadedDocList) {
                      //       //   debugPrint("Document Name : ${item.name}");
                      //       //   if (item.docs!.front != null) {
                      //       //     debugPrint(
                      //       //         "Front Image : ${item.docs!.front!.url!.toString()}");
                      //       //   }

                      //       //   if (item.docs!.back != null) {
                      //       //     debugPrint(
                      //       //         "Back Image  : ${item.docs!.back!.url!.toString()}");
                      //       //   }
                      //       // }
                      //       // String docId = FirebaseFirestore.instance
                      //       //     .collection('applications')
                      //       //     .doc()
                      //       //     .id;
                      //       // debugPrint("'$docId'");
                      //     },
                      //     lable: 'check urls'),
                    ],
                  ),
                ),
              ),
        bottomNavigationBar: SubmitButton(
            loading: uploadLoading,
            isAtBottom: true,
            tapable: canApply(),
            onTap: () async {
              await onSave();
            },
            lable: AppLocalizations.of(context)!.uploadDocs),
      );
    }
    return loading
        ? Container(
            height: 200,
            alignment: Alignment.center,
            child: const CircularProgressIndicator())
        : SchemeDetailsScreen(
            service: service!,
            categoryName: widget.banner.subtitle!,
            banner: widget.banner,
          );
  }
}
