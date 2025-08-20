import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

enum applicationStatus { pending, assigned, apporved }

class ApplicationModal {
  String? id;
  String? status;
  CreatedBy? createdBy;
  DateTime? createdAt;
  int? applicationNumber;
  List<Service>? service;
  List<UploadedDocs>? uploadedDocs;
  Manager? manager;
  Map? metaData;
  Payment? payment;
  StatusSummary? statusSummary;
  List? response;
  List? formData;

  ApplicationModal(
      {this.id,
      this.status,
      this.createdBy,
      this.createdAt,
      this.applicationNumber,
      this.service,
      this.uploadedDocs,
      this.manager,
      this.metaData,
      this.payment,
      this.formData,
      this.statusSummary});

  ApplicationModal.fromJson(Map<String, dynamic> json, docId) {
    id = docId;
    status = json['status'];
    formData = json["formData"] ?? [];
    createdBy = json['createdBy'] != null
        ? CreatedBy.fromJson(json['createdBy'])
        : null;
    createdAt = json['createdAt'].toDate();
    applicationNumber = json['applicationNumber'];
    if (json['service'] != null) {
      service = <Service>[];
      json['service'].forEach((v) {
        service!.add(Service.fromJson(v));
      });
    }
    if (json['uploadedDocs'] != null) {
      uploadedDocs = <UploadedDocs>[];
      json['uploadedDocs'].forEach((v) {
        uploadedDocs!.add(UploadedDocs.fromJson(v));
      });
    }
    manager =
        json['manager'] != null ? Manager.fromJson(json['manager']) : null;
    metaData = json['metaData'];
    payment =
        json['payment'] != null ? Payment.fromJson(json['payment']) : null;
    statusSummary = json['statusSummary'] != null
        ? StatusSummary.fromJson(json['statusSummary'])
        : null;
    response = json['response'] ?? [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id;
    data["formData"] = formData ?? [];
    data['status'] = status;
    if (createdBy != null) {
      data['createdBy'] = createdBy!.toJson();
    }
    data['createdAt'] = createdAt;
    // data['applicationNumber'] = applicationNumber;
    if (service != null) {
      data['service'] = service!.map((v) => v.toJson()).toList();
    }
    if (uploadedDocs != null) {
      data['uploadedDocs'] = uploadedDocs!.map((v) => v.toJson()).toList();
    }
    if (manager != null) {
      data['manager'] = manager!.toJson();
    }
    if (metaData != null) {
      data['metaData'];
    }
    if (payment != null) {
      data['payment'] = payment!.toJson();
    }
    if (statusSummary != null) {
      data['statusSummary'] = statusSummary!.toJson();
    }
    return data;
  }
}

class CreatedBy {
  String? id;
  String? name;
  String? phoneNo;

  CreatedBy({this.id, this.name, this.phoneNo});

  CreatedBy.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    phoneNo = json['phoneNo'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id;
    data['name'] = name;
    data['phoneNo'] = phoneNo;
    return data;
  }
}

class Service {
  String? id;
  String? name;
  int? price;
  int? discountedPrice;

  Service({this.id, this.name, this.price, this.discountedPrice});

  Service.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    price = json['price'];
    discountedPrice = json['discountedPrice'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id;
    data['name'] = name;
    data['price'] = price;
    data['discountedPrice'] = discountedPrice;
    return data;
  }
}

class UploadedDocs {
  String? name;
  Docs? docs;

  UploadedDocs({this.name, this.docs});

  UploadedDocs.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    docs = json['docs'] != null ? Docs.fromJson(json['docs']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['name'] = name;
    if (docs != null) {
      data['docs'] = docs!.toJson();
    }
    return data;
  }
}

class Docs {
  Front? front;
  Front? back;

  Docs({this.front, this.back});

