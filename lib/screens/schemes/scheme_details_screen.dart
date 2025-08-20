import 'dart:developer';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/botton_nav_bar.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/screens/application/apply_application_screen.dart';
import 'package:nimo/screens/applicationFrom/applicaion_from.dart';
import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:nimo/widgets/common_image_view.dart';
import 'package:provider/provider.dart';
import 'package:quill_html_editor/quill_html_editor.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class SchemeDetailsScreen extends StatefulWidget {
  const SchemeDetailsScreen(
      {required this.categoryName,
      required this.service,
      super.key,
      this.banner});
  final ServiceModel service;
  final String categoryName;
  final BannerModel? banner;

  @override
  State<SchemeDetailsScreen> createState() => _SchemeDetailsScreenState();
}

class _SchemeDetailsScreenState extends State<SchemeDetailsScreen>
    with SingleTickerProviderStateMixin {
  // final List points = [
  //   'Agriculture Inputs',
  //   'Agriculture',
  //   'Kisan',
  //   'Farmers',
  //   'Income Support',
  // ];

  int selectedIndex = 0;
  int currentIndexImages = 0;
  late TabController _tabController;

  LangDetails? getCurrentLangDetails(
      List<LangDetails> langDetailsList, String currentLocale) {
    return langDetailsList.firstWhere(
      (langDetails) => langDetails.code == currentLocale,
      orElse: () => LangDetails(),
    );
  }

  @override
  void initState() {
    _tabController = TabController(length: 5, vsync: this);
    log("Service : ${widget.service.toJson()} ${widget.service.price}");
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    List myTabs = [
      AppLocalizations.of(context)!.details,
      AppLocalizations.of(context)!.benefits,
      AppLocalizations.of(context)!.eligibility,
      AppLocalizations.of(context)!.time,
      AppLocalizations.of(context)!.documents,
    ];

    var localeCode = context.read<LocalProvider>().locale.languageCode;

    var matchedLangDetail = widget.service.langDetails.firstWhere(
      (item) => item.code == localeCode,
      orElse: () => LangDetails(), // fallback if not found
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(
              Icons.keyboard_arrow_left_outlined,
              size: 34,
            )),
      ),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: CustomScrollView(slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            ImageCarousel(
              images: widget.service.images ?? [],
            ),
            SchemeCard(
              service: widget.service,
              categoryName: widget.categoryName,
              asCard: false,
            ),
            const SizedBox(
              height: 10,
            ),
            DefaultTabController(
              length: 5,
              child: TabBar(
                controller: _tabController,
                labelPadding: EdgeInsets.zero,
                unselectedLabelStyle:
                    const TextStyle(fontFamily: 'Kodchasan', fontSize: 13),
                labelColor: myBlack,
                labelStyle: const TextStyle(
                    fontFamily: 'Kodchasan',
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
                onTap: (index) {
                  _tabController.animateTo(index,
                      duration: const Duration(milliseconds: 500));
                },
                tabs: myTabs.map((tab) {
                  return Container(
                    // height: 60,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    alignment: Alignment.bottomLeft,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Center(
                      child: Text(
                        tab,
                        style: const TextStyle(fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(
              height: size.height * 0.7,
              child: TabBarView(controller: _tabController, children: [
                DetailsTab(htmlText: matchedLangDetail.html!.details ?? ""),
                DetailsTab(htmlText: matchedLangDetail.html!.benefits ?? ""),
                DetailsTab(
                  htmlText: matchedLangDetail.html!.eligibility ?? "",
                ),
                DetailsTab(htmlText: matchedLangDetail.html!.exclusions ?? ""),
                DetailsTab(htmlText: matchedLangDetail.html!.document ?? ""),
              ]),
            ),
            const SizedBox(
              height: 10,
            ),
          ]))
        ]),
      ),
    );
  }
}

class DetailsTab extends StatelessWidget {
  DetailsTab({super.key, required this.htmlText});
  final String htmlText;
  final QuillEditorController controller = QuillEditorController();

  @override
  Widget build(BuildContext context) {
    print("Text : $htmlText");
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuillHtmlEditor(
              text: htmlText,
              hintText: htmlText == '' ? '' : 'No Data Found...',
              controller: controller,
              isEnabled: false,
              minHeight: 300,
              textStyle: textstyle17,
              hintTextStyle: textDesSize15,
              hintTextAlign: TextAlign.start,
              padding: const EdgeInsets.only(left: 2, top: 5),
              hintTextPadding: EdgeInsets.zero,
              backgroundColor: myWhite,
              onFocusChanged: (hasFocus) => debugPrint('has focus $hasFocus'),
              onTextChanged: (text) => debugPrint('widget text change $text'),
              onEditorCreated: () => debugPrint('Editor has been loaded'),
              onEditorResized: (height) => debugPrint('Editor resized $height'),
              onSelectionChanged: (sel) =>
                  debugPrint('${sel.index},${sel.length}')),
        ],
      ),
    );
  }
}

