import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

class ServiceModel {
  bool isPDf;
  String pdflink;
  String id;
  String name;
  bool active;
  DateTime createdAt;
  List<String> categories;
  int price;
  int discountedPrice;
  List images;
  List<RequiredDocs> requiredDocs;
  List<String> tags;
  String details;
  String benefits;
  String eligibility;
  String exlusions;
  String documents;
  List fromInputs;
  List<LangDetails> langDetails;

  ServiceModel({
    this.isPDf = false,
    this.pdflink = '',
    this.id = '',
    this.name = '',
    this.active = true,
    DateTime? createdAt,
    List<String>? categories,
    this.details = '',
    this.price = 0,
    this.discountedPrice = 0,
    List? images,
    List<RequiredDocs>? requiredDocs,
    List<String>? tags,
    this.benefits = '',
    this.eligibility = '',
    this.exlusions = '',
    this.documents = '',
    List? fromInputs,
    List<LangDetails>? langDetails,
  })  : createdAt = createdAt ?? DateTime.now(),
        categories = categories ?? [],
        images = images ?? [],
        requiredDocs = requiredDocs ?? [],
        tags = tags ?? [],
        fromInputs = fromInputs ?? [],
        langDetails = langDetails ?? [];

  ServiceModel.fromJson(Map<String, dynamic>? json, String? docId)
      : isPDf = json?['isPDf'] ?? false,
        pdflink = json?['pdflink'] ?? '',
        id = docId ?? '',
        name = json?['name'] ?? '',
        active = json?['active'] ?? true,
        createdAt =
            (json?['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        categories = List<String>.from(json?['categories'] ?? []),
        details = json?['details'] ?? '',
        price = json?['price'] ?? 0,
        discountedPrice = json?['discountedPrice'] ?? 0,
        images = json?['images'] ?? [],
        requiredDocs = (json?['requiredDocs'] as List? ?? [])
            .map((v) => RequiredDocs.fromJson(v))
            .toList(),
        tags = List<String>.from(json?['tags'] ?? []),
        benefits = json?['benefits'] ?? '',
        eligibility = json?['eligibility'] ?? '',
        exlusions = json?['exlusions'] ?? '',
        documents = json?['documents'] ?? '',
        fromInputs = json?['fromInputs'] ?? [],
        langDetails = (json?['langDetails'] as List? ?? [])
            .map((v) => LangDetails.fromJson(v))
            .toList();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'active': active,
        'createdAt': createdAt,
        'categories': categories,
        'details': details,
        'price': price,
        'discountedPrice': discountedPrice,
        'images': images,
        'requiredDocs': requiredDocs.map((v) => v.toJson()).toList(),
        'tags': tags,
        'benefits': benefits,
        'eligibility': eligibility,
        'exlusions': exlusions,
        'documents': documents,
        'isPDf': isPDf,
        'pdflink': pdflink,
        'fromInputs': fromInputs,
        'langDetails': langDetails.map((v) => v.toJson()).toList(),
      };
}

class RequiredDocs {
  String name;
  Mandatory mandatory;

  RequiredDocs({
    this.name = '',
    Mandatory? mandatory,
  }) : mandatory = mandatory ?? Mandatory();

