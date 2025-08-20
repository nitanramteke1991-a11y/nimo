import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';

import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:nimo/screens/application/application_status.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class AllApplicationsScreen extends StatefulWidget {
  const AllApplicationsScreen({super.key});

  @override
  State<AllApplicationsScreen> createState() => _AllApplicationsScreenState();
}

class _AllApplicationsScreenState extends State<AllApplicationsScreen> {
  List<ApplicationModal> applications = [];
  List<ApplicationModal> filterapplications = [];

  bool loading = false;
  Future<void> fetchApplications() async {
    setState(() {
      loading = true;
    });
    await Provider.of<Applications>(context, listen: false)
        .fetchApplications()
        .then((value) {
      setState(() {
        applications = value;
      });
    });
    filterApplications();
  }

  @override
  void initState() {
    fetchApplications().then((value) {
      setState(() {
        loading = false;
      });
    });
    super.initState();
  }

  String applicationsStatus(StatusSummary summary) {
    if (summary.approved!['status']) {
      return "Approved";
    } else if (summary.assigned!['status']) {
      return "Assigned";
    } else {
      return 'Pending';
    }
  }

  void filterApplications() {
    // applicationStatus status = selectedIndex == 0
    //     ? applicationStatus.pending
    //     : selectedIndex == 1
    //         ? applicationStatus.assigned
    //         : selectedIndex == 2
    //             ? applicationStatus.apporved
    //             : applicationStatus.pending;
    List<ApplicationModal> filteredApplications = [];
    List<ApplicationModal> allApplications = applications;
    debugPrint('selected Index : $selectedIndex');
    if (selectedIndex == 1) {
      filteredApplications = applications
          .where((element) => (element.status ?? '') == 'completed')
          .toList();
    } else {
      filteredApplications = applications
          .where((element) => (element.status ?? '') != 'completed')
          .toList();
    }
    setState(() {
      filterapplications = filteredApplications;
    });
  }

  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    List myTabs = ['Orders', 'History'];
    String selectedTab = myTabs[selectedIndex];
    return Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(
              context: context,
              title: AppLocalizations.of(context)!.myApplications,
              trailing: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: langButton(onTap: () {
                    openLanguageSheet(context);
                  })))),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: CustomScrollView(slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: myPrimaryColor.withOpacity(0.1),
              ),
              child: const TextField(
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: Icon(CupertinoIcons.search))),
            ),
            const SizedBox(
              height: 25,
            ),
            DefaultTabController(
                length: 2,
                child: TabBar(
                  indicatorColor: myTranspsarent,
                  labelPadding: EdgeInsets.zero,
                  onTap: (index) {
                    setState(() {
                      selectedIndex = index;
                    });
                    filterApplications();
                  },
                  tabs: myTabs.map((tab) {
                    return Container(
                      height: 60,
                      alignment: Alignment.center,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                          color: selectedTab == tab
                              ? myPrimaryColor.withOpacity(0.1)
                              : myWhite,
                          borderRadius: BorderRadius.circular(5),
                          boxShadow: [
                            BoxShadow(
                                color: myGrey.withOpacity(0.2),
                                blurRadius: 10,
                                spreadRadius: 1)
                          ]),
                      child: Text(
                        tab,
                        textAlign: TextAlign.center,
                        style: textstyle15,
                      ),
                    );
                  }).toList(),
                )),
            if (loading)
              Container(
                height: 300,
                alignment: Alignment.center,
                child: const CircularProgressIndicator(),
              ),
            if (!loading && filterapplications.isEmpty)
              Container(
                height: 300,
                alignment: Alignment.center,
                child: Text(AppLocalizations.of(context)!.noAccountFound),
              ),
            if (!loading && filterapplications.isNotEmpty)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filterapplications.length,
                itemBuilder: (ctx, index) {
                  var item = filterapplications[index];
                  String status = applicationsStatus(item.statusSummary!);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 24, 6, 0),
                              child: Text(
                                DateFormat('hh:mm a').format(item.createdAt!),
                              ),
                            ),
                            const Text('-------------'),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 5, 6, 0),
                              child: Text(
                                DateFormat('dd MMM yyyy')
                                    .format(item.createdAt!),
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: myPrimaryColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MyboldText(
                                  text: item.service![0].name!,
                                  color: myWhite,
                                  size: 17,
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                Text(
                                  "${AppLocalizations.of(context)!.status} : $status",
                                  style: TextStyle(
                                      color: myWhite.withOpacity(0.6),
                                      fontSize: 13),
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                Row(
                                  children: [
                                    if (item.manager != null)
                                      const CircleAvatar(
                                        radius: 14,
                                        backgroundColor: myPrimaryColor,
                                        child: Icon(
                                          CupertinoIcons.person,
                                          color: myWhite,
                                          size: 20,
                                        ),
                                      ),
                                    if (item.manager != null)
                                      const SizedBox(
                                        width: 2,
                                      ),
                                    if (item.manager != null)
                                      SizedBox(
                                        width: 90,
                                        child: Text(
                                          item.manager!.name!,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: myWhite, fontSize: 10),
                                        ),
                                      ),
                                    const Spacer(),
                                    SubmitButton(
                                      width: 80,
                                      height: 40,
                                      color: myWhite,
                                      labelColor: myBlack,
                                      onTap: () {
                                        debugPrint('${item.id}');
                                        Navigator.push(
                                            context,
                                            CupertinoPageRoute(
                                                builder: (ctx) =>
                                                    ApplicationStatusScreen(
                                                      application: item,
                                                    )));
                                      },
                                      lable: selectedIndex == 0
                                          ? AppLocalizations.of(context)!
                                              .checkNow
                                          : "Download",
                                      labelsize: 12,
                                    )
                                  ],
                                )
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              )
          ]))
        ]),
      ),
    );
  }
}
