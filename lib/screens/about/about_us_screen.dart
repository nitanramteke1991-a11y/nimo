import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter/src/widgets/placeholder.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/feedback/feedback_screen.dart';

class AboutUSScreen extends StatefulWidget {
  const AboutUSScreen({super.key});

  @override
  State<AboutUSScreen> createState() => _AboutUSScreenState();
}

class _AboutUSScreenState extends State<AboutUSScreen> {
  String? storeData;

  Future<void> getStoreData(context) async {
    loadingSnacbar(context);
    try {
      await FirebaseFirestore.instance
          .collection('settings')
          .doc('about')
          .get()
          .then((value) async {
        debugPrint('store data : ${value.data()}');
        setState(() {
          storeData = (value.data()?['aboutus'] ?? {}) as String;
        });
        debugPrint('store data : $storeData');
        Navigator.pop(context);
      });
    } catch (e) {
      Navigator.pop(context);
    }
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      getStoreData(context);
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(45),
        child: myAppBar(context: context, title: ' '),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                const AppLogo(),
                const SizedBox(
                  height: 20,
                ),
                SizedBox(
                  height: 30,
                  child: SvgPicture.asset(
                    'assets/icons/logo_text.svg',
                    color: myPrimaryColor,
                  ),
                ),
                // Padding(
                //   padding: const EdgeInsets.all(8.0),
                //   child: myListTileTwo(

                //     onTap: () {
                //       // launchUrl(Uri.parse('tel:${storeData['phoneNo']}'));
                //       showModalBottomSheet(context: context, builder: (context) {
                //          return FeedBackScreen();
                //       },);
                //     },
                //     tileColor: myPrimaryColor,
                //     height: 50,

                //     borderradius: 10,
                //     leadingchild: const Icon(
                //       Icons.star,
                //       color: myWhite,
                //     ),
                //     title: 'Add Review',
                //     titleStyle: const TextStyle(
                //         fontSize: 15,
                //         fontWeight: FontWeight.bold,
                //         color: myWhite),
                //   ),
                // ),
                if (storeData != null) Html(data: storeData)
              ],
            ),
          ),
        ],
      ),
    );
  }
}
