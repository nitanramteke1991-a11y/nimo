import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fancy_shimmer_image/fancy_shimmer_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nimo/screens/languages/open_language_bs.dart';

import 'package:nimo/widgets/submit_button.dart';

const Color myPrimaryColor =
    Color(0xffD100DD); //Color(0xffA77366); // Color(0xff44A9AA);
const Color myAccentColor = Color(0xffA77366);
const Color myGrey = Colors.grey;

const Color myBlack = Colors.black;
const Color myBlack45 = Colors.black54;
const Color myWhite = Colors.white;
const Color myOrange = Color(0xffFF781C);
const Color myYellow = Colors.yellow;
const Color myTranspsarent = Colors.transparent;

TextStyle textstyle20 =
    const TextStyle(color: myBlack, fontSize: 20, fontWeight: FontWeight.w600);
TextStyle textDesSize15 = const TextStyle(fontSize: 15, color: myBlack45);
TextStyle textDesSize17 = const TextStyle(fontSize: 17, color: myBlack45);
TextStyle textDesSize14 = const TextStyle(fontSize: 14, color: myBlack45);

TextStyle boldtextstyle28 =
    const TextStyle(fontSize: 26, color: myBlack, fontWeight: FontWeight.w600);
TextStyle boldtextstyle20 =
    const TextStyle(fontSize: 20, color: myBlack, fontWeight: FontWeight.w600);
TextStyle boldtextstyle18 =
    const TextStyle(fontSize: 18, color: myBlack, fontWeight: FontWeight.w600);
TextStyle boldtextstyle17 =
    const TextStyle(fontSize: 17, color: myBlack, fontWeight: FontWeight.w600);

TextStyle boldtextstyle15 =
    const TextStyle(fontSize: 15, color: myBlack, fontWeight: FontWeight.w600);
TextStyle boldtextstyle14 =
    const TextStyle(fontSize: 14, color: myBlack, fontWeight: FontWeight.w600);

TextStyle textstyle28 = const TextStyle(
  fontSize: 26,
  color: myBlack,
);
TextStyle textstyle18 = const TextStyle(
  fontSize: 18,
  color: myBlack,
);
TextStyle textstyle16 = const TextStyle(
  fontSize: 16,
  color: myBlack,
);
TextStyle textstyle15 = const TextStyle(
  fontSize: 15,
  color: myBlack,
);
TextStyle textstyle17 = const TextStyle(
  fontSize: 17,
  color: myBlack,
);

Image myErrorImage = Image.network(
    'https://upload.wikimedia.org/wikipedia/commons/thumb/d/d1/Image_not_available.png/640px-Image_not_available.png');

BoxShadow boxShadow = BoxShadow(
  color: myGrey.withOpacity(0.2),
  // blurRadius: 2,
  offset: const Offset(-2.0, 2.0),
  spreadRadius: 2,
  blurRadius: 2,
);

BoxDecoration bottomSheetDecoration = const BoxDecoration(
    color: myWhite,
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)));

class MyboldText extends StatefulWidget {
  const MyboldText(
      {super.key,
      required this.text,
      this.size = 18,
      this.color = Colors.black,
      this.fontWeight = FontWeight.bold});

  final String text;
  final double size;
  final FontWeight fontWeight;
  final Color color;

  @override
  State<MyboldText> createState() => _MyboldTextState();
}

class _MyboldTextState extends State<MyboldText> {
  String newText = 'not found';
  @override
  Widget build(BuildContext context) {
    return Text(
      widget.text,
      style: TextStyle(
          fontSize: widget.size,
          fontWeight: widget.fontWeight,
          color: widget.color),
    );
  }
}

Widget myAppBar(
    {required context,
    required title,
    leading = true,
    Widget leadingChild = const Text(''),
    bool centerTitle = false,
    trailing,
    titlecolor = myBlack,
    buttoncolor = Colors.white,
    appBarColor = Colors.white,
    elevation = 0}) {
  return AppBar(
    backgroundColor: appBarColor,
    leadingWidth: leading ? null : 0,
    leading: leading
        ? myBackButton(context: context, color: buttoncolor, iconsize: 24)
        : const SizedBox(),
    elevation: double.parse('$elevation'),
    actions: [
      Container(
        child: trailing,
      )
    ],
    title: FittedBox(
        child: Text(
      title,
      style: TextStyle(
          // fontFamily: 'Kodchasan',
          // fontWeight: FontWeight.w600,
          color: titlecolor),
    )),
    centerTitle: centerTitle,
    titleTextStyle: const TextStyle(
        fontFamily: 'Urbanist',
        color: Colors.black,
        fontSize: 20,
        fontWeight: FontWeight.w500),
  );
}

