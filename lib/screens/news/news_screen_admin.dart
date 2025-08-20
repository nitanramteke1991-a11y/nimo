import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/widgets/news_card.dart';
import 'package:carousel_slider/carousel_slider.dart';

class NewsAdminScreen extends StatefulWidget {
  const NewsAdminScreen({super.key});

  @override
  State<NewsAdminScreen> createState() => _NewsAdminScreenState();
}

class _NewsAdminScreenState extends State<NewsAdminScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> banners = [];
  List<String> onlyImages = [];
  String firstTitle = "";
  String secondTitle = "";
  List<Map<String, dynamic>> newsItems = [];

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    final bannerSnapshot =
        await _firestore.collection('newsBanners').doc('youtubeVideos').get();
    final newsSnapshot = await _firestore
        .collection('news')
        .orderBy('createdAt', descending: true)
        .get();

    setState(() {
      firstTitle = bannerSnapshot.data()?["firstTitle"] ?? "";
      secondTitle = bannerSnapshot.data()?["secondTitle"] ?? "";
      banners = List<Map<String, dynamic>>.from(
          bannerSnapshot.data()?["banners"] ?? []);
      onlyImages =
          List<String>.from(bannerSnapshot.data()?["onlyImages"] ?? []);
      newsItems = newsSnapshot.docs.map((doc) => doc.data()).toList();
    });
  }

  Future<void> _saveData() async {
    await _firestore.collection('newsBanners').doc('youtubeVideos').set({
      "firstTitle": firstTitle,
      "secondTitle": secondTitle,
      "banners": banners,
      "onlyImages": onlyImages,
    });

    for (var news in newsItems) {
      if (news['id'] == null) {
        await _firestore.collection('news').add(news);
      } else {
        await _firestore.collection('news').doc(news['id']).update(news);
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data saved successfully!')),
    );
  }

  Future<void> _uploadImage(int index, bool isBanner) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final File file = File(image.path);
      final String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final Reference storageRef =
          _storage.ref().child('news_images/$fileName');
      await storageRef.putFile(file);
      final String downloadURL = await storageRef.getDownloadURL();

      setState(() {
        if (isBanner) {
          banners[index]["image"] = downloadURL;
        } else {
          onlyImages[index] = downloadURL;
        }
      });
    }
  }

  Future<void> _addBanner() async {
    final TextEditingController videoLinkController = TextEditingController();
    String? imageUrl;

    // Show dialog to input image and video link
    final result = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Banner'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: () async {
                  final XFile? image =
                      await _picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    final File file = File(image.path);
                    final String fileName =
                        DateTime.now().millisecondsSinceEpoch.toString();
                    final Reference storageRef =
                        _storage.ref().child('news_images/$fileName');
                    await storageRef.putFile(file);
                    imageUrl = await storageRef.getDownloadURL();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Image uploaded successfully!')),
                    );
                  }
                },
                child: const Text('Upload Image'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: videoLinkController,
                decoration: const InputDecoration(
                  labelText: 'YouTube Video Link',
                  hintText: 'Enter YouTube video link',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (imageUrl != null && videoLinkController.text.isNotEmpty) {
                  Navigator.pop(context, {
                    "image": imageUrl,
                    "videoLink": videoLinkController.text,
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Please upload an image and enter a video link!')),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      setState(() {
        banners.add(result);
      });
    }
  }

  Widget _buildEditableSectionHeader(String title, Function(String) onChanged) {
    return Container(
      width: MediaQuery.of(context).size.width,
      decoration: const BoxDecoration(color: myPrimaryColor),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Center(
        child: TextField(
          controller: TextEditingController(text: title),
          style: TextStyle(
            fontSize: MediaQuery.of(context).size.width * 0.05,
            color: myYellow,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            border: InputBorder.none,
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildEditableBannerCarousel() {
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 190.0,
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 16 / 9,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            viewportFraction: 1.0,
          ),
          items: banners.map((banner) {
            int index = banners.indexOf(banner);
            return Stack(
              children: [
                _buildImageContainer(banner['image']),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.white),
                    onPressed: () => _uploadImage(index, true),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        ElevatedButton(
          onPressed: _addBanner,
          child: const Text('Add Banner'),
        ),
      ],
    );
  }

  Widget _buildEditableImageCarousel() {
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 190.0,
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 16 / 9,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            viewportFraction: 1.0,
          ),
          items: onlyImages.map((image) {
            int index = onlyImages.indexOf(image);
            return Stack(
              children: [
                _buildImageContainer(image),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.white),
                    onPressed: () => _uploadImage(index, false),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        ElevatedButton(
          onPressed: () {
            setState(() {
              onlyImages.add("");
            });
          },
          child: const Text('Add Image'),
        ),
      ],
    );
  }

  Widget _buildImageContainer(String imageUrl) {
    return Container(
      width: MediaQuery.of(context).size.width,
      margin: const EdgeInsets.symmetric(horizontal: 5.0),
      decoration: BoxDecoration(
        color: Colors.grey,
        borderRadius: BorderRadius.circular(8.0),
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('News Admin'),
        backgroundColor: myPrimaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveData,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            _buildEditableSectionHeader(firstTitle, (value) {
              setState(() {
                firstTitle = value;
              });
            }),
            const SizedBox(height: 10),
            _buildEditableBannerCarousel(),
            const SizedBox(height: 10),
            _buildEditableSectionHeader(secondTitle, (value) {
              setState(() {
                secondTitle = value;
              });
            }),
            const SizedBox(height: 10),
            _buildEditableImageCarousel(),
            const SizedBox(height: 20),
            ...newsItems.map((news) {
              int index = newsItems.indexOf(news);
              return NewsCard(
                dateTime: (news["createdAt"] as Timestamp).toDate(),
                image: news["image"],
                link: news["link"],
                title: news["title"],
              );
            }).toList(),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  newsItems.add({
                    "title": "",
                    "image": "",
                    "link": "",
                    "createdAt": DateTime.now(),
                  });
                });
              },
              child: const Text('Add News Item'),
            ),
          ],
        ),
      ),
    );
  }
}