  Docs.fromJson(Map<String, dynamic> json) {
    front = json['front'] != null ? Front.fromJson(json['front']) : null;
    back = json['back'] != null ? Front.fromJson(json['back']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (front != null) {
      data['front'] = front!.toJson();
    }
    if (back != null) {
      data['back'] = back!.toJson();
    }
    return data;
  }
}

class Front {
  String? url;

  Front({this.url});

  Front.fromJson(Map<String, dynamic> json) {
    url = json['url'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['url'] = url;
    return data;
  }
}

class Manager {
  String? id;
  String? name;

  Manager({this.id, this.name});

  Manager.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id;
    data['name'] = name;
    return data;
  }
}

class Payment {
  String? mode;
  String? status;
  Map? details;
  dynamic walletAmount;

  Payment({this.mode, this.status, this.details, this.walletAmount});

  Payment.fromJson(Map<String, dynamic> json) {
    mode = json['mode'];
    status = json['status'];
    details = json['details'];
    walletAmount = json['walletAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['mode'] = mode;
    data['status'] = status;
    data['walletAmount'] = walletAmount;
    if (details != null) {
      data['details'] = details!;
    }
    return data;
  }
}

class StatusSummary {
  Map? docs;
  Map? assigned;
  Map? approved;

  StatusSummary({this.docs, this.assigned, this.approved});

  StatusSummary.fromJson(Map<String, dynamic> json) {
    docs = json['docs'];
    assigned = json['assigned'];
    approved = json['approved'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (docs != null) {
      data['docs'] = docs;
    }
    if (assigned != null) {
      data['assigned'] = assigned;
    }
    if (approved != null) {
      data['approved'] = approved;
    }
    return data;
  }
}

class Applications extends ChangeNotifier {
  // List<ApplicationModal> _items = [];
  // List<ApplicationModal> get items {
  //   return [..._items];
  // }

  Future<List<ApplicationModal>> fetchApplications() async {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    List<ApplicationModal> fetchedList = [];

    await FirebaseFirestore.instance
        .collection('applications')
        .where('createdBy.id', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .get()
        .then((value) {
      debugPrint("applications lenght : ${value.docs.length}");
      for (var item in value.docs) {
        fetchedList.add(ApplicationModal.fromJson(item.data(), item.id));
      }
    });
    return fetchedList;
  }

  Future<ApplicationModal> fetchApplicationById(serviceId) async {
    ApplicationModal? fetchedservice;
    await FirebaseFirestore.instance
        .collection('applications')
        .doc(serviceId)
        .get()
        .then((value) {
      debugPrint("service lenght : ${value.data()}");

      fetchedservice = ApplicationModal.fromJson(value.data()!, value.id);
    });
    return fetchedservice!;
  }

  Future<void> uploadService(ApplicationModal application) async {
    await FirebaseFirestore.instance
        .collection('applications')
        .doc(application.id)
        .set(application.toJson());
  }

  Future<void> deleteService(serviceId) async {
    await FirebaseFirestore.instance
        .collection('applications')
        .doc(serviceId)
        .delete();
  }
}

// var serviceJson = {
//   "status": "string", //pending / approved
//   "createdBy": {
//     "id": "string", //student userId
//     "name": "string",
//     "phoneNo": "string"
//   },
//   "createdAt": "Date",
//   "applicationNumber": 123,
//   "service": [
//     {"id": "string", "name": "string", "price": 123, "discountedPrice": 123}
//   ],
//   "uploadedDocs": [
//     {
//       "name": "", // this will be a drop down of documents
//       "docs": {
//         "front": {"url": "string"},
//         "back": {"url": "string"}
//       }
//     }
//   ],

//   "manager": {"id": "string", "name": "string"},
//   "metaData": {
//     "source": "string" //web, android, ios
//   },
//   "payment": {
//     "mode": "string",
//     "status": "string", // pending / completed / failed
//     "details": {}
//   },
//   "statusSummary": {
//     "docs": {"status": true, "at": "Date"},
//     "assigned": {"status": true, "at": "Date"},
//     "approved": {"status": true, "at": "Date"},
//   }
// };
