import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

class BannerModel {
  String? id;
  DateTime? createdAt;
  String? title;
  String? subtitle;
  String? categoryId;
  Map? image;
  Links? links;
  Ui? ui;

  BannerModel(
      {this.createdAt,
      this.id,
      this.title,
      this.subtitle,
      this.image,
      this.links,
      this.categoryId,
      this.ui});

  BannerModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    createdAt = json['createdAt'].toDate();
    title = json['title'];
    subtitle = json['subtitle'];
    image = json['image'];
    categoryId = json['categoryId'];
    links = json['links'] != null ? Links.fromJson(json['links']) : null;
    ui = json['ui'] != null ? Ui.fromJson(json['ui']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id.toString().trim();
    data['createdAt'] = createdAt;
    data['title'] = title;
    data['categoryId'] = categoryId;
    data['subtitle'] = subtitle;
    if (image != null) {
      data['image'] = image;
    }
    if (links != null) {
      data['links'] = links!.toJson();
    }
    if (ui != null) {
      data['ui'] = ui!.toJson();
    }
    return data;
  }
}

class Links {
  String? type;
  List<dynamic>? id;

  Links({this.type, this.id});

  Links.fromJson(Map<String, dynamic> json) {
    type = json['type'];
    id = json['id'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['type'] = type;
    data['id'] = id;
    return data;
  }
}

class Ui {
  bool? reverse;
  bool? fullImage;

  Ui({this.reverse, this.fullImage});

  Ui.fromJson(Map<String, dynamic> json) {
    reverse = json['reverse'];
    fullImage = json['fullImage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['reverse'] = reverse;
    data['fullImage'] = fullImage;
    return data;
  }
}

class Banners with ChangeNotifier {
  List<BannerModel> _items = [];
  List<BannerModel> get items {
    _items.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
    return [..._items];
  }

  List<BannerModel> _slidableBanner = [];
  List<BannerModel> get slidableBanner {
    return [..._slidableBanner];
  }

  List _bannerCat = [];
  List get bannerCat {
    return [..._bannerCat];
  }

  Future<void> uploadBanner(BannerModel banner) async {
    // String bannerId = FirebaseFirestore.instance.collection('banners').doc().id;

    await FirebaseFirestore.instance
        .collection('banners')
        .doc(banner.id.toString().trim())
        .set(banner.toJson());
    await fetchBanner();
  }

  Future<void> deleteBanner(bannerId) async {
    debugPrint('banner Id $bannerId');
    await FirebaseFirestore.instance
        .collection('banners')
        .doc(bannerId.toString().trim())
        .delete();
    await fetchBanner();
  }

  Future<List<BannerModel>> fetchBanner() async {
    List<BannerModel> fetchdata = [];

    await FirebaseFirestore.instance
        .collection('banners')
        .where('isSlidable', isNotEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get()
        .then((value) {
      for (var item in value.docs) {
        fetchdata.add(BannerModel.fromJson(item.data()));
      }
    });

    _items = fetchdata;
    //  notifyListeners();
    return fetchdata;
  }

  Future<List> fetchBannerCat() async {
    List fetchdata = [];
    await FirebaseFirestore.instance
        .collection('bannerCategories')
        .orderBy('createdAt', descending: true)
        .get()
        .then((value) async {
      for (var item in value.docs) {
        fetchdata.add(item.data());
      }
    });
    _bannerCat = fetchdata;

    return fetchdata;
  }

  Future<List<BannerModel>> fetchSlidableBanner() async {
    List<BannerModel> fetchdata = [];

    await FirebaseFirestore.instance
        .collection('banners')
        .where('isSlidable', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get()
        .then((value) {
      debugPrint("banner lenght :  ${value.docs.length}");

      for (var item in value.docs) {
        fetchdata.add(BannerModel.fromJson(item.data()));
      }
    });
    _slidableBanner = fetchdata;
    notifyListeners();
    return fetchdata;
  }
}