Widget skipButton({onTap, skip = 'SKIP', color = myOrange}) {
  return TextButton(
      onPressed: onTap,
      child: Text(
        skip,
        style: TextStyle(
            fontSize: 13, color: color, decoration: TextDecoration.underline),
      ));
}

Widget myOutlinedButton(
    {required title, required onTap, color = myPrimaryColor}) {
  return Container(
    height: 50,
    width: double.infinity,
    margin: const EdgeInsets.all(10),
    child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
            side: BorderSide(color: color, width: 1),
            foregroundColor: color,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
        child: Text(title)),
  );
}

Widget langButton({required onTap}) {
  return Padding(
    padding: const EdgeInsets.only(right: 10, bottom: 10),
    child: myIconButton(
        onTap: onTap,
        size: 27,
        icon: SvgPicture.asset(
          "assets/icons/UilLanguage.svg",
        )),
  );
}

Widget myIconButton({
  icon,
  color,
  onTap,
  size = 50,
  iconsize = 28,
  radiuspre = 60,
  borderColor = Colors.transparent,
}) {
  return InkWell(
    splashColor: myWhite,
    borderRadius: BorderRadius.circular(size - size * radiuspre / 100),
    onTap: onTap,
    child: Container(
      height: double.parse('$size'),
      width: double.parse('$size'),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(size - size * radiuspre / 100),
        color: color,
      ),
      child: icon,
    ),
  );
}

Widget myBackButton({
  required context,
  color = Colors.transparent,
  iconColor = Colors.black,
  Alignment alignment = Alignment.center,
  size = 50,
  iconsize = 28,
}) {
  return GestureDetector(
    onTap: () {
      Navigator.pop(context);
      debugPrint('back');
    },
    child: Container(
      height: double.parse('$size'),
      width: double.parse('$size'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size - size * 65 / 100),
        color: color,
      ),
      alignment: alignment,
      child: Icon(
        CupertinoIcons.back,
        color: iconColor,
        size: double.parse('$iconsize'),
      ),
    ),
  );
}

RichText priceAndDpriceRichText(
    {required int price,
    required int discountPrice,
    double textsize = 14,
    Color priceColor = myPrimaryColor,
    Color? dicountProcColor}) {
  return RichText(
    textAlign: TextAlign.justify,
    text: TextSpan(
        text: discountPrice > 0 ? '₹ $discountPrice ' : '₹ $price ',
        style: TextStyle(
            fontSize: textsize, color: priceColor, fontWeight: FontWeight.bold),
        children: [
          if (price > discountPrice)
            TextSpan(
                text: '₹ $price',
                style: TextStyle(
                    fontSize: textsize - 2,
                    decoration: TextDecoration.lineThrough,
                    color: priceColor))
        ]),
  ); //51876
}

Widget myStar({rate = true, starSize = 20, starColor = myYellow}) {
  return Padding(
    padding: EdgeInsets.all(double.parse('${starSize / 5}')),
    child: Icon(
      rate ? CupertinoIcons.star_fill : CupertinoIcons.star,
      color: rate ? starColor : myGrey,
      size: double.parse('$starSize'),
    ),
  );
}

Widget myBottomsheetHandle() {
  return Container(
      height: 6,
      width: 40,
      margin: const EdgeInsets.only(top: 5),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8.33),
      ));
}

Widget optionsTap({
  value,
  selected,
  showStar = false,
  double valueSize = 15,
  activeColor = myPrimaryColor,
  padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
}) {
  return Container(
    decoration: BoxDecoration(
        color: value.toString() == selected.toString() ? activeColor : myWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: activeColor)),
    margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
    padding: padding,
    alignment: Alignment.center,
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      if (showStar)
        myStar(
            starColor:
                value.toString() != selected.toString() ? activeColor : myWhite,
            starSize: 13),
      Text(
        value.toString() == 0.toString() ? 'All' : value.toString(),
        style: TextStyle(
            fontSize: valueSize,
            color: value.toString() != selected.toString()
                ? activeColor
                : myWhite),
      ),
    ]),
  );
}

