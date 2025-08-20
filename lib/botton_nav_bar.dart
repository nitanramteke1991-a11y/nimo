import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/main.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/screens/home/home_screen.dart';
import 'package:nimo/screens/menu/menu.dart';
import 'package:nimo/screens/news/news_screen.dart';
import 'package:nimo/screens/news/news_screen_admin.dart';
import 'package:nimo/screens/policies/accept_conditions.dart';
import 'package:nimo/screens/profile/profile_screen.dart';
import 'package:nimo/screens/category/all_category_screen.dart';
import 'package:provider/provider.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({super.key});

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  final auth = FirebaseAuth.instance.currentUser!.uid;
  Future<void> uploadUserDataFirstTime() async {
    final userAuth = Provider.of<UserAuth>(context, listen: false);
    debugPrint('is new user : ${userAuth.isThisNewUser}');
    if (userAuth.isThisNewUser) {
      await userAuth.uploadAuthDetails(
          userAuth.loginPhoneNumber, userAuth.isThisNewUser);
      await userAuth.processReferralCode(userAuth.loginreferalCode, auth);
    } else {
      final referralCode = generateReferralCode();
      await userAuth.addReferralDetails(auth, referralCode, '0');
    }
  }

  Future<void> fetchuserData(context) async {
    final user = Provider.of<UserProv>(context, listen: false);

    await user.getuserDetails();
    debugPrint(user.currentUserDetails.conditionAccepted.toString());
    // if (user.currentUserDetails.conditionAccepted != true) {
    //   Navigator.push(context, CupertinoPageRoute(
    //     builder: (context) {
    //       return AcceptCondtionsScreen();
    //     },
    //   ));
    // }
  }

  List navBaricons = [
    {
      'icon': 'assets/icons/home.svg',
      'label': 'Home',
    },
    {
      'icon': 'assets/icons/grid.svg',
      'label': 'Grid',
    },
    {
      'icon': 'assets/icons/menu.svg',
      'label': 'Menu',
    },
    {
      'icon': 'assets/icons/WhhNews.svg',
      'label': 'News',
    },
    {
      'icon': 'assets/icons/acc.svg',
      'label': 'Account',
    },
  ];

  List tabs = [
    const HomeScreen(),
    const AllCategoryScreen(),
    const MenuScreen(),
    const NewsScreen(),
    const UserProfile()
  ];

  int selectedIndex = 0;
  String selectedTab = 'Home';

  iniData(context) async {
    await uploadUserDataFirstTime();
    await fetchuserData(context);
  }

  @override
  void initState() {
    iniData(context);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
        body: tabs[selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: myPrimaryColor,
            elevation: 5,
            onTap: (index) {
              setState(() {
                selectedIndex = index;
                selectedTab = navBaricons.elementAt(index)['label'];
              });
            },
            currentIndex: selectedIndex,
            unselectedItemColor: myGrey,
            fixedColor: myWhite,
            items: navBaricons.map((icon) {
              bool isSelected = selectedTab == icon['label'];
              return BottomNavigationBarItem(
                  backgroundColor: Colors.white,
                  icon: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: SizedBox(
                        height: 20,
                        child: SvgPicture.asset(
                          icon['icon'],
                          colorFilter: ColorFilter.mode(
                              isSelected ? myWhite : myWhite.withOpacity(0.4),
                              BlendMode.srcIn),
                        )),
                  ),
                  label: '');
            }).toList()));
  }
}
