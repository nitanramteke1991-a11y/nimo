import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:provider/provider.dart';

import '../payment/payment_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Widget transectionListTile(transection) {
    return Column(
      children: [
        Container(
          // height: 50,
          color: myGrey.withOpacity(0.3),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
          child: Text(
            transection['date'],
            style: const TextStyle(fontSize: 14),
          ),
        ),
        ListTile(
          leading: CircleAvatar(
            radius: 20,
            child: Text(
              transection['title'][0].toString().toUpperCase(),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          title: Text(transection['title'],
              style: const TextStyle(
                fontSize: 14,
              )),
          subtitle: Text(transection['time'],
              style: const TextStyle(
                fontSize: 14,
              )),
          trailing: Container(
              height: 50,
              width: 80,
              alignment: Alignment.center,
              child: Text(
                transection['isPlus']
                    ? " + ₹${transection['amount']}"
                    : " - ₹${transection['amount']}",
                style: TextStyle(
                    fontSize: 15,
                    color:
                        transection['isPlus'] ? Colors.green : myPrimaryColor),
              )),
        )
      ],
    );
  }

  var walletamount = 0;
  final amountController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final uid = Provider.of<UserProv>(context).currentUserDetails.id;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(45),
        child: myAppBar(context: context, title: ' '),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: myPrimaryColor,
        onPressed: () async {
          await showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text("Add Amount"),
                content: TextFormField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RazorpayPayment(
                            amount: int.parse(amountController.text),
                            addPaymentToWallet: true,
                            application: null,
                          ),
                        ),
                      );
                    },
                    child: const Text("Add"),
                  )
                ],
              );
            },
          );
        },
        label: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, color: Colors.white),
            Text(
              "Add Payment", //"AppLocalizations.of(context)!.addPayment",
              style: TextStyle(fontSize: 17, color: Colors.white),
            ),
          ],
        ),
      ),
      body: SafeArea(
          child:
              // uid == null || uid == ''
              //     ? LoginSignUpScreen(
              //         stage: 1,
              //         skip: false,
              //       )
              //     :
              Container(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: ((context, snapshot) {
            if (snapshot.hasData) {
              final DATA = snapshot.data!.data() as Map;
              WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                setState(() {
                  walletamount = DATA['wallet']['balance'];
                });
              });
            }

            return snapshot.hasError
                ? const Text("No Transaction")
                : Column(
                    children: [
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            Container(
                              height: 170,
                              margin: const EdgeInsets.all(10),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                color: myPrimaryColor,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: 24, left: 24, bottom: 10),
                                    child: Text(
                                      AppLocalizations.of(context)!
                                          .walletbalance,
                                      style: const TextStyle(
                                          fontSize: 17, color: Colors.white),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24),
                                    child: Text(
                                      '₹${walletamount}',
                                      style: const TextStyle(
                                          fontSize: 38,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w100),
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () {
                                      // Navigator.push(
                                      //     context,
                                      //     CupertinoPageRoute(
                                      //         builder: (ctx) =>
                                      //             const EnterAmountScreen()));
                                    },
                                    child: Container(
                                      height: 40,
                                      width: double.infinity,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.3),
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          bottom: Radius.circular(30),
                                        ),
                                      ),
                                      // child: const Text(
                                      //   'ADD MONE',
                                      //   style: TextStyle(
                                      //       fontSize: 15, color: Colors.white),
                                      // ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // MyListTile(
                            //     isIcon: false,
                            //     image: 'assets/icons/reward_icon.png',
                            //     title: 'Rewards',
                            //     subtitle: 'Total 02 Rewards earned',
                            //     subtitleColor: myPrimaryColor,
                            //     onTap: () {
                            //       Navigator.push(
                            //           context,
                            //           CupertinoPageRoute(
                            //               builder: (ctx) => RewardsScreen()));
                            //     }),

                            // Column(
                            //   children: transectionHistory.map((transection) {
                            //     return transectionListTile(transection);
                            //   }).toList(),
                            // )
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.txnHistory,
                              style: TextStyle(fontSize: 17),
                            ),
                            // Spacer(),
                            // Text(
                            //   'Filter',
                            //   style: TextStyle(color: myGrey),
                            // ),
                            // Icon(
                            //   Icons.filter_list_alt,
                            //   color: myGrey,
                            // )
                          ],
                        ),
                      ),
                      SizedBox(
                        child: StreamBuilder(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(uid)
                              .collection('walletTransactions')
                              .orderBy('createdAt', descending: true)
                              .snapshots(),
                          builder: (ctx, snapshot) {
                            // debugPrint(
                            //     "data 1 ${snapshot.data!.docs} : ${snapshot.connectionState}");
                            if (!snapshot.hasData) {
                              return Container(
                                  height: 300,
                                  alignment: Alignment.center,
                                  child: const CircularProgressIndicator());
                            } else if (snapshot.hasError) {
                              return Container(
                                  height: 300,
                                  alignment: Alignment.center,
                                  child: Text(AppLocalizations.of(context)!
                                      .txnNotFound));
                            } else if (snapshot.data!.docs.isNotEmpty) {
                              return Column(
                                children:
                                    snapshot.data!.docs.map((transection) {
                                  return transectionListTile({
                                    'date': DateFormat('dd MMM yyyy').format(
                                        transection['createdAt'].toDate()),
                                    'time': DateFormat("hh:mm a").format(
                                        transection['createdAt'].toDate()),
                                    'amount': transection['amount'],
                                    'title': transection['reason'],
                                    'isPlus': transection['type'] == 'credit'
                                        ? true
                                        : false
                                  });
                                }).toList(),
                              );
                            } else if (snapshot.data!.docs.isEmpty) {
                              return Container(
                                  height: 300,
                                  alignment: Alignment.center,
                                  child: Text(
                                    AppLocalizations.of(context)!
                                        .notransectionMade,
                                    style: const TextStyle(fontSize: 16),
                                  ));
                            } else {
                              return Container();
                            }
                          },
                        ),
                      )
                    ],
                  );
          }),
        ),
      )),
    );
  }
}

