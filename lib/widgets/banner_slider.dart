import 'package:carousel_slider/carousel_controller.dart';
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class BannerSlider extends StatefulWidget {
  const BannerSlider(
      {required this.bannerSliderItem,
      required this.height,
      required this.width,
      required this.isAssetsImage,
      this.autoScroll = true,
      this.indicatorInside = false,
      this.padding = const EdgeInsets.all(0),
      this.animationDuration = const Duration(milliseconds: 800),
      this.slideDirection = Axis.horizontal,
      this.showIndicator = true,
      this.indicatorActiveColor = Colors.blue,
      this.indicatorColor = Colors.black38,
      this.borderRadius = BorderRadius.zero,
      this.placeHolderImage = '',
      this.boxFit = BoxFit.cover,
      this.initialIndex = 0,
      super.key});

  final List<BannerSliderItem> bannerSliderItem;
  final double height;
  final double width;
  final bool indicatorInside;
  final EdgeInsets padding;
  final Duration animationDuration;
  final Axis slideDirection;
  final bool showIndicator;
  final Color indicatorActiveColor;
  final Color indicatorColor;
  final BorderRadius borderRadius;
  final String placeHolderImage;
  final bool autoScroll;
  final bool isAssetsImage;
  final BoxFit boxFit;
  final int initialIndex;

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> with RouteAware {
  int pageIndex = 0;

  CarouselSliderController slideController = CarouselSliderController();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration:
          BoxDecoration(color: Colors.white, borderRadius: widget.borderRadius),
      width: double.parse("${widget.width}"),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                height: double.parse("${widget.height}"),
                width: double.parse("${widget.width}"),
                padding: widget.padding,
                child: Stack(
                  children: [
                    CarouselSlider(
                        carouselController: slideController,
                        items: widget.bannerSliderItem.map((item) {
                          return GestureDetector(
                            onTap: item.onTap,
                            child: Container(
                              color: myWhite,
                              height: widget.height,
                              width: widget.width,
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 1, vertical: 5),
                              child: ImageAndTextCard(
                                  onTap: item.onTap ?? () {},
                                  image:
                                      myImage(imageMap: item.bannerData.image),
                                  fullImage:
                                      item.bannerData.ui!.fullImage ?? true,
                                  title: item.bannerData.title!,
                                  reverse:
                                      item.bannerData.ui!.fullImage ?? false,
                                  subtitle: item.bannerData.subtitle!,
                                  height: widget.height,
                                  buttonLabel:
                                      AppLocalizations.of(context)!.applynow),
                            ),
                          );
                        }).toList(),
                        options: CarouselOptions(
                          height: widget.height,
                          viewportFraction: 1.0,
                          autoPlay: widget.autoScroll,
                          onPageChanged: (index, reason) {
                            setState(() {
                              pageIndex = index;
                            });
                          },
                        )),
                    if (widget.showIndicator &&
                        widget.indicatorInside &&
                        widget.bannerSliderItem.length > 1)
                      Container(
                        height: widget.height,
                        padding: const EdgeInsets.only(bottom: 8),
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: 5,
                          width: widget.width,
                          alignment: Alignment.center,
                          child: ListView.builder(
                            itemCount: widget.bannerSliderItem.length,
                            scrollDirection: Axis.horizontal,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemBuilder: (ctx, index) {
                              bool isInitial = index ==
                                  double.parse(
                                      '${pageIndex % widget.bannerSliderItem.length}');
                              return FittedBox(
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  height: 5,
                                  width: isInitial ? 30 : 5,
                                  decoration: BoxDecoration(
                                      color: isInitial
                                          ? widget.indicatorActiveColor
                                          : widget.indicatorColor,
                                      borderRadius: BorderRadius.circular(5)),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(
                height: 50,
              )
            ],
          ),

          if (widget.showIndicator &&
              !widget.indicatorInside &&
              widget.bannerSliderItem.length > 1)
            Container(
              height: 5,
              width: widget.width,
              alignment: Alignment.center,
              child: ListView.builder(
                itemCount: widget.bannerSliderItem.length,
                scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (ctx, index) {
                  bool isInitial = index == pageIndex;
                  return FittedBox(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 5,
                      width: isInitial ? 30 : 5,
                      decoration: BoxDecoration(
                          color: isInitial
                              ? widget.indicatorActiveColor
                              : widget.indicatorColor,
                          borderRadius: BorderRadius.circular(5)),
                    ),
                  );
                },
              ),
            )

          // Container(
          //   width: double.parse('${widget.width}'),
          //   alignment: Alignment.center,
          //   child: FittedBox(
          //     child: DotsIndicator(
          //         dotsCount: widget.imageList.length,
          //         position:
          //             double.parse('${pageIndex % widget.imageList.length}'),
          //         decorator: DotsDecorator(
          //           activeColor: widget.indicatorActiveColor,
          //           color: widget.indicatorColor,
          //           size: const Size.square(5.0),
          //           activeSize: const Size(40.0, 5.0),
          //           activeShape: RoundedRectangleBorder(
          //               borderRadius: BorderRadius.circular(2.0)),
          //         )),
          //   ),
          // ),
        ],
      ),
    );
  }
}

class BannerSliderItem {
  // String image;
  BannerModel bannerData;
  void Function()? onTap;
  BannerSliderItem({
    required this.bannerData,
    this.onTap,
  });
}
