import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nimo/constant/constants.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/providers/category_provider.dart';
import 'package:nimo/screens/schemes/inside_schemes.dart';
import 'package:provider/provider.dart';

class AllCategoryScreen extends StatefulWidget {
  const AllCategoryScreen({super.key});

  @override
  State<AllCategoryScreen> createState() => _AllCategoryScreenState();
}

class _AllCategoryScreenState extends State<AllCategoryScreen> {
  Future<List<CategoriesModel>> fetchCategory() async {
    debugPrint('fetching Data');
    final catProv = Provider.of<Categories>(context, listen: false);
    await catProv.fetchCategories();
    return catProv.items;
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            appBarColor: myPrimaryColor,
            context: context,
            title: AppLocalizations.of(context)!.allServices,
            leading: false,
            titlecolor: myWhite),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 0),
        child: CustomScrollView(slivers: [
          SliverList(
              delegate: SliverChildListDelegate([
            FutureBuilder(
                future: fetchCategory(),
                builder: (ctx, snapshot) {
                  return snapshot.connectionState == ConnectionState.waiting
                      ? Container(
                          height: 250,
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(),
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  mainAxisExtent: size.width / 4 + 50,
                                  mainAxisSpacing: 10),
                          itemCount: snapshot.data!.length,
                          itemBuilder: (ctx, index) {
                            var item = snapshot.data![index];
                            return GestureDetector(
                              onTap: () async {
                                dynamic update = await Navigator.push(
                                    context,
                                    CupertinoPageRoute(
                                      builder: (ctx) =>
                                          InsideSchemesScreen(category: item),
                                      // CategoryDetails(
                                      //     categoryData: item)
                                    ));

                                if (update == true) {
                                  setState(() {});
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                    border: Border(
                                        bottom: BorderSide(
                                            color: myGrey.withOpacity(0.2)))),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    CircleAvatar(
                                        radius: size.width / 8 - 10,
                                        backgroundColor:
                                            myGrey.withOpacity(0.3),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          child: showImage(
                                              myImage(imageMap: item.image!)),
                                        )),
                                    const SizedBox(
                                      height: 3,
                                    ),
                                    Text(
                                      item.name!,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  ],
                                ),
                              ),
                            );
                          });
                })
          ]))
        ]),
      ),
    );
  }
}

class ServiceCard extends StatefulWidget {
  const ServiceCard({
    super.key,
  });

  @override
  State<ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<ServiceCard> {
  bool liked = false;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: GestureDetector(
        onDoubleTap: () {
          setState(() {
            liked = !liked;
          });
        },
        child: myListTileTwo(
            borderColor: myPrimaryColor.withOpacity(0.3),
            borderradius: 10,
            title: 'Aajeevika',
            subtitle: Text(
              'We also unlock value within our company. We invest in ourselves',
              style: textDesSize14,
            ),
            leading: false,
            trailing: Column(
              children: [
                myIconButton(
                    onTap: () {
                      setState(() {
                        liked = !liked;
                      });
                    },
                    size: 30,
                    icon: liked
                        ? const Icon(
                            Icons.favorite,
                            color: Colors.red,
                          )
                            .animate()
                            .scale(duration: const Duration(milliseconds: 150))
                        : const Icon(
                            Icons.favorite_border,
                          )
                            .animate()
                            .scale(duration: const Duration(milliseconds: 100)))
              ],
            )),
      ),
    );
  }
}
