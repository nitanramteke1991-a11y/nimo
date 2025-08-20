import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nimo/constant/constants.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpCenter extends StatefulWidget {
  const HelpCenter({super.key});
  static const route = '/helpcenter';

  @override
  State<HelpCenter> createState() => _HelpCenterState();
}

class _HelpCenterState extends State<HelpCenter> {
  Map storeData = {};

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
          storeData = (value.data()?['contact'] ?? {}) as Map;
        });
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
      appBar: PreferredSize(preferredSize: Size.fromHeight(45),child: myAppBar(context: context, title: ' '),),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                const AppLogo(
                 
                ),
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
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: myListTileTwo(
                    
                    onTap: () {
                      launchUrl(Uri.parse('tel:${storeData['phoneNo']}'));
                    },
                    tileColor: myPrimaryColor,
                    height: 50,
                  
                    borderradius: 10,
                    leadingchild: const Icon(
                      Icons.call,
                      color: myWhite,
                    ),
                    title: 'Call Support',
                    titleStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: myWhite),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: myListTileTwo(
                    onTap: () {
                      launchUrl(Uri.parse('mailto:${storeData['emailId']}'));
                    },
                    // tileColor: myprimaryColor,
                    borderColor: myPrimaryColor,
                    height: 50,
                    // margin: const EdgeInsets.fromLTRB(50, 10, 50, 10),
                    borderradius: 10,
                    leadingchild: const Icon(
                      Icons.email,
                      color: myWhite,
                    ),
                    title: 'E-mail',
                    titleStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: myPrimaryColor),
                  ),
                ),

                Container(
                  padding: const  EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: Text(storeData['message'] ?? '',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15,color: myPrimaryColor,decoration: TextDecoration.underline),))
              ],
            ),
          ),
          if (storeData['emailId'] != null)
            Container(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                 if(storeData['emailId'].isNotEmpty) 
                 const Icon(
                    Icons.email,
                    color: myPrimaryColor,
                  ),
                  const SizedBox(
                    width: 5,
                  ),
                  Text(
                    '${storeData['emailId']}',
                  )
                ],
              ),
            )
        ],
      ),
    );
  }
}