// import 'package:app/Providers/auth_provider.dart';
// import 'package:app/Screens/Login_And_SigninScreen/login_signip_screen.dart';
// import 'package:app/Screens/wallet_Tab_screen/AddMoney_enterAmount_Screen.dart';
// import 'package:app/Constant_Widgets/constants.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:provider/provider.dart';

// class WalletScreen extends StatefulWidget {
//   const WalletScreen({super.key});

//   @override
//   State<WalletScreen> createState() => _WalletScreenState();
// }

// class _WalletScreenState extends State<WalletScreen> {
//   Widget transectionListTile(transection) {
//     return Column(
//       children: [
//         Container(
//           // height: 50,
//           color: myGrey.withOpacity(0.3),
//           alignment: Alignment.centerLeft,
//           padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
//           child: Text(
//             transection['date'],
//             style: const TextStyle(fontSize: 14),
//           ),
//         ),
//         ListTile(
//           leading: CircleAvatar(
//             radius: 20,
//             child: Text(
//               transection['title'][0].toString().toUpperCase(),
//               style: const TextStyle(fontSize: 15),
//             ),
//           ),
//           title: Text(transection['title'],
//               style: const TextStyle(
//                 fontSize: 14,
//               )),
//           subtitle: Text(transection['time'],
//               style: const TextStyle(
//                 fontSize: 14,
//               )),
//           trailing: Container(
//               height: 50,
//               width: 80,
//               alignment: Alignment.center,
//               child: Text(
//                 transection['isPlus']
//                     ? " + ₹${transection['amount']}"
//                     : " - ₹${transection['amount']}",
//                 style: TextStyle(
//                     fontSize: 15,
//                     color: transection['isPlus'] ? myGreen : myPrimaryColor),
//               )),
//         )
//       ],
//     );
//   }

//   var Walletamount = 0;

//   @override
//   Widget build(BuildContext context) {
//     final uid = Provider.of<Auth>(context).CurrentUserDetails.UID;

//     return Scaffold(
//       body: SafeArea(
//           child: uid == ''
//               ? LoginSignUpScreen(
//                   stage: 1,
//                   skip: false,
//                 )
//               : Container(
//                   child: StreamBuilder<DocumentSnapshot>(
//                     stream: FirebaseFirestore.instance
//                         .collection('users')
//                         .doc(uid)
//                         .snapshots(),
//                     builder: ((context, snapshot) {
//                       if (snapshot.hasData) {
//                         final DATA = snapshot.data!.data() as Map;
//                         WidgetsBinding.instance
//                             .addPostFrameCallback((timeStamp) {
//                           setState(() {
//                             Walletamount = DATA['wallet']['balance'];
//                           });
//                         });
//                       }