  factory RequiredDocs.fromJson(Map<String, dynamic>? json) {
    return RequiredDocs(
      name: json?['name'] ?? '',
      mandatory: json?['mandatory'] != null
          ? Mandatory.fromJson(json?['mandatory'])
          : Mandatory(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'mandatory': mandatory.toJson(),
      };
}

class Mandatory {
  bool front;
  bool back;
  bool status;

  Mandatory({
    this.front = false,
    this.back = false,
    this.status = false,
  });

  factory Mandatory.fromJson(Map<String, dynamic>? json) {
    return Mandatory(
      front: json?['front'] ?? false,
      back: json?['back'] ?? false,
      status: json?['status'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'front': front,
        'back': back,
        'status': status,
      };
}

class LangDetails {
  String code;
  Html html;

  LangDetails({
    this.code = 'en',
    Html? html,
  }) : html = html ?? Html();

  factory LangDetails.fromJson(Map<String, dynamic>? json) {
    return LangDetails(
      code: json?['code'] ?? 'en',
      html: json?['html'] != null ? Html.fromJson(json?['html']) : Html(),
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'html': html.toJson(),
      };
}

class Html {
  String details;
  String benefits;
  String eligibility;
  String exclusions;
  String document;

  Html({
    this.details = '',
    this.benefits = '',
    this.eligibility = '',
    this.exclusions = '',
    this.document = '',
  });

  factory Html.fromJson(Map<String, dynamic>? json) {
    return Html(
      details: json?['details'] ?? '',
      benefits: json?['benefits'] ?? '',
      eligibility: json?['eligibility'] ?? '',
      exclusions: json?['exclusions'] ?? '',
      document: json?['document'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'details': details,
        'benefits': benefits,
        'eligibility': eligibility,
        'exclusions': exclusions,
        'document': document,
      };
}

class Services extends ChangeNotifier {
  // List<ServiceModel> _items = [];
  // List<ServiceModel> get items {
  //   return [..._items];
  // }

  Future<List<ServiceModel>> fetchService() async {
    List<ServiceModel> fetchedList = [];
    await FirebaseFirestore.instance
        .collection('services')
        .where('active', isEqualTo: true)
        .get()
        .then((value) {
      debugPrint("service lenght : ${value.docs.length}");
      for (var item in value.docs) {
        fetchedList.add(ServiceModel.fromJson(item.data(), item.id));
      }
    });
    return fetchedList;
  }

  Future<List<ServiceModel>> fetchServiceByCategory(categoryId) async {
    List<ServiceModel> fetchedList = [];
    await FirebaseFirestore.instance
        .collection('services')
        .where('active', isEqualTo: true)
        .where('categories', arrayContains: categoryId)
        .get()
        .then((value) {
      debugPrint("service lenght : ${value.docs.length}");
      for (var item in value.docs) {
        fetchedList.add(ServiceModel.fromJson(item.data(), item.id));
      }
    });
    return fetchedList;
  }

  Future<List<ServiceModel>> fetchServiceByIds(List<String> ids) async {
    List<ServiceModel> fetchedList = [];

    for (var item in ids) {
      await FirebaseFirestore.instance
          .collection('services')
          .doc(item)
          .get()
          .then((value) {
        debugPrint("service lenght : ${value.id}");

        fetchedList.add(ServiceModel.fromJson(value.data()!, value.id));
      });
    }

    return fetchedList;
  }

  Future<ServiceModel> fetchServiceById(serviceId) async {
    ServiceModel? fetchedservice;
    await FirebaseFirestore.instance
        .collection('services')
        .doc(serviceId)
        .get()
        .then((value) {
      debugPrint("service length : ${value.data()}");

      fetchedservice = ServiceModel.fromJson(value.data()!, value.id);
    });
    return fetchedservice!;
  }

  Future<void> uploadService(ServiceModel service) async {
    await FirebaseFirestore.instance
        .collection('services')
        .doc(service.id)
        .set(service.toJson());
  }

  Future<void> deleteService(serviceId) async {
    await FirebaseFirestore.instance
        .collection('services')
        .doc(serviceId)
        .delete();
  }
}

// {
//     "name": "string",
//     "active": true,
//     "createdAt": "",
//     "categories": [
//         "",
//         ""
//     ],
//     "details": "string",
//     "price": 12,
//     "discountedPrice": 12,
//     "images": {},
//     "requiredDocs": [
//         {
//             "name": "",
//             "mandatory": {
//                 "front": true,
//                 "back": true,
//                 "status": true
//             }
//         }
//     ],
//     "tags": [
//         "",
//         ""
//     ],
//     "benefits": "",
//     "eligibility": "string",
//     "exlusions": "string"
// }
