import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:nimo/screens/application/apply_application_screen.dart';
import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:nimo/screens/plansScreen/plan_screen.dart';
import 'package:nimo/screens/wallet/walletScreen.dart';
import 'package:nimo/widgets/animated_text.dart';
import 'package:nimo/widgets/banner_popup.dart';
import 'package:nimo/widgets/banner_slider.dart';
import 'package:nimo/widgets/common_image_view.dart';

import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool loading = false;
  List imageBox = [];

  List slider = [
    'https://cdn.pixabay.com/photo/2015/04/23/22/00/tree-736885_1280.jpg',
    'https://buffer.com/cdn-cgi/image/w=1000,fit=contain,q=90,f=auto/library/content/images/size/w1200/2023/10/free-images.jpg'
  ];

  String homeHeading = "";
  String homeHeading2 = "";

  void fetchData() async {
    final bannerProv = Provider.of<Banners>(context, listen: false);
    setState(() {
      loading = true;
    });
    try {
      final data = await FirebaseFirestore.instance
          .collection("homeHeading")
          .doc("title")
          .get();
      await bannerProv.fetchBanner();
      await bannerProv.fetchBannerCat();
      setState(() {
        if (data.exists) {
          print("Data Home Heading : ${data.data()}");
          homeHeading = data.data()!['val'];
          homeHeading2 = data.data()!['val2'];
          print("Data Home Heading : ${homeHeading}");
          print("ImageBox : ${imageBox}");
          imageBox = data.data()!['imageBox'] ?? [];
        }
        loading = false;
      });

      await Future.delayed(const Duration(milliseconds: 100));

      if (mounted) {
        // Check and show banner popup
        await context.checkAndShowBannerPopup();
      }
    } catch (e) {
      print("error $e");
      setState(() {
        loading = false;
      });
      throw e;
    }
  }

  @override
  void initState() {
    fetchData();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final bannerPrv = Provider.of<Banners>(context);
    final size = MediaQuery.of(context).size;
    print("ImageBox ${imageBox}");
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          decoration: BoxDecoration(color: myPrimaryColor),
          child: Padding(
            padding: const EdgeInsets.only(top: 14, left: 10, right: 10),
            child: Center(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const AppLogo(
                    height: 30,
                  ),
                  const Spacer(),
                  langButton(onTap: () {
                    openLanguageSheet(context);
                  }),
                  myIconButton(
                      onTap: () {
                        Navigator.push(
                            context,
                            CupertinoPageRoute(
                                builder: (ctx) => const PlanDetailsScreen()));
                      },
                      icon: const Icon(
                        Icons.card_membership,
                        size: 28,
                        color: myWhite,
                      )),
                  myIconButton(
                      onTap: () {
                        Navigator.push(
                            context,
                            CupertinoPageRoute(
                                builder: (ctx) => const WalletScreen()));
                      },
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 28,
                        color: myWhite,
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 15, right: 15),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(
                height: 6,
              ),
              Center(
                  child: AnimatedText(
                text: homeHeading,
              )),
              const SizedBox(
                height: 10,
              ),
              topBanner(slider: slider),
              const SizedBox(height: 15),
              Center(
                  child: AnimatedText(
                text: homeHeading2,
              )),
              const SizedBox(
                height: 15,
              ),
              if (imageBox.isNotEmpty)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, // 3 images per row
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1, // Adjust based on image aspect ratio
                  ),
                  itemCount: imageBox.length, // Show only 6 images
                  itemBuilder: (context, index) {
                    var item = imageBox[index];
                    return GestureDetector(
                      onTap: () {
                        // Open the URL
                        if (item['url'] != null) {
                          launchUrl(Uri.parse(
                              item['url'])); // Using url_launcher package
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CommonImageView(
                          url: item['imageUrl'],
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 15),
              ...bannerPrv.bannerCat.map(
                (cat) {
                  return SizedBox(
                    width: size.width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${cat['name']}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: bannerPrv.items
                                  .where((element) =>
                                      element.categoryId == cat['id'])
                                  .map((e) {
                                var bannerData = e;
                                return Container(
                                  width: size.width / 2,
                                  margin: const EdgeInsets.only(right: 12),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: ImageAndTextCard2(
                                      isSmall: true,
                                      onTap: () {
                                        Navigator.push(
                                            context,
                                            CupertinoPageRoute(
                                                builder: (ctx) =>
                                                    ApplyApplicationScreen(
                                                      banner: bannerData,
                                                      isApplyScreen: false,
                                                    )));
                                      },
                                      image: bannerData.image!['org'],
                                      fullImage: bannerData.ui!.fullImage!,
                                      title: bannerData.title!,
                                      height: 100,
                                      reverse: bannerData.ui!.reverse!,
                                      subtitle: bannerData.subtitle!,
                                      buttonLabel: AppLocalizations.of(context)!
                                          .applynow),
                                );
                              }).toList(),
                            )),
                        const Divider(
                          thickness: 1,
                        )
                      ],
                    ),
                  );
                },
              ).toList(),
              if (loading)
                Container(
                  height: 200,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(),
                ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bannerPrv.items.length,
                itemBuilder: (context, index) {
                  var bannerData = bannerPrv.items[index];
                  if (bannerData.categoryId != null) {
                    return const SizedBox();
                  }
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: ImageAndTextCard(
                        onTap: () {
                          Navigator.push(
                              context,
                              CupertinoPageRoute(
                                  builder: (ctx) => ApplyApplicationScreen(
                                        banner: bannerData,
                                        isApplyScreen: false,
                                      )));
                        },
                        image: bannerData.image!['org'],
                        fullImage: bannerData.ui!.fullImage!,
                        title: bannerData.title!,
                        reverse: bannerData.ui!.reverse!,
                        subtitle: bannerData.subtitle!,
                        buttonLabel: AppLocalizations.of(context)!.applynow),
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }
}

class topBanner extends StatefulWidget {
  const topBanner({
    super.key,
    required this.slider,
  });

  final List slider;

  @override
  State<topBanner> createState() => _topBannerState();
}

class _topBannerState extends State<topBanner> {
  bool loading = false;

  void getTopBanners() async {
    final bannerProv = Provider.of<Banners>(context, listen: false);
    await bannerProv.fetchSlidableBanner();
  }

  @override
  void initState() {
    getTopBanners();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final bannerProv = Provider.of<Banners>(context);

    final size = MediaQuery.of(context).size;
    if (bannerProv.slidableBanner.isEmpty) {
      return const SizedBox();
    } else {
      return BannerSlider(
          bannerSliderItem: bannerProv.slidableBanner.map((e) {
            return BannerSliderItem(
                bannerData: e,
                onTap: () {
                  print("BannerData ${e.id}");
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => ApplyApplicationScreen(
                                banner: e,
                                isApplyScreen: false,
                              )));
                });
          }).toList(),
          height: size.width / 2,
          width: size.width,
          isAssetsImage: false);
    }
  }
}