class SchemeCard extends StatelessWidget {
  const SchemeCard(
      {super.key,
      required this.service,
      required this.categoryName,
      this.asCard = true,
      this.banner,
      this.showViewMore = true});

  final ServiceModel service;
  final String categoryName;
  final bool asCard;
  final bool showViewMore;
  final BannerModel? banner;

  @override
  Widget build(BuildContext context) {
    log('message me ${service.toJson()} $categoryName $asCard $showViewMore');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          border: asCard
              ? Border.all(color: myPrimaryColor.withOpacity(0.5))
              : null,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categoryName.isNotEmpty)
            Text(
              categoryName,
              style: textstyle15,
            ),
          const SizedBox(
            height: 10,
          ),
          Text(
            service.name!,
            style: const TextStyle(
                color: myPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 17),
          ),
          const SizedBox(
            height: 6,
          ),
          priceAndDpriceRichText(
              price: service.price ?? 0,
              discountPrice: service.discountedPrice ?? 0),
          if (service.tags != null && service.tags!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Wrap(
                children: service.tags!.map((e) {
                  return Container(
                    margin: const EdgeInsets.all(4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: myGrey.withOpacity(0.2)),
                    child: Text(
                      e,
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(
            height: 10,
          ),
          if (asCard && showViewMore)
            GestureDetector(
              onTap: () {
                Navigator.push(
                    context,
                    CupertinoPageRoute(
                        builder: (ctx) => SchemeDetailsScreen(
                              categoryName: categoryName,
                              banner: banner ?? null,
                              service: service,
                            )));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    border: Border.all(color: myPrimaryColor, width: 1.4),
                    borderRadius: BorderRadius.circular(6)),
                child: Text(
                  AppLocalizations.of(context)!.viewMore,
                  style: const TextStyle(
                      color: myPrimaryColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (!asCard)
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: myPrimaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10)),
                onPressed: () {
                  Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (ctx) => service.fromInputs!.isNotEmpty
                              ? ApplicationForm(
                                  inputTitles: service.fromInputs ?? [],
                                  banner: BannerModel(subtitle: categoryName),
                                  service: service,
                                  isApplyScreen: true,
                                )
                              : ApplyApplicationScreen(
                                  banner: BannerModel(subtitle: categoryName),
                                  service: service,
                                  isApplyScreen: true,
                                )));
                },
                child: Text(AppLocalizations.of(context)!.applynow))
        ],
      ),
    );
  }
}

class ImageCarousel extends StatefulWidget {
  final List<dynamic> images;

  const ImageCarousel({super.key, required this.images});

  @override
  _ImageCarouselState createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<ImageCarousel> {
  int currentIndexImages = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 190.0,
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 16 / 9,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => currentIndexImages = index);
            },
          ),
          items: widget.images
              .map((image) => _buildImageContainer(image["org"]))
              .toList(),
        ),
        const SizedBox(height: 8),
        AnimatedSmoothIndicator(
          activeIndex: currentIndexImages,
          count: widget.images.length,
          effect: const ExpandingDotsEffect(
            activeDotColor: myPrimaryColor,
            dotColor: Colors.grey,
            dotHeight: 8,
            dotWidth: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildImageContainer(String imageUrl) {
    return Container(
      width: MediaQuery.of(context).size.width,
      margin: const EdgeInsets.symmetric(horizontal: 5.0),
      decoration: BoxDecoration(
        color: Colors.grey,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: CommonImageView(
        url: imageUrl,
      ),
    );
  }
}
