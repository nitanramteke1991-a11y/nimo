import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter/src/widgets/placeholder.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/screens/profile/profile_screen.dart';
import 'package:nimo/widgets/html_editor.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';

class AcceptCondtionsScreen extends StatefulWidget {
  const AcceptCondtionsScreen({super.key});

  @override
  State<AcceptCondtionsScreen> createState() => _AcceptCondtionsScreenState();
}

class _AcceptCondtionsScreenState extends State<AcceptCondtionsScreen> {
  Map policyData = {};
  bool loading = false;
  bool acceptLoading = false;


  void getData()async {
    setState(() {
      loading = true;
    });
   final autProv = Provider.of<UserAuth>(context,listen: false);
   await autProv.fetchPolicies(context);
   setState(() {
     
   policyData = autProv.aboutData;
   loading = false;
   });
  }

  

  @override
  void initState() {
   getData();
    super.initState();

  }
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: ()async {
        return false;
      },
      child: Scaffold(
        appBar: PreferredSize(preferredSize:const Size.fromHeight(45),child: myAppBar(context: context, title: 'Terms & conditions',leading: false),
        
        ),
        body: loading ? const Center(child: CircularProgressIndicator(),) : MYHtmlEditor(getHtmlText: (value){},
        initialHtmlText: policyData['termsandCondition'],
        readOnly: true,),
    
        bottomNavigationBar: SubmitButton(
          loading: acceptLoading,
          onTap: () async {
         
        final uid = FirebaseAuth.instance.currentUser!.uid;
        setState(() {
          acceptLoading = true;
        });
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'conditionAccepted' : true
      },SetOptions(merge: true));
            setState(() {
              acceptLoading = false;
            });
            Navigator.pop(context);
        }, lable: 'Accept'),
      ),
    );
  }
}