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

  Future<void> _editShortVideo({Map<String, dynamic>? record}) async {
    final payload = record?['payload'] is Map
        ? Map<String, dynamic>.from(record!['payload'] as Map)
        : <String, dynamic>{};
    final id = record?['id']?.toString() ?? 'scheme-video-${DateTime.now().millisecondsSinceEpoch}';
    final titleMr = TextEditingController(text: (payload['titleMr'] ?? payload['title'] ?? '').toString());
    final titleHi = TextEditingController(text: (payload['titleHi'] ?? '').toString());
    final titleEn = TextEditingController(text: (payload['titleEn'] ?? '').toString());
    final descriptionMr = TextEditingController(text: (payload['descriptionMr'] ?? payload['description'] ?? '').toString());
    final descriptionHi = TextEditingController(text: (payload['descriptionHi'] ?? '').toString());
    final descriptionEn = TextEditingController(text: (payload['descriptionEn'] ?? '').toString());
    final eligibilityMr = TextEditingController(text: (payload['eligibilityMr'] ?? payload['eligibility'] ?? '').toString());
    final eligibilityHi = TextEditingController(text: (payload['eligibilityHi'] ?? '').toString());
    final eligibilityEn = TextEditingController(text: (payload['eligibilityEn'] ?? '').toString());
    final documents = TextEditingController(text: (payload['requiredDocuments'] is List ? (payload['requiredDocuments'] as List).join(', ') : payload['requiredDocuments']?.toString() ?? ''));
    final applyUrl = TextEditingController(text: (payload['applyUrl'] ?? '').toString());
    final formKey = GlobalKey<FormState>();
    var isPublished = payload['isPublished'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: Text(record == null ? 'नवीन योजना व्हिडिओ' : 'योजना व्हिडिओ संपादित करा'),
          content: SizedBox(
            width: 560,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Record ID: $id', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 10),
                    TextFormField(controller: titleMr, decoration: const InputDecoration(labelText: 'योजनेचे शीर्षक (मराठी) *'), validator: (v) => v == null || v.trim().isEmpty ? 'मराठी शीर्षक आवश्यक आहे.' : null),
                    TextFormField(controller: titleHi, decoration: const InputDecoration(labelText: 'योजनेचे शीर्षक (हिंदी)')),
                    TextFormField(controller: titleEn, decoration: const InputDecoration(labelText: 'योजनेचे शीर्षक (English)')),
                    const SizedBox(height: 8),
                    TextFormField(controller: descriptionMr, maxLines: 3, decoration: const InputDecoration(labelText: 'व्हिडिओ माहिती (मराठी)')),
                    TextFormField(controller: descriptionHi, maxLines: 3, decoration: const InputDecoration(labelText: 'व्हिडिओ माहिती (हिंदी)')),
                    TextFormField(controller: descriptionEn, maxLines: 3, decoration: const InputDecoration(labelText: 'व्हिडिओ माहिती (English)')),
                    const SizedBox(height: 8),
                    TextFormField(controller: eligibilityMr, decoration: const InputDecoration(labelText: 'पात्रता (मराठी)')),
                    TextFormField(controller: eligibilityHi, decoration: const InputDecoration(labelText: 'पात्रता (हिंदी)')),
                    TextFormField(controller: eligibilityEn, decoration: const InputDecoration(labelText: 'पात्रता (English)')),
                    TextFormField(controller: documents, maxLines: 2, decoration: const InputDecoration(labelText: 'आवश्यक कागदपत्रे', helperText: 'स्वल्पविरामाने वेगवेगळी नावे लिहा.')),
                    TextFormField(
                      controller: applyUrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(labelText: 'अर्जाची अधिकृत HTTPS लिंक'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final uri = Uri.tryParse(v.trim());
                        return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty
                            ? null : 'फक्त वैध HTTPS लिंक द्या.';
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('ग्राहकांना प्रकाशित करा'),
                      subtitle: const Text('प्रकाशित केल्यावरच Play मध्ये व्हिडिओ दिसेल.'),
                      value: isPublished,
                      onChanged: (value) => refreshDialog(() => isPublished = value),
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
      ),
    );
    if (saved == true && mounted) {
      try {
        final mr = titleMr.text.trim();
        await widget.api.saveAdminContent('shortVideos', id, {
          'title': mr,
          'titleMr': mr,
          'titleHi': titleHi.text.trim(),
          'titleEn': titleEn.text.trim(),
          'schemeName': mr,
          'description': descriptionMr.text.trim(),
          'descriptionMr': descriptionMr.text.trim(),
          'descriptionHi': descriptionHi.text.trim(),
          'descriptionEn': descriptionEn.text.trim(),
          'eligibility': eligibilityMr.text.trim(),
          'eligibilityMr': eligibilityMr.text.trim(),
          'eligibilityHi': eligibilityHi.text.trim(),
          'eligibilityEn': eligibilityEn.text.trim(),
          'requiredDocuments': documents.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
          'applyUrl': applyUrl.text.trim(),
          'isPublished': isPublished,
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('योजना व्हिडिओची माहिती सेव्ह झाली. आता MP4 अपलोड करा.')));
        _reload();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('माहिती सेव्ह झाली नाही: $error')));
      }
    }
    for (final controller in [titleMr, titleHi, titleEn, descriptionMr, descriptionHi, descriptionEn, eligibilityMr, eligibilityHi, eligibilityEn, documents, applyUrl]) {
      controller.dispose();
    }
  }

  Future<void> _editOfficialWebsite({Map<String, dynamic>? record}) async {
    final payload = record?['payload'] is Map
        ? Map<String, dynamic>.from(record!['payload'] as Map)
        : <String, dynamic>{};
    final id = TextEditingController(text: record?['id']?.toString() ?? 'official-' + DateTime.now().millisecondsSinceEpoch.toString() + '');
    final titleMr = TextEditingController(text: (payload['titleMr'] ?? payload['title'] ?? '').toString());
    final titleHi = TextEditingController(text: (payload['titleHi'] ?? '').toString());
    final titleEn = TextEditingController(text: (payload['titleEn'] ?? '').toString());
    final department = TextEditingController(text: (payload['department'] ?? '').toString());
    final category = TextEditingController(text: (payload['category'] ?? 'इतर सरकारी सेवा').toString());
    final url = TextEditingController(text: (payload['url'] ?? '').toString());
    final helpMr = TextEditingController(text: (payload['helpMr'] ?? payload['help'] ?? '').toString());
    final helpHi = TextEditingController(text: (payload['helpHi'] ?? '').toString());
    final helpEn = TextEditingController(text: (payload['helpEn'] ?? '').toString());
    final status = TextEditingController(text: (payload['statusInstructions'] ?? '').toString());
    final order = TextEditingController(text: (payload['order'] ?? 100).toString());
    final formKey = GlobalKey<FormState>();
    var published = payload['isPublished'] == true;
    var hideBuiltIn = payload['hideBuiltIn'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: Text(record == null ? 'नवीन अधिकृत वेबसाइट' : 'अधिकृत वेबसाइट संपादित करा'),
          content: SizedBox(
            width: 560,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: id,
                      enabled: record == null,
                      decoration: const InputDecoration(labelText: 'Record ID *'),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        final validChars = text.runes.every((r) =>
                            (r >= 48 && r <= 57) || (r >= 65 && r <= 90) ||
                            (r >= 97 && r <= 122) || r == 45 || r == 95);
                        return text.isNotEmpty && text.length <= 120 && validChars ? null : 'ID मध्ये फक्त English अक्षरे, अंक, _ आणि - वापरा.';
                      },
                    ),
                    TextFormField(controller: titleMr, decoration: const InputDecoration(labelText: 'सेवेचे नाव (मराठी) *'), validator: (v) => v == null || v.trim().isEmpty ? 'मराठी नाव आवश्यक आहे.' : null),
                    TextFormField(controller: titleHi, decoration: const InputDecoration(labelText: 'सेवेचे नाव (हिंदी)')),
                    TextFormField(controller: titleEn, decoration: const InputDecoration(labelText: 'सेवेचे नाव (English)')),
                    TextFormField(controller: department, decoration: const InputDecoration(labelText: 'विभाग / मंत्रालय')),
                    TextFormField(controller: category, decoration: const InputDecoration(labelText: 'विभागणी / Category')),
                    TextFormField(
                      controller: url,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(labelText: 'अधिकृत वेबसाइट URL (HTTPS) *'),
                      validator: (value) {
                        final uri = Uri.tryParse((value ?? '').trim());
                        return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty
                            ? null : 'फक्त वैध HTTPS लिंक द्या.';
                      },
                    ),
                    TextFormField(controller: helpMr, maxLines: 3, decoration: const InputDecoration(labelText: 'वापरण्याची सूचना (मराठी)')),
                    TextFormField(controller: helpHi, maxLines: 3, decoration: const InputDecoration(labelText: 'वापरण्याची सूचना (हिंदी)')),
                    TextFormField(controller: helpEn, maxLines: 3, decoration: const InputDecoration(labelText: 'वापरण्याची सूचना (English)')),
                    TextFormField(controller: status, maxLines: 2, decoration: const InputDecoration(labelText: 'Acknowledgement / URN / EID स्टेटस सूचना')),
                    TextFormField(controller: order, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'दाखवण्याचा क्रम (लहान क्रमांक आधी)')),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('ग्राहकांना प्रकाशित करा'),
                      subtitle: const Text('बंद ठेवल्यास ग्राहकांच्या यादीत दिसणार नाही.'),
                      value: published,
                      onChanged: (value) => refreshDialog(() => published = value),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Default यादीतील त्याच ID ची लिंक लपवा'),
                      subtitle: const Text('उदा. aaple-sarkar किंवा aadhaar ID साठी. ही नोंद प्रकाशित असणे आवश्यक आहे.'),
                      value: hideBuiltIn,
                      onChanged: (value) => refreshDialog(() => hideBuiltIn = value),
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
      ),
    );
    if (saved == true && mounted) {
      try {
        final mr = titleMr.text.trim();
        await widget.api.saveAdminContent('officialWebsites', id.text.trim(), {
          'title': mr,
          'titleMr': mr,
          'titleHi': titleHi.text.trim(),
          'titleEn': titleEn.text.trim(),
          'department': department.text.trim(),
          'category': category.text.trim(),
          'url': url.text.trim(),
          'help': helpMr.text.trim(),
          'helpMr': helpMr.text.trim(),
          'helpHi': helpHi.text.trim(),
          'helpEn': helpEn.text.trim(),
          'statusInstructions': status.text.trim(),
          'order': int.tryParse(order.text.trim()) ?? 100,
          'isPublished': published,
          'hideBuiltIn': hideBuiltIn,
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अधिकृत वेबसाइटची माहिती सेव्ह झाली.')));
        _reload();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('माहिती सेव्ह झाली नाही: $error')));
      }
    }
    for (final controller in [id, titleMr, titleHi, titleEn, department, category, url, helpMr, helpHi, helpEn, status, order]) {
      controller.dispose();
    }
  }

  Future<void> _editSubscriptionPlan({Map<String, dynamic>? record}) async {
    final payload = record?['payload'] is Map
        ? Map<String, dynamic>.from(record!['payload'] as Map)
        : <String, dynamic>{};
    final id = TextEditingController(text: record?['id']?.toString() ?? 'plan-${DateTime.now().millisecondsSinceEpoch}');
    final titleMr = TextEditingController(text: (payload['titleMr'] ?? payload['title'] ?? '').toString());
    final titleHi = TextEditingController(text: (payload['titleHi'] ?? '').toString());
    final titleEn = TextEditingController(text: (payload['titleEn'] ?? '').toString());
    final descriptionMr = TextEditingController(text: (payload['descriptionMr'] ?? payload['description'] ?? '').toString());
    final descriptionHi = TextEditingController(text: (payload['descriptionHi'] ?? '').toString());
    final descriptionEn = TextEditingController(text: (payload['descriptionEn'] ?? '').toString());
    final price = TextEditingController(text: (payload['price'] ?? '').toString());
    final validity = TextEditingController(text: (payload['validityDays'] ?? '').toString());
    final benefits = TextEditingController(text: payload['benefits'] is List ? (payload['benefits'] as List).join('\n') : (payload['benefits'] ?? '').toString());
    final activationRule = TextEditingController(text: (payload['activationRule'] ?? 'पेमेंटची सर्व्हरवर पडताळणी झाल्यानंतरच सक्रिय करणे').toString());
    final order = TextEditingController(text: (payload['sortOrder'] ?? payload['order'] ?? 100).toString());
    bool published = payload['isPublished'] == true;
    bool visible = payload['isVisible'] != false;
    bool active = payload['isActive'] != false;
    bool allowRenewal = payload['allowRenewal'] == true;
    bool allowUpgrade = payload['allowUpgrade'] == true;
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: Text(record == null ? 'नवीन Subscription Plan' : 'Subscription Plan संपादित करा'),
          content: SizedBox(
            width: 560,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: id,
                    enabled: record == null,
                    decoration: const InputDecoration(labelText: 'Plan ID *'),
                    validator: (v) => v != null && RegExp(r'^[a-zA-Z0-9_-]{1,120}
    if (_collection == 'officialWebsites') {
      await _editOfficialWebsite(record: record);
      return;
    }
    if (_collection == 'shortVideos') {
      await _editShortVideo(record: record);
      return;
    }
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
).hasMatch(v.trim()) ? null : 'फक्त English अक्षरे, अंक, _ आणि - वापरा.',
                  ),
                  TextFormField(controller: titleMr, decoration: const InputDecoration(labelText: 'प्लॅनचे नाव (मराठी) *'), validator: (v) => v == null || v.trim().isEmpty ? 'मराठी नाव आवश्यक आहे.' : null),
                  TextFormField(controller: titleHi, decoration: const InputDecoration(labelText: 'प्लॅनचे नाव (हिंदी)')),
                  TextFormField(controller: titleEn, decoration: const InputDecoration(labelText: 'प्लॅनचे नाव (English)')),
                  TextFormField(controller: descriptionMr, maxLines: 2, decoration: const InputDecoration(labelText: 'वर्णन (मराठी)')),
                  TextFormField(controller: descriptionHi, maxLines: 2, decoration: const InputDecoration(labelText: 'वर्णन (हिंदी)')),
                  TextFormField(controller: descriptionEn, maxLines: 2, decoration: const InputDecoration(labelText: 'वर्णन (English)')),
                  TextFormField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'किंमत (₹) *'), validator: (v) { final n = num.tryParse((v ?? '').trim()); return n != null && n >= 0 && n <= 10000000 ? null : 'वैध किंमत द्या.'; }),
                  TextFormField(controller: validity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'वैधता (दिवस) *'), validator: (v) { final n = int.tryParse((v ?? '').trim()); return n != null && n > 0 && n <= 3650 ? null : '1 ते 3650 दिवस द्या.'; }),
                  TextFormField(controller: benefits, maxLines: 4, decoration: const InputDecoration(labelText: 'प्लॅनचे फायदे (प्रत्येक ओळीत एक फायदा)')),
                  TextFormField(controller: activationRule, maxLines: 2, decoration: const InputDecoration(labelText: 'सक्रिय करण्याची अट / Admin सूचना')),
                  TextFormField(controller: order, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'क्रम (Order)'), validator: (v) => int.tryParse((v ?? '').trim()) == null ? 'क्रमांक द्या.' : null),
                  const Divider(height: 24),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('प्रकाशित करा'), value: published, onChanged: (v) => refreshDialog(() => published = v)),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('ग्राहकांना दाखवा'), value: visible, onChanged: (v) => refreshDialog(() => visible = v)),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('प्लॅन सक्रिय ठेवा'), value: active, onChanged: (v) => refreshDialog(() => active = v)),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Renewal परवानगी'), value: allowRenewal, onChanged: (v) => refreshDialog(() => allowRenewal = v)),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Upgrade परवानगी'), value: allowUpgrade, onChanged: (v) => refreshDialog(() => allowUpgrade = v)),
                  const Text('टीप: या अटी व पर्याय Staging मध्ये जतन होतात. प्रत्यक्ष पेमेंट पडताळणी, सदस्यत्व सक्रियकरण आणि Renewal/Upgrade नियम लागू करण्यासाठी स्वतंत्र सुरक्षित Subscription API आवश्यक आहे.', style: TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करा')),
            FilledButton(onPressed: () { if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true); }, child: const Text('सेव्ह करा')),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      try {
        final benefitList = benefits.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        await widget.api.saveAdminContent('subscriptionPlans', id.text.trim(), {
          'title': titleMr.text.trim(),
          'titleMr': titleMr.text.trim(),
          'titleHi': titleHi.text.trim(),
          'titleEn': titleEn.text.trim(),
          'description': descriptionMr.text.trim(),
          'descriptionMr': descriptionMr.text.trim(),
          'descriptionHi': descriptionHi.text.trim(),
          'descriptionEn': descriptionEn.text.trim(),
          'price': num.parse(price.text.trim()),
          'currency': 'INR',
          'validityDays': int.parse(validity.text.trim()),
          'benefits': benefitList,
          'activationRule': activationRule.text.trim(),
          'sortOrder': int.parse(order.text.trim()),
          'isPublished': published,
          'isVisible': visible,
          'isActive': active,
          'allowRenewal': allowRenewal,
          'allowUpgrade': allowUpgrade,
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Subscription Plan Staging मध्ये सेव्ह झाला.')));
        _reload();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Plan सेव्ह झाला नाही: $error')));
      }
    }
    for (final controller in [id, titleMr, titleHi, titleEn, descriptionMr, descriptionHi, descriptionEn, price, validity, benefits, activationRule, order]) {
      controller.dispose();
    }
  }

  Future<void> _edit({Map<String, dynamic>? record}) async {
    if (_collection == 'subscriptionPlans') {
      await _editSubscriptionPlan(record: record);
      return;
    }
    if (_collection == 'officialWebsites') {
      await _editOfficialWebsite(record: record);
      return;
    }
    if (_collection == 'shortVideos') {
      await _editShortVideo(record: record);
      return;
    }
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