Widget viewAllHeader(
    {label,
    viewAll = 'View All',
    onTap,
    double padding = 5,
    bool showDivider = true,
    double lablesize = 16}) {
  return Padding(
    padding: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: MyboldText(
                text: label,
                size: lablesize,
              ),
            ),
            // const Spacer(),
            if (viewAll != '')
              skipButton(color: myPrimaryColor, skip: viewAll, onTap: onTap)
          ],
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 0.7,
          ),
      ],
    ),
  );
}

Widget myListTileTwo({
  leading = true,
  leadingchild,
  trailing,
  required title,
  titleStyle = const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  onTap,
  height = 85,
  borderradius = 0,
  borderColor = Colors.transparent,
  padding = 10,
  tileColor = myWhite,
  leadingHeight = 50,
  leadingWidth = 0,
  leadingBorderColor = Colors.transparent,
  leadingColor = myPrimaryColor,
  nullHeight = false,
  Widget? subtitle,
  subtitle2,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        color: tileColor,
        borderRadius: BorderRadius.circular(double.parse('$borderradius')),
      ),
      height: nullHeight ? null : double.parse('$height'),
      padding: EdgeInsets.all(double.parse('$padding')),
      child: Row(
        crossAxisAlignment: subtitle2 == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          if (leading)
            mySquareContainer(
                bordercolor: leadingBorderColor,
                height: double.parse('$leadingHeight'),
                width: leadingWidth == 0
                    ? double.parse('$leadingHeight')
                    : double.parse('$leadingWidth'),
                color: leadingColor,
                child: leadingchild),
          const SizedBox(
            width: 10,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: subtitle == null
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceEvenly,
              children: [
                Text(title, style: titleStyle),
                if (nullHeight)
                  const SizedBox(
                    height: 3,
                  ),
                if (subtitle != null) subtitle,
                if (nullHeight)
                  const SizedBox(
                    height: 5,
                  ),
                if (subtitle2 != null) subtitle2,
              ],
            ),
          ),
          Container(
            child: trailing,
          )
        ],
      ),
    ),
  );
}

Widget mySquareContainer(
    {required child,
    height = 50,
    padding = EdgeInsets.zero,
    margin = const EdgeInsets.symmetric(vertical: 0),
    width = double.infinity,
    bordercolor = Colors.transparent,
    radius = 8,
    color = Colors.white}) {
  return Container(
    height: height != 0 ? double.parse('$height') : null,
    width: width != 0 ? double.parse('$width') : null,
    alignment: Alignment.center,
    padding: padding,
    margin: margin,
    decoration: BoxDecoration(
        color: color,
        border: Border.all(color: bordercolor),
        borderRadius: BorderRadius.circular(double.parse('$radius'))),
    child: child,
  );
}

// this is common widget for all bottom sheets header..
class BottomSheetHeader extends StatelessWidget {
  const BottomSheetHeader({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // myBottomsheetHandle(),
        Padding(
            padding: const EdgeInsets.all(15),
            child: MyboldText(
              text: label,
              size: 18,
            )),
        const Divider(
          thickness: 1,
        ),
      ],
    );
  }
}

// this is an adaptive dialoge white is used in whole app at different places
showMyDialoge({
  required context,
  Widget? title,
  required Widget content,
  yes = 'YES',
  no = 'NO',
  onYes,
}) {
  return showDialog(
      barrierDismissible: false,
      useSafeArea: false,
      context: context,
      builder: (context) {
        if (Platform.isIOS) {
          return CupertinoAlertDialog(
            title: title ??
                const Align(
                    alignment: Alignment.topLeft, child: AppLogo(height: 30)),
            content: content == const Text('') ? null : content,
            actions: [
              if (no != '')
                Material(
                  color: Colors.transparent,
                  child: SubmitButton(
                      color: Colors.transparent,
                      borderColor: Colors.transparent,
                      labelColor: myPrimaryColor,
                      onTap: () {
                        Navigator.pop(context);
                      },
                      lable: no),
                ),
              if (yes != '')
                Material(
                  color: Colors.transparent,
                  child: SubmitButton(
                      color: Colors.transparent,
                      borderColor: Colors.transparent,
                      labelColor: myPrimaryColor,
                      onTap: onYes,
                      lable: yes),
                ),
            ],
          );
        } else {
          return AlertDialog(
            alignment: Alignment.center,
            titlePadding: const EdgeInsets.symmetric(horizontal: 20),
            title: title ??
                const Align(
                    alignment: Alignment.topLeft, child: AppLogo(height: 30)),
            content: content == const Text('') ? null : content,
            actions: [
              Row(
                children: [
                  Expanded(
                      flex: 1,
                      child: no == ''
                          ? Container()
                          : SubmitButton(
                              labelsize: 14,
                              height: 35,
                              color: Colors.transparent,
                              labelColor: myPrimaryColor,
                              onTap: () {
                                Navigator.pop(context);
                              },
                              lable: no)),
                  Expanded(
                      flex: 1,
                      child: yes == ''
                          ? Container()
                          : SubmitButton(
                              labelsize: 14,
                              height: 35,
                              onTap: onYes,
                              lable: yes)),
                ],
              )
            ],
          );
        }
      });
}