class AddBannerWidget extends StatefulWidget {
  const AddBannerWidget({required this.getRefresh, super.key});
  final void Function() getRefresh;

  @override
  State<AddBannerWidget> createState() => _AddBannerWidgetState();
}

class _AddBannerWidgetState extends State<AddBannerWidget> {
  BannerModel? newBannerData;
  // String takenImageUrl = '';
  bool loading = false;
  bool reverse = false;
  bool fullImage = true;

  Future<void> getImageLink(bannerId) async {
    File? takemImage =
        newBannerData!.image!.isEmpty ? null : newBannerData!.image!['org'];
    if (takemImage != null && takemImage.runtimeType != String) {
      final ref =
          FirebaseStorage.instance.ref().child('categories').child('images');

      await ref.child("$bannerId.jpg").putFile(takemImage);
      final imageurl = await ref.child("$bannerId.jpg").getDownloadURL();
      setState(() {
        // newBannerData['image']['org'] = imageurl;
        newBannerData = BannerModel(
            id: bannerId,
            createdAt: DateTime.now(),
            image: {"org": imageurl},
            links: Links(type: 'service', id: newBannerData!.links!.id),
            title: newBannerData!.title,
            subtitle: newBannerData!.subtitle,
            ui: Ui(reverse: reverse, fullImage: fullImage));
        // {
        //   'createdAt': DateTime.now(),
        //   'title': newBannerData['title'],
        //   'subtitle': newBannerData['subtitle'],
        //   'image': {"org": imageurl},
        //   'links': {
        //     'type': 'service',
        //     'id': newBannerData['links']['id'],
        //   },
        //   'ui': {'reverse': reverse, 'fullImage': fullImage}
        // };
      });
    }
  }

  Future<void> uploadBanner() async {
    String bannerId = FirebaseFirestore.instance.collection('banners').doc().id;
    final bannerProv = Provider.of<Banners>(context, listen: false);
    setState(() {
      loading = true;
    });
    debugPrint(newBannerData.toString());
    try {
      await getImageLink(bannerId).then((value) async {
        bannerProv.uploadBanner(newBannerData!).then((value) {
          setState(() {
            loading = false;
            mySnackBar(context, "Banner upload Successfully !!");
            newBannerData = null;
          });
          widget.getRefresh();
        });
      });
    } catch (e) {
      setState(() {
        loading = false;
      });
      debugPrint(
          'error fount while uploading banner at uloadBanner() / home_sreen.dart \n error : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (newBannerData == null)
          SubmitButton(width: 150, onTap: () {}, lable: 'Add banner'),
        const SizedBox(
          height: 15,
        ),
        if (newBannerData != null)
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    reverse = !reverse;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.all(10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: reverse ? myPrimaryColor.withOpacity(0.3) : null,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: myGrey)),
                  child: const Text('Reverse'),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    fullImage = !fullImage;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.all(10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: fullImage ? myPrimaryColor.withOpacity(0.3) : null,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: myGrey)),
                  child: const Text('Full image'),
                ),
              ),
              const Spacer(),
              myIconButton(
                  onTap: () {
                    setState(() {
                      newBannerData = null;
                    });
                  },
                  size: 35,
                  radiuspre: 85,
                  icon: const Icon(
                    CupertinoIcons.delete,
                    size: 18,
                  ),
                  borderColor: myGrey)
            ],
          ),
        if (newBannerData != null)
          ImageAndTextCard(
              onTap: () {},
              image: newBannerData!.image!['org'],
              fullImage: fullImage,
              title: newBannerData!.title!,
              reverse: reverse,
              subtitle: newBannerData!.subtitle!,
              buttonLabel: AppLocalizations.of(context)!.applynow),
        const SizedBox(
          height: 25,
        ),
        if (newBannerData != null)
          SubmitButton(
              onTap: () {
                uploadBanner();
              },
              loading: loading,
              lable: "Upload banner"),
        const SizedBox(
          height: 10,
        ),
      ],
    );
  }
}

