import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

// Model Class for categories

class CategoriesModel {
  String? id;
  String? name;
  bool? active;
  DateTime? createdAt;

  Map? image;

  CategoriesModel(
      {this.id, this.name, this.active, this.createdAt, this.image});

  CategoriesModel.queryDocJson(QueryDocumentSnapshot doc) {
    var json = doc.data();
    id = doc.id;
    name = doc['name'];
    active = json.toString().contains('active:') ? doc['active'] : false;
    createdAt = doc['createdAt'].toDate();

    image = doc['image'];
  }
  CategoriesModel.docJson(DocumentSnapshot doc) {
    var json = doc.data();
    id = doc.id.toString().trim();
    name = doc['name'];
    active = json.toString().contains('active:') ? doc['active'] : false;
    createdAt = doc['createdAt'].toDate();

    image = doc['image'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['name'] = name;
    data['active'] = active;
    data['createdAt'] = createdAt;
    data['id'] = id;
    data['image'] = image;

    return data;
  }
}

// Provider Class for categories
class Categories extends ChangeNotifier {
  List<CategoriesModel> _items = [];
  List<CategoriesModel> get items {
    return [..._items];
  }

  Future<void> fetchCategories() async {
    List<CategoriesModel> fetcheddata = [];
    await FirebaseFirestore.instance
        .collection('categories')
        .where('active', isEqualTo: true)
        .orderBy('createdAt',
            descending: true) // Sort by createdAt, latest first
        .get()
        .then((query) {
      final catData = query.docs;
      debugPrint("categories: ${catData.length}");
      for (var item in catData) {
        fetcheddata.add(CategoriesModel.queryDocJson(item));
      }

      _items = fetcheddata;
    });
    notifyListeners();
  }

  Future<void> uploadCategory(CategoriesModel category) async {
    await FirebaseFirestore.instance
        .collection("categories")
        .doc(category.id)
        .set(category.toJson());
  }

  Future<void> deleteCategory(categoryId) async {
    await FirebaseFirestore.instance
        .collection('categories')
        .doc(categoryId)
        .delete();
  }
}
// Map category  = {
//   'name' : 'string',
//   'active': true,
//   'available' : true,
//   'createdAt': '',
//   'image' : {},
// },