//                       return snapshot.hasError
//                           ? const CircularProgressIndicator()
//                           : SingleChildScrollView(
//                               child: Column(
//                                 children: [
//                                   Container(
//                                     height: 170,
//                                     margin: const EdgeInsets.all(10),
//                                     width: double.infinity,
//                                     decoration: BoxDecoration(
//                                         borderRadius: BorderRadius.circular(30),
//                                         color: myPrimaryColor),
//                                     child: Column(
//                                       crossAxisAlignment:
//                                           CrossAxisAlignment.start,
//                                       children: [
//                                         const Padding(
//                                           padding: EdgeInsets.only(
//                                               top: 24, left: 24, bottom: 10),
//                                           child: Text(
//                                             'Wallet Balance',
//                                             style: TextStyle(
//                                                 fontSize: 17,
//                                                 color: Colors.white),
//                                           ),
//                                         ),
//                                         Padding(
//                                           padding: const EdgeInsets.symmetric(
//                                               horizontal: 24),
//                                           child: Text(
//                                             '₹$Walletamount',
//                                             style: const TextStyle(
//                                                 fontSize: 38,
//                                                 color: Colors.white,
//                                                 fontWeight: FontWeight.w100),
//                                           ),
//                                         ),
//                                         const Spacer(),
//                                         GestureDetector(
//                                           onTap: () {
//                                             Navigator.push(
//                                                 context,
//                                                 CupertinoPageRoute(
//                                                     builder: (ctx) =>
//                                                         const EnterAmountScreen()));
//                                           },
//                                           child: Container(
//                                             height: 40,
//                                             width: double.infinity,
//                                             alignment: Alignment.center,
//                                             decoration: BoxDecoration(
//                                                 color: Colors.black
//                                                     .withOpacity(0.3),
//                                                 borderRadius:
//                                                     const BorderRadius.vertical(
//                                                         bottom: Radius.circular(
//                                                             30))),
//                                             child: const Text(
//                                               'ADD MONEY',
//                                               style: TextStyle(
//                                                   fontSize: 15,
//                                                   color: Colors.white),
//                                             ),
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                   // MyListTile(
//                                   //     isIcon: false,
//                                   //     image: 'assets/icons/reward_icon.png',
//                                   //     title: 'Rewards',
//                                   //     subtitle: 'Total 02 Rewards earned',
//                                   //     subtitleColor: myPrimaryColor,
//                                   //     onTap: () {
//                                   //       Navigator.push(
//                                   //           context,
//                                   //           CupertinoPageRoute(
//                                   //               builder: (ctx) => RewardsScreen()));
//                                   //     }),
//                                   Padding(
//                                     padding: const EdgeInsets.all(10),
//                                     child: Row(
//                                       crossAxisAlignment:
//                                           CrossAxisAlignment.end,
//                                       children: const [
//                                         Text(
//                                           'Transaction history',
//                                           style: TextStyle(fontSize: 17),
//                                         ),
//                                         // Spacer(),
//                                         // Text(
//                                         //   'Filter',
//                                         //   style: TextStyle(color: myGrey),
//                                         // ),
//                                         // Icon(
//                                         //   Icons.filter_list_alt,
//                                         //   color: myGrey,
//                                         // )
//                                       ],
//                                     ),
//                                   ),
//                                   Container(
//                                     child: StreamBuilder(
//                                       stream: FirebaseFirestore.instance
//                                           .collection('userWalletTxns')
//                                           .where('user.id', isEqualTo: uid)
//                                           .orderBy('createdAt',
//                                               descending: true)
//                                           .snapshots(),
//                                       builder: (ctx, snapshot) {
//                                         return !snapshot.hasData
//                                             ? const CircularProgressIndicator()
//                                             : Column(
//                                                 children: snapshot.data!.docs
//                                                     .map((transection) {
//                                                   return transectionListTile({
//                                                     'date': DateFormat(
//                                                             'dd MMM yyyy')
//                                                         .format(transection[
//                                                                 'createdAt']
//                                                             .toDate()),
//                                                     'time':
//                                                         DateFormat("hh:mm a")
//                                                             .format(transection[
//                                                                     'createdAt']
//                                                                 .toDate()),
//                                                     'amount':
//                                                         transection['amount'],
//                                                     'title':
//                                                         transection['reason'],
//                                                     'isPlus': transection[
//                                                                 'txnType'] ==
//                                                             'credit'
//                                                         ? true
//                                                         : false
//                                                   });
//                                                 }).toList(),
//                                               );
//                                       },
//                                     ),
//                                   )
//                                   // Column(
//                                   //   children: transectionHistory.map((transection) {
//                                   //     return transectionListTile(transection);
//                                   //   }).toList(),
//                                   // )
//                                 ],
//                               ),
//                             );
//                     }),
//                   ),
//                 )),
//     );
//   }
// }