// this is a loading snackbar you will see it at the login screen when user enter number and press continue it will appear
loadingSnacbar(context) {
  return showDialog(
    barrierDismissible: false,
    useSafeArea: false,
    context: context,
    builder: (ctx) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
            height: 90,
            width: 130,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                // color: myWhite,
                // shape: BoxShape.circle,
                borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                    height: 30, width: 30, child: CircularProgressIndicator()),
                const SizedBox(
                  width: 15,
                ),
                Text(
                  'Please wait...',
                  style: textstyle16,
                )
              ],
            )),
      );
    },
  );
}

// this is a snackbar which used in whole app at different different places
mySnackBar(context, message) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      clipBehavior: Clip.antiAlias,
      duration: const Duration(seconds: 2),
      backgroundColor: myPrimaryColor.withOpacity(0.8),
      content: Text(message)));
}

// this button is used at the app bar trailing button in most of the screens
class MoreOptionButton extends StatelessWidget {
  const MoreOptionButton({
    super.key,
    required this.onTap,
  });

  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 15),
          child: myIconButton(
              onTap: () {
                mySnackBar(context, 'hello');
              },
              radiuspre: 10,
              size: 26,
              icon: const Icon(
                Icons.more_horiz_outlined,
                color: myBlack,
                size: 20,
              ),
              borderColor: myBlack),
        ),
      ],
    );
  }
}

/// This is the logo of app
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.height = 50,
    this.textheight = 0,
    this.showLogo = true,
    this.showText = true,
  });
  final double height;
  final double textheight;
  final bool showLogo;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLogo)
              Image.asset(
                'assets/images/nimo_png.png',
              ),
            if (showText)
              const SizedBox(
                width: 7,
              ),
            if (showText)
              // MyboldText(
              //   text: "NIMO",
              //   size: textheight == 0 ? height / 1.5 : textheight,
              // )

              Text(
                'NIMO',
                style: TextStyle(
                    fontFamily: 'Kodchasan',
                    fontSize: textheight == 0 ? height / 1.5 : textheight,
                    fontWeight: FontWeight.bold),
              )
            // Image.asset(
            //   'assets/icons/nimo_text.png',
            //   height: textheight == 0 ? height / 2 : textheight,
            // ),
          ],
        ),
      ),
    );
  }
}

/// this is a text form field which is used in most of the places in app

class ImageAndTextCard extends StatelessWidget {
  const ImageAndTextCard(
      {super.key,
      required this.image,
      required this.title,
      required this.buttonLabel,
      required this.onTap,
      this.reverse = false,
      this.fullImage = false,
      this.subtitle = '',
      this.isSmall = false,
      this.height = 150});
  final dynamic image;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final double height;
  final bool fullImage;
  final bool reverse;
  final void Function() onTap;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
          height: height,
          width: double.infinity,
          // margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: myBlack45)),
          child: Stack(
            children: [
              Container(
                  height: height,
                  width: double.infinity,
                  alignment: fullImage
                      ? null
                      : reverse
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: fullImage ? null : const EdgeInsets.all(10),
                  child: image != ''
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: image.runtimeType != String
                              ? Image.file(
                                  image,
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  image,
                                  fit: BoxFit.cover,
                                ),
                        )
                      : Container()),
              Container(
                // width: size.width * 0.6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                child: Row(
                  children: [
                    if (reverse) Expanded(flex: 3, child: Container()),
                    Expanded(
                      flex: 8,
                      child: Column(
                        // mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: !reverse
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.end,
                        children: [
                          if (!isSmall)
                            ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: myWhite,
                                    foregroundColor: myBlack,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14)),
                                onPressed: onTap,
                                child: Text(
                                  buttonLabel,
                                  style: const TextStyle(
                                      fontSize: 14, fontFamily: ''),
                                ))
                        ],
                      ),
                    ),
                    if (!reverse) Expanded(flex: 3, child: Container())
                  ],
                ),
              )
            ],
          )),
    );
  }
}

