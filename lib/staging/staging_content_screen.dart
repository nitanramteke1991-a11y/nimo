import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:nimo/staging/nimo_staging_api.dart';

class StagingContentScreen extends StatefulWidget {
  const StagingContentScreen({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<StagingContentScreen> createState() => _StagingContentScreenState();
}

class _StagingContentScreenState extends State<StagingContentScreen> {
  static const _collections = <String, String>{
    'news': 'बातम्या',
    'newsBanners': 'News शीर्षक व YouTube बॅनर',
    'banners': 'मुख्य बॅनर',
    'bannerCategories': 'बॅनर Category',
    'homeHeading': 'Home Heading',
    'app_config': 'App Configuration',
    'homeSections': 'Home विभाग',
    'liveChannels': 'Live News Channels',
    'governmentResolutions': 'शासन निर्णय (GR)',
    'offlineForms': 'ऑफलाइन अर्ज व दाखले (PDF)',
    'shortVideos': 'Play शॉर्ट व्हिडिओ',
    'officialWebsites': 'अधिकृत वेबसाइट',
    'subscriptionPlans': 'Subscription Plans',
    'supportPages': 'Help & Support',
    'referralSettings': 'Refer & Earn सेटिंग',
  };

  String _collection = 'news';
  late Future<List<Map<String, dynamic>>> _records;

  @override
  void initState() {
    super.initState();
    _records = widget.api.getAdminContent(_collection);
  }

  void _reload() {
    setState(() => _records = widget.api.getAdminContent(_collection));
  }

  Future<void> _chooseCollection(String value) async {
    setState(() {
      _collection = value;
      _records = widget.api.getAdminContent(value);
    });
  }

  Future<void> _uploadPdf(Map<String, dynamic> record) async {
    final id = record['id']?.toString() ?? '';
    if (id.isEmpty || !['governmentResolutions', 'offlineForms'].contains(_collection)) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('PDF फाईल वाचता आली नाही.');
      }
      await widget.api.uploadAdminContentPdf(_collection, id, bytes, file.name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF खाजगी Staging R2 मध्ये सुरक्षित अपलोड झाली.')));
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF अपलोड झाली नाही: $error')));
    }
  }

  Future<void> _uploadShortVideo(Map<String, dynamic> record) async {
    final id = record['id']?.toString() ?? '';
    if (id.isEmpty || _collection != 'shortVideos') return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp4'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) throw Exception('व्हिडिओ फाईल वाचता आली नाही.');
      await widget.api.uploadAdminShortVideo(id, bytes, file.name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('व्हिडिओ खाजगी Staging R2 मध्ये सुरक्षित अपलोड झाला.')));
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('व्हिडिओ अपलोड झाला नाही: $error')));
    }
  }

  Future<void> _edit({Map<String, dynamic>? record}) async {
    final idController = TextEditingController(
      text: record?['id']?.toString() ??
          (_collection == 'newsBanners' ? 'youtubeVideos' : 'news-${DateTime.now().millisecondsSinceEpoch}'),
    );
    final payload = record?['payload'];
    final jsonController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(
        payload is Map ? payload : <String, dynamic>{
          if (_collection == 'news') 'title': '',
          if (_collection == 'news') 'link': '',
          if (_collection == 'news') 'image': '',
          if (_collection == 'news') 'createdAt': DateTime.now().toUtc().toIso8601String(),
          if (_collection == 'news') 'isPublished': false,
          if (_collection == 'banners') 'isPublished': false,
          if (_collection == 'newsBanners') 'firstTitle': '',
          if (_collection == 'newsBanners') 'secondTitle': '',
          if (_collection == 'newsBanners') 'banners': <dynamic>[],
          if (_collection == 'newsBanners') 'onlyImages': <dynamic>[],
          if (_collection == 'shortVideos') 'title': '',
          if (_collection == 'shortVideos') 'schemeName': '',
          if (_collection == 'shortVideos') 'description': '',
          if (_collection == 'shortVideos') 'eligibility': '',
          if (_collection == 'shortVideos') 'requiredDocuments': <String>[],
          if (_collection == 'shortVideos') 'applyUrl': '',
          if (_collection == 'shortVideos') 'isPublished': false,
          if (['homeSections', 'liveChannels', 'governmentResolutions', 'offlineForms', 'officialWebsites', 'subscriptionPlans', 'supportPages', 'referralSettings'].contains(_collection)) 'isPublished': false,
        },
      ),
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(record == null ? 'नवीन ${_collections[_collection]}' : 'माहिती संपादित करा'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: idController,
                    enabled: record == null,
                    decoration: const InputDecoration(labelText: 'Record ID'),
                    validator: (v) => (v == null || !RegExp(r'^[a-zA-Z0-9_-]{1,120}$').hasMatch(v))
                        ? 'ID मध्ये फक्त अक्षरे, अंक, _ आणि - वापरा'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: jsonController,
                    minLines: 12,
                    maxLines: 24,
                    decoration: const InputDecoration(
                      labelText: 'माहिती (JSON)',
                      helperText: 'जुने सर्व fields जसेच्या तसे ठेवा. चुकीचा JSON सेव्ह होणार नाही.',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) {
                      try {
                        final value = jsonDecode(v ?? '');
                        return value is Map<String, dynamic> ? null : 'JSON मध्ये object आवश्यक आहे.';
                      } catch (_) {
                        return 'JSON स्वरूप तपासा.';
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करा')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true);
            },
            child: const Text('सेव्ह करा'),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    try {
      final decoded = jsonDecode(jsonController.text) as Map<String, dynamic>;
      await widget.api.saveAdminContent(_collection, idController.text.trim(), decoded);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('माहिती Staging मध्ये सेव्ह झाली.')));
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सेव्ह करता आले नाही: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('सामग्री व्यवस्थापन'),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: _collection,
              decoration: const InputDecoration(labelText: 'व्यवस्थापन प्रकार', border: OutlineInputBorder()),
              items: _collections.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (value) {
                if (value != null) _chooseCollection(value);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Text(
              'ही Staging मधील सुरक्षित व्यवस्थापन स्क्रीन आहे. जुन्या Firebase मधील नोंदी आपोआप येथे दिसत नाहीत; त्या पडताळून स्थलांतर केल्यानंतरच दिसतील.',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _records,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('माहिती लोड झाली नाही: ${snapshot.error}'),
                  ));
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('Staging मध्ये अजून नोंदी नाहीत.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final data = item['payload'];
                    final title = data is Map
                        ? (data['title'] ?? data['firstTitle'] ?? data['name'] ?? item['id']).toString()
                        : item['id'].toString();
                    return Card(
                      child: ListTile(
                        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(_collection == 'shortVideos'
                            ? 'ID: ${item['id']} • ${data is Map && data['hasVideo'] == true ? 'व्हिडिओ अपलोड आहे' : 'व्हिडिओ अपलोड बाकी'}'
                            : 'ID: ${item['id']}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (['governmentResolutions', 'offlineForms'].contains(_collection))
                            IconButton(
                              tooltip: 'PDF अपलोड / बदल',
                              icon: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFE91E63)),
                              onPressed: () => _uploadPdf(item),
                            ),
                          if (_collection == 'shortVideos')
                            IconButton(
                              tooltip: 'MP4 व्हिडिओ अपलोड / बदल',
                              icon: const Icon(Icons.video_library_outlined, color: Color(0xFFE91E63)),
                              onPressed: () => _uploadShortVideo(item),
                            ),
                          const Icon(Icons.edit),
                        ]),
                        onTap: () => _edit(record: item),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('नवीन नोंद'),
      ),
    );
  }
}
