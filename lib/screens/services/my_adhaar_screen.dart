import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:nimo/constant/constants.dart';
// import 'package:nimo/screens/forms/retrieve_eid_Aadhaar_form.dart';

import 'package:nimo/screens/languages/open_language_bs.dart';

import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MyAdhaarScreen extends StatelessWidget {
  const MyAdhaarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.myadhaar,
            trailing: langButton(onTap: () {
              openLanguageSheet(context);
            })),
      ),
      body: CustomScrollView(
        slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            const AdhaarCardTile(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
              child: Text(
                AppLocalizations.of(context)!.generalservices,
                style: boldtextstyle20,
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 10,
              itemBuilder: (ctx, index) {
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  child: GestureDetector(
                    onTap: () {
                      // Navigator.push(
                      //     context,
                      //     CupertinoPageRoute(
                      //         builder: (ctx) => const RetrieveEIDAdhaarForm()));
                    },
                    child: myListTileTwo(
                        nullHeight: true,
                        leadingHeight: 90,
                        borderradius: 8,
                        borderColor: myPrimaryColor.withOpacity(0.5),
                        leadingColor: myTranspsarent,
                        leadingchild: Image.asset('assets/icons/eid.png'),
                        title: 'Retrieve EID/Aadhaar Number',
                        titleStyle: boldtextstyle14,
                        subtitle: Text(
                          'We also unlock value within our company. We invest in ourselves',
                          style: textDesSize14,
                        ),
                        trailing: const Icon(
                          Icons.info_outline,
                          size: 20,
                        )),
                  ),
                );
              },
            )
          ]))
        ],
      ),
    );
  }
}

class AdhaarCardTile extends StatelessWidget {
  const AdhaarCardTile({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(15),
      decoration: BoxDecoration(boxShadow: [
        BoxShadow(
            color: myGrey.withOpacity(0.2), spreadRadius: 1, blurRadius: 20)
      ]),
      child: myListTileTwo(
          nullHeight: true,
          leadingHeight: 90,
          borderradius: 10,
          leadingColor: myTranspsarent,
          leadingchild: Image.asset('assets/icons/adhaar_logo.png'),
          title: AppLocalizations.of(context)!.adhaarCard,
          titleStyle: boldtextstyle17,
          subtitle:
              const Text("Unique Identification Authority of India (UIDAI)")),
    );
  }
}
