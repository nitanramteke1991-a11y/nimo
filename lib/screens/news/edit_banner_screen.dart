import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageBannersScreen extends StatefulWidget {
  const ManageBannersScreen({super.key});

  @override
  State<ManageBannersScreen> createState() => _ManageBannersScreenState();
}

class _ManageBannersScreenState extends State<ManageBannersScreen> {
  final TextEditingController _imageController = TextEditingController();
  final TextEditingController _videoLinkController = TextEditingController();
  List<Map<String, dynamic>> banners = [];

  @override
  void initState() {
    super.initState();
    fetchBanners();
  }

  Future<void> fetchBanners() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('newsBanners')
        .doc('youtubeVideos')
        .get();

    if (snapshot.exists) {
      setState(() {
        banners =
            List<Map<String, dynamic>>.from(snapshot.data()?['bannes'] ?? []);
      });
    }
  }

  Future<void> saveBanners() async {
    await FirebaseFirestore.instance
        .collection('newsBanners')
        .doc('youtubeVideos')
        .update({'bannes': banners});
    // ignore: use_build_context_synchronously
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Banners updated successfully!')),
    );
  }

  void addBanner() {
    if (_imageController.text.isNotEmpty &&
        _videoLinkController.text.isNotEmpty) {
      setState(() {
        banners.add({
          'image': _imageController.text,
          'videoLink': _videoLinkController.text,
        });
      });
      _imageController.clear();
      _videoLinkController.clear();
    }
  }

  void editBanner(int index) {
    _imageController.text = banners[index]['image'];
    _videoLinkController.text = banners[index]['videoLink'];
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _imageController,
                decoration: const InputDecoration(labelText: 'Image URL'),
              ),
              TextField(
                controller: _videoLinkController,
                decoration: const InputDecoration(labelText: 'Video Link'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    banners[index] = {
                      'image': _imageController.text,
                      'videoLink': _videoLinkController.text,
                    };
                  });
                  Navigator.pop(context);
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Banners')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: banners.length,
              itemBuilder: (context, index) {
                return ListTile(
                  leading: Image.network(banners[index]['image'],
                      width: 50, height: 50, fit: BoxFit.cover),
                  title: Text(banners[index]['videoLink']),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => editBanner(index),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _imageController,
                  decoration: const InputDecoration(labelText: 'Image URL'),
                ),
                TextField(
                  controller: _videoLinkController,
                  decoration: const InputDecoration(labelText: 'Video Link'),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                        onPressed: addBanner, child: const Text('Add Banner')),
                    ElevatedButton(
                        onPressed: saveBanners,
                        child: const Text('Save Banners')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
