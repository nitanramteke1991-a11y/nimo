import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/category_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:provider/provider.dart';

class CategoryDetails extends StatefulWidget {
  const CategoryDetails({required this.categoryData, super.key});
  final CategoriesModel categoryData;

  @override
  State<CategoryDetails> createState() => _CategoryDetailsState();
}

class _CategoryDetailsState extends State<CategoryDetails> {
  void deleteCategory(catId) async {
    showMyDialoge(
        context: context,
        content: const Text('Do you want to delete this category ?'),
        onYes: () async {
          loadingSnacbar(context);
          await Provider.of<Categories>(context, listen: false)
              .deleteCategory(catId)
              .then((value) {
            Navigator.pop(context);
            Navigator.pop(context);
            Navigator.pop(context, true);
            mySnackBar(context, 'Category delete successfully !');
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    final servProv = Provider.of<Services>(context);
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(55),
        child: myAppBar(context: context, title: " "),
      ),
      body: SingleChildScrollView(
          child: Column(
        children: [
          const SizedBox(
            height: 10,
          ),
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 50,
                  child: SizedBox(
                    height: 100,
                    width: 100,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: Image.network(widget.categoryData.image!['org'],
                          fit: BoxFit.cover),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 15,
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MyboldText(text: widget.categoryData.name!),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        myIconButton(
                            onTap: () {
                              deleteCategory(widget.categoryData.id);
                            },
                            size: 30,
                            radiuspre: 85,
                            icon: const Icon(
                              CupertinoIcons.delete,
                              size: 16,
                            ),
                            borderColor: myGrey),
                        const SizedBox(
                          width: 7,
                        ),
                        myIconButton(
                            onTap: () async {},
                            size: 30,
                            radiuspre: 85,
                            icon: const Icon(
                              CupertinoIcons.pencil,
                              size: 16,
                            ),
                            borderColor: myGrey)
                      ],
                    )
                  ],
                )
              ],
            ),
          ),
          const Divider(
            thickness: 1,
          ),
          FutureBuilder(
              future: servProv.fetchService(),
              builder: (ctx, snapshot) {
                return snapshot.connectionState == ConnectionState.waiting
                    ? Container(
                        height: 200,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: snapshot.data!.length,
                        itemBuilder: (ctx, index) {
                          var item = snapshot.data![index];
                          return myListTileTwo(
                            onTap: () {
                              debugPrint('service Id : ${item.eligibility}');
                            },
                            leadingColor: myTranspsarent,
                            leadingchild: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: showImage(myImage(
                                  imageMap: item.images!.isNotEmpty
                                      ? item.images![0]
                                      : '')),
                            ),
                            title: item.name,
                          );
                        });
              })
        ],
      )),
    );
  }
}
