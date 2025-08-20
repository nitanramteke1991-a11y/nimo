import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:nimo/constant/messaging.dart';

import '../main.dart';

class UserModel {
  String? id;
  String? name;
  String? phoneNo;

  String? emailId;
  DateTime? lastAccessAt;
  String? pincode;
  String? district;
  String? gender;
  DateTime? dob;
  dynamic image;
  List<dynamic>? deviceTokens;
  String? referralLink;
  bool? conditionAccepted;
  String? referralCode;

  UserModel({
    this.id,
    this.name,
    this.phoneNo,
    this.gender,
    this.dob,
    this.emailId,
    this.lastAccessAt,
    this.image,
    this.pincode,
    this.district,
    this.deviceTokens,
    this.referralLink,
    this.conditionAccepted,
    this.referralCode,
  });

  UserModel.fromJson(DocumentSnapshot json) {
    id = json.id;

    name = json.data().toString().contains('name:') ? json['name'] : '';
    pincode =
        json.data().toString().contains('pincode:') ? json['pincode'] : '';
    district =
        json.data().toString().contains('district:') ? json['district'] : '';
    phoneNo =
        json.data().toString().contains('phoneNo:') ? json['phoneNo'] : '';
    referralCode = json.data().toString().contains('referralCode')
        ? json['referralCode']
        : '';
    // gender = json.data().toString().contains('gender:') ? json['gender'] : '';
    // dob = json.data().toString().contains('dob:') ? json['dob'].toDate() : null;
    emailId =
        json.data().toString().contains('emailId:') ? json['emailId'] : '';
    lastAccessAt = json.data().toString().contains('lastAccessAt:')
        ? json['lastAccessAt'].toDate()
        : null;
    image = json.data().toString().contains('image:') ? json['image'] : {};
    deviceTokens = json.data().toString().contains('deviceTokens:')
        ? json['deviceTokens']
        : [];
    referralLink = json.data().toString().contains('referralLink:')
        ? json['referralLink']
        : '';
    conditionAccepted = json.data().toString().contains('conditionAccepted')
        ? json['conditionAccepted']
        : false;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    // Map<String, dynamic>();
    // data['gender'] = gender;
    // data['dob'] = dob;
    data['id'] = id;
    data['name'] = name;
    data['district'] = district;
    data['pincode'] = pincode;
    data['phoneNo'] = phoneNo;
    data['referralLink'] = referralLink;
    data['emailId'] = emailId;
    data['lastAccessAt'] = lastAccessAt;
    data['image'] = image;
    data['deviceTokens'] = deviceTokens;
    data['conditionAccepted'] = conditionAccepted;

    return data;
  }
}

class AddressModel {
  String? id;
  DateTime? createdAt;
  String? userName;
  String? phoneNo;
  double? lat;
  double? lng;
  String? state;
  String? city;
  String? pincode;
  String? completeAddress;
  String? type;

  AddressModel(
      {this.id,
      this.createdAt,
      this.userName,
      this.phoneNo,
      this.lat,
      this.lng,
      this.state,
      this.city,
      this.pincode,
      this.completeAddress,
      this.type});

  AddressModel.fromJson(DocumentSnapshot json) {
    id = json.id;
    createdAt = json['createdAt'].toDate();
    userName = json['userName'];
    phoneNo = json['phoneNo'];

    lat = json['lat'];
    lng = json['lng'];
    state = json['state'];
    city = json['city'];
    pincode = json['pincode'];
    completeAddress = json['completeAddress'];
    type = json['type'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    //new Map<String, dynamic>();

    data['createdAt'] = createdAt;
    data['userName'] = userName;
    data['phoneNo'] = phoneNo;
    data['lat'] = lat;
    data['lng'] = lng;
    data['state'] = state;
    data['city'] = city;
    data['pincode'] = pincode;
    data['completeAddress'] = completeAddress;
    data['type'] = type;
    return data;
  }
}

class UserProv extends ChangeNotifier {
  UserModel currentUserDetails = UserModel(
    deviceTokens: [],
    emailId: "",
    id: "",
    image: {},
    lastAccessAt: null,
    name: "",
    gender: "",
    dob: null,
    phoneNo: "",
    referralCode: "",
  );

  List<AddressModel> _addresses = [];

  List<AddressModel> get addresses {
    return [..._addresses];
  }

  Future uploadUserDetails({
    name,
    phoneNumber,
    emailId,
    image,
    district,
    pincode,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'name': name,
      'phoneNo': phoneNumber,
      'emailId': emailId,
      'district': district,
      'pincode': pincode,
      'image': {'org': image},
    });
  }

  Future<void> getuserDetails() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    debugPrint('uid = $uid');

    final docRef = FirebaseFirestore.instance.collection("users").doc(uid);
    await docRef.get().then(
      (DocumentSnapshot doc) {
        currentUserDetails = UserModel.fromJson(doc);

        debugPrint(currentUserDetails.name);
        uploadDeviceToken(currentUserDetails.deviceTokens!);
        notifyListeners();
      },
      onError: (e) => debugPrint("Error getting document: $e"),
    );
  }

  Future<void> uploadDeviceToken(List availbleTokens) async {
    // Initialize the FirebaseMessaging instance
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    // Request permission for notifications
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    // Check if permission is granted
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Permission granted, retrieve the device token
      // String? token = await messaging.getToken();
      debugPrint('Added Tokens : ${availbleTokens.toList()}');
      debugPrint('Device Token: $token');
      if (!availbleTokens.contains(token)) {
        availbleTokens.add(token);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserDetails.id)
            .set({'deviceTokens': availbleTokens}, SetOptions(merge: true));
      }
    }
  }

  Future<void> uploadAddress({
    required AddressModel address,
    isEdit = false,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final fireStore = FirebaseFirestore.instance;
    debugPrint(address.userName);

    if (!isEdit) {
      fireStore
          .collection('users')
          .doc(uid)
          .collection('addresses')
          .add(address.toJson());
    } else {
      fireStore
          .collection('users')
          .doc(uid)
          .collection('addresses')
          .doc(address.id)
          .set(address.toJson());
    }

    notifyListeners();
  }

  Future<void> fetchuserAddresses() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    debugPrint('uid = $uid');
    List<AddressModel> fetchedAddress = [];

    await FirebaseFirestore.instance
        .collection("admins")
        .doc(uid)
        .collection('addresses')
        .get()
        .then(
      (QuerySnapshot doc) {
        final data = doc.docs;

        for (var address in data) {
          debugPrint(address['completeAddress']);
          fetchedAddress.add(AddressModel.fromJson(address));
        }

        _addresses = fetchedAddress;
        notifyListeners();
        debugPrint(_addresses.length.toString());
      },
      onError: (e) => debugPrint("Error getting document: $e"),
    );
  }

  Future<void> deleteAddress(addressId) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final fireStore = FirebaseFirestore.instance;

    await fireStore
        .collection('users')
        .doc(uid)
        .collection('addresses')
        .doc(addressId)
        .delete();

    _addresses.removeWhere((element) => element.id == addressId);
    notifyListeners();
  }
}


// {
//   "id" : "",
//   "name" : "",
//   "phoneNo" : "",
//   "emailId" : "",
//   "lastAccessAt" : "",
//   "image": "",
//   "deviceTokens" : [],
//   "wallet" : {}
// }

// {
//    "createdAt": "",
//         "userName": "",
//         "phoneNo": "",
//         "lat": 12.3,
//         "lng": 12.3,
//         "state":"",
//         "city": "",
//         "pincode": "",
//         "completeAddress": "",
//         "type": ""
// }