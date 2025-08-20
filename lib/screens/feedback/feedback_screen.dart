import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/widgets/submit_button.dart';
// import 'package:techranj/constants/constants.dart';
// import 'package:techranj/models/products_model.dart';
// import 'package:techranj/providers/orders_provider.dart';
// import 'package:techranj/widgets/submit_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// import 'package:techranj/widgets/widget_components.dart';

class FeedBackScreen extends StatefulWidget {
  FeedBackScreen(
      { this.isbottomSheet = true, super.key});
 
  bool isbottomSheet;

  @override
  State<FeedBackScreen> createState() => _FeedBackScreenState();
}

class _FeedBackScreenState extends State<FeedBackScreen> {
  var selectedStar = 0.0;
  final TextEditingController _rateController = TextEditingController();
  List<String> review = [
    '',
    'Terrible 😡',
    'Bad 👎',
    'Average 😐',
    'Good 👍',
    'Excellent 👌'
  ];

  bool loading = false;

  void submitFeedBack(context) async {
   loadingSnacbar(context);
   final userProv = Provider.of<UserProv>(context,listen: false);
   await FirebaseFirestore.instance.collection('appRating').add({
    "createdAt" : DateTime.now(),
    "user":{
      "id":userProv.currentUserDetails.id,
      "name":userProv.currentUserDetails.name
    },
    "value": selectedStar,
    "review": _rateController.text.isEmpty ? review[selectedStar.toInt()] : _rateController.text,

   });
   Navigator.pop(context);
   Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return SizedBox(
      height: widget.isbottomSheet ? size.height * .7 : null,
      child: Scaffold(
          // backgroundColor: Colors.white,
          body: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              children: [
                if (widget.isbottomSheet)
                  const SizedBox(
                    height: 10,
                  ),
                Padding(
                  padding: EdgeInsets.all(widget.isbottomSheet ? 2 : 10),
                  child: myAppBar(
                      context: context,
                      title: 'Review',
                      leading: !widget.isbottomSheet,
                      trailing: Row(
                        children: [
                          if (widget.isbottomSheet)
                            myIconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: myBlack,
                                ),
                                size: 40,
                                //color: myGrey.withOpacity(0.2)
                                onTap: () {
                                  Navigator.pop(context);
                                }),
                          const SizedBox(
                            width: 20,
                          )
                        ],
                      )),
                ),

                const Padding(
                  padding: EdgeInsets.all(10),
                  child: Text(
                    'How would you rate this product ?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21),
                  ),
                ),

                RatingBar.builder(
                    allowHalfRating: false,
                    initialRating: 0,
                    itemBuilder: (context, _) => const Icon(
                          Icons.star,
                          color: Colors.amber,
                        ),
                    onRatingUpdate: (value) {
                      setState(() {
                        selectedStar = value;
                      });
                    }),
                // Container(
                //   height: 70,
                //   width: size.width,
                //   alignment: Alignment.center,
                //   child: ListView.builder(
                //     scrollDirection: Axis.horizontal,
                //     itemCount: 6,
                //     shrinkWrap: true,
                //     itemBuilder: (ctx, index) {
                //       return index == 0
                //           ? Container()
                //           : GestureDetector(
                //               onTap: () {
                //                 setState(() {
                //                   selectedStar = index;
                //                 });
                //               },
                //               child: MyStar(
                //                   starSize: 30.0,
                //                   rate: index <= selectedStar ? true : false));
                //     },
                //   ),
                // ),
                const SizedBox(height: 10),
                Text(
                  review[int.parse(selectedStar.toStringAsFixed(0))],
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(height: 20),
                Container(
                  height: 150,
                  width: double.infinity,
                  margin: const EdgeInsets.all(18),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: myGrey.withOpacity(0.2)),
                  child: TextField(
                    controller: _rateController,
                    textInputAction: TextInputAction.newline,
                    maxLines: 10,
                    decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Tell us how we can improve'),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SubmitButton(
              loading: loading,
              tapable: selectedStar > 0.0,
              onTap: () {
                // //print(selectedStar);
                
                submitFeedBack(context);
              },
              lable: 'Submit Feedback',
              margin: 15)),
    );
  }
}
