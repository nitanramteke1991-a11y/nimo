import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/widgets/submit_button.dart';

class RetrieveEIDAdhaarForm extends StatefulWidget {
  const RetrieveEIDAdhaarForm({super.key});

  @override
  State<RetrieveEIDAdhaarForm> createState() => _RetrieveEIDAdhaarFormState();
}

class _RetrieveEIDAdhaarFormState extends State<RetrieveEIDAdhaarForm> {
  List options = [
    "Aadhaar Number",
    "Aadhaar No",
    "Aadhaar Num",
    "Aadhaar No.",
  ];
  String selectedValue = 'Aadhaar Number';

  final _form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.myadhaar,
            trailing: langButton(onTap: () {
              openLanguageSheet(context);
            })),
      ),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: CustomScrollView(slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            const SizedBox(
              height: 10,
            ),
            Text(
              AppLocalizations.of(context)!.eidAdhaarNo,
              style: boldtextstyle17,
            ),
            const SizedBox(
              height: 20,
            ),
            Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 10, bottom: 5, left: 5),
                      child: Text(
                        "${AppLocalizations.of(context)!.selectOption} *",
                        style: boldtextstyle15,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: myGrey)),
                      child: DropdownButton(
                          value: selectedValue,
                          alignment: Alignment.bottomRight,
                          underline: Container(),
                          items: options.map((e) {
                            return DropdownMenuItem(
                                value: e,
                                child: SizedBox(width: 270, child: Text(e)));
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedValue = value.toString();
                            });
                          }),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 15, bottom: 5, left: 5),
                      child: Text(
                        "${AppLocalizations.of(context)!.enterName} *",
                        style: boldtextstyle15,
                      ),
                    ),
                    TextFormField(
                      decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          hintText: AppLocalizations.of(context)!.enterName,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20)),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 15, bottom: 5, left: 5),
                      child: Text(
                        "${AppLocalizations.of(context)!.enterphoneNo} *",
                        style: boldtextstyle15,
                      ),
                    ),
                    TextFormField(
                      decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          hintText: AppLocalizations.of(context)!.enterphoneNo,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20)),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 15, bottom: 5, left: 5),
                      child: Text(
                        "${AppLocalizations.of(context)!.enteremailAddress} *",
                        style: boldtextstyle15,
                      ),
                    ),
                    TextFormField(
                      decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          hintText:
                              AppLocalizations.of(context)!.enteremailAddress,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20)),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.only(top: 15, bottom: 5, left: 5),
                      child: Text(
                        "${AppLocalizations.of(context)!.uploadadhaarimg} *",
                        style: boldtextstyle15,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 10),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: myGrey)),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.file_upload_outlined,
                                size: 20,
                              ),
                              const SizedBox(
                                width: 5,
                              ),
                              Text(AppLocalizations.of(context)!
                                  .uploadfromDevice)
                            ],
                          ),
                        ),
                        const SizedBox(
                          width: 15,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 10),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: myGrey)),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.camera_alt_outlined,
                                size: 20,
                              ),
                              const SizedBox(
                                width: 5,
                              ),
                              Text(AppLocalizations.of(context)!.scanNow),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Container(
                      height: 70,
                      width: double.infinity,
                      color: myGrey.withOpacity(0.3),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Container(
                              width: 50,
                            ),
                            Text(
                              'u U s e s 5 h',
                              style: boldtextstyle20,
                            ),
                            const Icon(
                              Icons.loop_outlined,
                              size: 35,
                            )
                          ]),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    TextFormField(
                      decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          hintText: AppLocalizations.of(context)!.enteryourText,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20)),
                    ),
                  ],
                )),
            const SizedBox(
              height: 20,
            ),
            Row(
              children: [
                Expanded(
                  child: SubmitButton(
                      onTap: () {}, lable: AppLocalizations.of(context)!.reset),
                ),
                Expanded(
                  child: SubmitButton(
                      borderColor: myPrimaryColor,
                      color: myTranspsarent,
                      labelColor: myPrimaryColor,
                      onTap: () {},
                      lable: AppLocalizations.of(context)!.sendOTP),
                )
              ],
            )
          ]))
        ]),
      ),
    );
  }
}