class ImageAndTextCard2 extends StatelessWidget {
  const ImageAndTextCard2(
      {super.key,
      required this.image,
      required this.title,
      required this.buttonLabel,
      required this.onTap,
      this.reverse = false,
      this.fullImage = false,
      this.subtitle = '',
      this.isSmall = false,
      this.height = 150});
  final dynamic image;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final double height;
  final bool fullImage;
  final bool reverse;
  final void Function() onTap;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
              height: height,
              width: double.infinity,
              // margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: myBlack45)),
              child: Stack(
                children: [
                  Container(
                      height: height,
                      width: double.infinity,
                      alignment: fullImage
                          ? null
                          : reverse
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      padding: fullImage ? null : const EdgeInsets.all(10),
                      child: image != ''
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: image.runtimeType != String
                                  ? Image.file(
                                      image,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.network(
                                      image,
                                      fit: BoxFit.cover,
                                    ),
                            )
                          : Container()),
                  Container(
                    // width: size.width * 0.6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                    child: Row(
                      children: [
                        if (reverse) Expanded(flex: 3, child: Container()),
                        Expanded(
                          flex: 8,
                          child: Column(
                            // mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: !reverse
                                ? CrossAxisAlignment.start
                                : CrossAxisAlignment.end,
                            children: [
                              // if (subtitle != '')
                              //   Text(
                              //     subtitle,
                              //     textAlign:
                              //         reverse ? TextAlign.end : TextAlign.start,
                              //     maxLines: isSmall ? 2 : 3,
                              //     style: const TextStyle(
                              //         fontSize: 14,
                              //         fontWeight: FontWeight.w500,
                              //         fontFamily: '',
                              //         color: myWhite),
                              //   ),
                              if (!isSmall)
                                ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: myWhite,
                                        foregroundColor: myBlack,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14)),
                                    onPressed: onTap,
                                    child: Text(
                                      buttonLabel,
                                      style: const TextStyle(
                                          fontSize: 14, fontFamily: ''),
                                    ))
                            ],
                          ),
                        ),
                        if (!reverse) Expanded(flex: 3, child: Container())
                      ],
                    ),
                  )
                ],
              )),
          const SizedBox(
            height: 6,
          ),
          if (title != '')
            Row(
              children: [
                const SizedBox(
                  width: 5,
                ),
                SizedBox(
                  width: 170,
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    maxLines: isSmall ? 1 : null,
                    textAlign: TextAlign.start,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: myBlack),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

Widget showImage(dynamic imagelink, {BoxFit fit = BoxFit.cover}) {
  debugPrint('imageLink Runtype : ${imagelink.runtimeType}');
  if (imagelink == '' || imagelink == null) {
    return FancyShimmerImage(
      imageUrl: imagelink,
      boxFit: fit,
      errorWidget: myErrorImage,
    );
  } else if (imagelink.runtimeType != String) {
    return Image.file(
      imagelink,
      fit: fit,
    );
  } else if (imagelink.toString().contains('http') &&
      imagelink.toString().contains('://')) {
    return FancyShimmerImage(
      imageUrl: imagelink,
      boxFit: fit,
      errorWidget: myErrorImage,
    );
  } else {
    return Image.asset(
      imagelink,
      fit: fit,
    );
  }
}

String myImage({
  required dynamic imageMap,
  firstPrf = 'mob',
  secPrf = 'thumb',
  thirdPrf = 'org',
  myplaceholder = '',
}) {
  if (imageMap.isEmpty || imageMap.runtimeType == String) {
    return myplaceholder;
  } else if (imageMap.toString().contains(firstPrf)) {
    // //print('returning $firstPrf');
    return imageMap[firstPrf];
  } else if (imageMap.toString().contains(secPrf)) {
    // //print('returning $secPrf');
    return imageMap[secPrf];
  } else if (imageMap.toString().contains(thirdPrf)) {
    // //print('returning $thirdPrf');
    return imageMap[thirdPrf];
  } else {
    return myplaceholder;
  }
}
