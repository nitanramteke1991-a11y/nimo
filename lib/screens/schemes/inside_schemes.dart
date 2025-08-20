import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/category_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/screens/languages/open_language_bs.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/screens/schemes/scheme_details_screen.dart';
import 'package:provider/provider.dart';

class InsideSchemesScreen extends StatefulWidget {
  const InsideSchemesScreen({required this.category, super.key});
  final CategoriesModel category;

  @override
  State<InsideSchemesScreen> createState() => _InsideSchemesScreenState();
}

class _InsideSchemesScreenState extends State<InsideSchemesScreen> {
  bool loading = false;
  List<ServiceModel> services = [];
  Future<void> fetchServicesByCategory() async {
    setState(() {
      loading = true;
    });
    try {
      await Provider.of<Services>(context, listen: false)
          .fetchServiceByCategory(widget.category.id)
          .then((value) {
        setState(() {
          services = value;
          loading = false;
        });
      });
    } catch (e) {
      debugPrint(
          "error found while fetching sevices at fetchServicesByCategory() / inside_schemes.dart \nerror : $e");
      setState(() {
        loading = true;
      });
    }
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchServicesByCategory();
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: myAppBar(
              context: context,
              title: " ",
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
            MyboldText(
              text:
                  AppLocalizations.of(context)!.wefoundScheme(services.length),
              size: 17,
            ),
            const SizedBox(
              height: 10,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: services.length,
              itemBuilder: (ctx, index) {
                var item = services[index];
                return SchemeCard(
                  service: item,
                  categoryName: widget.category.name!,
                );
              },
            )
          ]))
        ]),
      ),
    );
  }
}
