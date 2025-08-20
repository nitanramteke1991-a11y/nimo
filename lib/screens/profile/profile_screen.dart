import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:flutter/material.dart';

import 'package:nimo/constant/constants.dart';

import 'package:nimo/providers/user_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/widgets/add_image_container.dart';
import 'package:nimo/widgets/my_text_form_field.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';

class UserProfile extends StatefulWidget {
  const UserProfile({super.key});

  @override
  State<UserProfile> createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile> {
  TextEditingController nameController = TextEditingController();
  TextEditingController phoneNoController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController pincodeController = TextEditingController();

  TextEditingController districtController = TextEditingController();

  // TextEditingController otpController = TextEditingController();
  dynamic takemImage;
  String takenImageUrl = '';
  bool loading = false;
  final _form = GlobalKey<FormState>();

  Future<void> fetchuserData() async {
    final user = Provider.of<UserProv>(context, listen: false);

    setState(() {
      takenImageUrl = user.currentUserDetails.image['org'] ?? '';
      phoneNoController.text = user.currentUserDetails.phoneNo ?? '';
      nameController.text = user.currentUserDetails.name ?? '';
      emailController.text = user.currentUserDetails.emailId ?? '';
      pincodeController.text = user.currentUserDetails.pincode ?? '';
      districtController.text = user.currentUserDetails.district ?? '';
    });
  }

  Future<void> refreshScreen() async {
    final user = Provider.of<UserProv>(context, listen: false);
    await user.getuserDetails().then((value) {
      fetchuserData();
    });
  }

  Future<void> getImageLink(authId) async {
    if (takemImage != null && takemImage.runtimeType != String) {
      final ref = FirebaseStorage.instance.ref().child('user').child('images');

      await ref.child("$authId.jpg").putFile(takemImage!);
      final imageurl = await ref.child("$authId.jpg").getDownloadURL();
      setState(() {
        takenImageUrl = imageurl;
      });
      debugPrint(takenImageUrl);
    } else if (takemImage.runtimeType == String) {
      setState(() {
        takenImageUrl = takemImage;
      });
    }
  }

  Future<void> onSave() async {
    setState(() {
      loading = true;
    });
    final authId = FirebaseAuth.instance.currentUser!.uid;
    await getImageLink(authId).then((value) async {
      await uploadData().then((value) {
        setState(() {
          loading = false;
        });
        mySnackBar(context, AppLocalizations.of(context)!.detailsUploadSuccess);
      });
    });
  }

  Future<void> uploadData() async {
    await Provider.of<UserProv>(context, listen: false)
        .uploadUserDetails(
            name: nameController.text,
            emailId: emailController.text,
            phoneNumber: phoneNoController.text,
            image: takenImageUrl,
            district: districtController.text,
            pincode: pincodeController.text)
        .then((value) {
      refreshScreen();
    });
  }

  @override
  void initState() {
    fetchuserData();
    refreshScreen();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserProv>(context).currentUserDetails;
    debugPrint('takenImage : ${user.name.toString()}');
    return RefreshIndicator(
      onRefresh: () {
        return refreshScreen();
      },
      child: Scaffold(
        backgroundColor: myWhite,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(
              context: context,
              title: AppLocalizations.of(context)!.profile,
              leading: false,
              appBarColor: myPrimaryColor,
              titlecolor: myWhite),
        ),
        body: SingleChildScrollView(
          child: Column(children: [
            const SizedBox(
              height: 7,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: myListTileTwo(
                nullHeight: true,
                height: 120,
                leadingHeight: 100,
                leadingColor: myTranspsarent,
                leadingchild: AddImageContainer(
                    height: 100,
                    wight: 100,
                    imageFit: BoxFit.cover,
                    magin: EdgeInsets.zero,
                    borderRadius: BorderRadius.circular(100),
                    initialImage: takenImageUrl,
                    getImage: (image) {
                      setState(() {
                        takemImage = image;
                      });
                    }),
                title: user.name!.isNotEmpty
                    ? user.name!
                    : AppLocalizations.of(context)!.name,
                subtitle: Text(
                  user.phoneNo!.isNotEmpty
                      ? '+91 ${user.phoneNo}'
                      : '+91 **********',
                  style: textDesSize15,
                ),
                // trailing: myIconButton(
                //     size: 22, icon: Image.asset('assets/icons/edit.png'))
              ),
            ),
            Form(
              key: _form,
              child: Column(
                children: [
                  MyTextFormField(
                    textEditingController: nameController,
                    label: AppLocalizations.of(context)!.name,
                    hintText: AppLocalizations.of(context)!.enterName,
                    validator: (value) {
                      if (value!.isEmpty) {
                        return AppLocalizations.of(context)!
                            .pleaseEnter(AppLocalizations.of(context)!.name);
                      } else {
                        return null;
                      }
                    },
                  ),
                  MyTextFormField(
                    keyboardType: TextInputType.number,
                    textEditingController: phoneNoController,
                    readOnly: true,
                    label: AppLocalizations.of(context)!.phoneNumber,
                    hintText: AppLocalizations.of(context)!.enterphoneNo,
                    validator: (value) {
                      if (value!.trim().isEmpty) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            AppLocalizations.of(context)!.phoneNumber);
                      } else if (value.length > 10 || value.length < 10) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            "${AppLocalizations.of(context)!.valid.toLowerCase()} ${AppLocalizations.of(context)!.phoneNumber.toLowerCase()}");
                      } else {
                        return null;
                      }
                    },
                  ),
                  MyTextFormField(
                    textEditingController: emailController,
                    label: AppLocalizations.of(context)!.emailAddress,
                    hintText: AppLocalizations.of(context)!.enteremailAddress,
                    validator: (value) {
                      const pattern =
                          r'^[\w-]+(\.[\w-]+)*@([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,7}$';
                      final regex = RegExp(pattern);
                      if (value!.trim().isEmpty) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            AppLocalizations.of(context)!
                                .emailAddress
                                .toLowerCase());
                      } else if (!regex.hasMatch(value.trim())) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            "${AppLocalizations.of(context)!.valid.toLowerCase()} ${AppLocalizations.of(context)!.emailAddress.toLowerCase()}");
                      } else {
                        return null;
                      }
                    },
                  ),

                  MyTextFormField(
                    textEditingController: pincodeController,
                    label: AppLocalizations.of(context)!.pincode,
                    hintText: AppLocalizations.of(context)!.pleaseEnter(
                        AppLocalizations.of(context)!.pincode.toLowerCase()),
                    validator: (value) {
                      if (value!.trim().isEmpty) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            AppLocalizations.of(context)!
                                .pincode
                                .toLowerCase());
                      } else {
                        return null;
                      }
                    },
                  ),
                  MyTextFormField(
                    textEditingController: districtController,
                    label: AppLocalizations.of(context)!.district,
                    hintText: AppLocalizations.of(context)!.pleaseEnter(
                        AppLocalizations.of(context)!.district.toLowerCase()),
                    validator: (value) {
                      if (value!.trim().isEmpty) {
                        return AppLocalizations.of(context)!.pleaseEnter(
                            AppLocalizations.of(context)!
                                .district
                                .toLowerCase());
                      } else {
                        return null;
                      }
                    },
                  ),
                  // MyTextFormField(
                  //     textEditingController: _otpController,
                  //     label: 'Verify OTP',
                  //     hintText: 'OTP'),
                  Padding(
                    padding: const EdgeInsets.all(13),
                    child: SubmitButton(
                        loading: loading,
                        onTap: () {
                          if (_form.currentState!.validate()) {
                            onSave();
                          }
                        },
                        lable: AppLocalizations.of(context)!.uploadProfile),
                  )
                ],
              ),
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
    titlecolor = myBlack}) {
  return InkWell(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color:
              color == myPrimaryColor ? myPrimaryColor.withOpacity(0.1) : color,
          borderRadius: BorderRadius.circular(5)),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(color: titlecolor),
          ),
        ],
      ),
    ),
  );
}
