import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/widgets/add_image_container.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class AddDocumentsScreen extends StatefulWidget {
  const AddDocumentsScreen(
      {required this.documnets,
      required this.getDocsList,
      this.initialDocsList = const [],
      super.key});
  final List<RequiredDocs> documnets;
  final void Function(List<UploadedDocs> docs) getDocsList;
  final List<UploadedDocs> initialDocsList;

  @override
  State<AddDocumentsScreen> createState() => _AddDocumentsScreenState();
}

class _AddDocumentsScreenState extends State<AddDocumentsScreen> {
  List<UploadedDocs> uploadedDocList = [];

  @override
  void initState() {
    super.initState();
  }

  bool canApply() {
    int totalDocs = 0;
    int requireDocs = 0;
    for (var item in widget.documnets) {
      if (item.mandatory!.front!) {
        requireDocs++;
      }
      if (item.mandatory!.back!) {
        requireDocs++;
      }
    }
    debugPrint("$totalDocs Document Required");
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

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context, title: AppLocalizations.of(context)!.addDocs),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widget.documnets.map((doc) {
                return Container(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.addImage(doc.name!),
                        style: boldtextstyle17,
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      Row(
                        children: [
                          if (doc.mandatory!.front!)
                            Column(
                              children: [
                                Text(AppLocalizations.of(context)!.frontimage),
                                AddImageContainer(
                                    height: size.width * 0.6,
                                    wight: size.width * 0.4,
                                    getImage: (image) {
                                      bool catFound = false;
                                      final newDoc = UploadedDocs(
                                          name: doc.name,
                                          docs: Docs(
                                              front: Front(url: image.path)));

                                      if (uploadedDocList.isEmpty) {
                                        setState(() {
                                          uploadedDocList.add(newDoc);
                                        });
                                      } else {
                                        for (var item in uploadedDocList) {
                                          if (item.name == doc.name) {
                                            setState(() {
                                              item.docs!.front =
                                                  Front(url: image.path);
                                            });
                                            catFound = true;
                                            break;
                                          }
                                        }
                                        if (!catFound) {
                                          setState(() {
                                            uploadedDocList.add(newDoc);
                                          });
                                        }
                                      }
                                    }),
                              ],
                            ),
                          if (doc.mandatory!.back!)
                            Column(
                              children: [
                                Text(AppLocalizations.of(context)!.backimage),
                                AddImageContainer(
                                    height: size.width * 0.6,
                                    wight: size.width * 0.4,
                                    getImage: (image) {
                                      bool catFound = false;
                                      final newDoc = UploadedDocs(
                                          name: doc.name,
                                          docs: Docs(
                                              back: Front(url: image.path)));

                                      if (uploadedDocList.isEmpty) {
                                        setState(() {
                                          uploadedDocList.add(newDoc);
                                        });
                                      } else {
                                        for (var item in uploadedDocList) {
                                          if (item.name == doc.name) {
                                            setState(() {
                                              item.docs!.back =
                                                  Front(url: image.path);
                                            });
                                            catFound = true;
                                            break;
                                          }
                                        }
                                        if (!catFound) {
                                          setState(() {
                                            uploadedDocList.add(newDoc);
                                          });
                                        }
                                      }
                                    }),
                              ],
                            )
                        ],
                      )
                    ],
                  ),
                );
              }).toList(),
            )
          ],
        ),
      ),
      bottomNavigationBar: SubmitButton(
          isAtBottom: true,
          tapable: canApply(),
          onTap: () {
            for (var item in uploadedDocList) {
              debugPrint("Document Name : ${item.name}");
              if (item.docs!.front != null) {
                debugPrint(
                    "Front Image : ${item.docs!.front!.url!.toString()}");
              }

              if (item.docs!.back != null) {
                debugPrint("Back Image  : ${item.docs!.back!.url!.toString()}");
              }
            }
            widget.getDocsList(uploadedDocList);
            Navigator.pop(context);
          },
          lable: AppLocalizations.of(context)!.saveImage),
    );
  }
}