class ImageAndLabelCard extends StatelessWidget {
  const ImageAndLabelCard({
    super.key,
    required this.image,
    required this.label,
    this.backgroundColor = myWhite,
    this.shadow = true,
  });

  final String image;
  final String label;
  final Color backgroundColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(5),
          boxShadow: [
            if (shadow)
              BoxShadow(
                color: myGrey.withOpacity(0.2),
                // blurRadius: 2,
                offset: const Offset(-2.0, 2.0),
                spreadRadius: 2,
                blurRadius: 2,
              ),
          ]),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(height: 60, child: Image.asset(image)),
          Expanded(
              child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  )))
        ],
      ),
    );
  }
}



// old home screen
// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: PreferredSize(
//         preferredSize: const Size.fromHeight(57),
//         child: SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: Row(
//               children: [
//                 const AppLogo(
//                   height: 30,
//                 ),
//                 const Spacer(),
//                 langButton(onTap: () {
//                   openLanguageSheet(context);
//                 })
//               ],
//             ),
//           ),
//         ),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.only(top: 15, left: 15, right: 15),
//         child: CustomScrollView(slivers: [
//           SliverList(
//             delegate: SliverChildListDelegate([
//               Container(
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(5),
//                   color: myPrimaryColor.withOpacity(0.1),
//                 ),
//                 child: const TextField(
//                     decoration: InputDecoration(
//                         border: InputBorder.none,
//                         prefixIcon: Icon(CupertinoIcons.search))),
//               ),
//               const SizedBox(
//                 height: 25,
//               ),
//               ImageAndTextCard(
//                   onTap: () {},
//                   image: 'assets/images/home_image1.png',
//                   title: '',
//                   subtitle: AppLocalizations.of(context)!.applyforOriginal,
//                   buttonLabel: AppLocalizations.of(context)!.applynow),
//               const SizedBox(
//                 height: 10,
//               ),
//               viewAllHeader(
//                   label: AppLocalizations.of(context)!.serviceyouNeed,
//                   viewAll: AppLocalizations.of(context)!.viewMore,
//                   showDivider: false),
//               SingleChildScrollView(
//                 scrollDirection: Axis.horizontal,
//                 child: Row(
//                     children: [1, 2, 3, 4].map((e) {
//                   return GestureDetector(
//                     onTap: () {
//                       Navigator.push(
//                           context,
//                           CupertinoPageRoute(
//                               builder: (ctx) => const MyAdhaarScreen()));
//                     },
//                     child: const ImageAndLabelCard(
//                       image: 'assets/icons/adhaar_logo.png',
//                       label: "Aadhaar card",
//                     ),
//                   );
//                 }).toList()),
//               ),
//               const SizedBox(
//                 height: 10,
//               ),
//               viewAllHeader(
//                   label: AppLocalizations.of(context)!.categories,
//                   viewAll: '',
//                   showDivider: false),
//               GridView(
//                 shrinkWrap: true,
//                 physics: const NeverScrollableScrollPhysics(),
//                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                     crossAxisCount: 3),
//                 children: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map((e) {
//                   return ImageAndLabelCard(
//                     image: 'assets/icons/govt_logo.png',
//                     label: "Central Government",
//                     shadow: false,
//                     backgroundColor: myPrimaryColor.withOpacity(0.1),
//                   );
//                 }).toList(),
//               ),
//               const SizedBox(
//                 height: 30,
//               ),
//               ImageAndTextCard(
//                   image: 'assets/images/home_image1.png',
//                   title: AppLocalizations.of(context)!.schemesforYou,
//                   subtitle: AppLocalizations.of(context)!.wealsoUnlock,
//                   buttonLabel: AppLocalizations.of(context)!.checkNow,
//                   reverse: true,
//                   onTap: () {
//                     Navigator.push(
//                         context,
//                         CupertinoPageRoute(
//                             builder: (ctx) => const MySchemesScreen()));
//                   })
//             ]),
//           )
//         ]),
//       ),
//     );
//   }
// }
