import 'dart:convert';
import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
import 'package:nimo/staging/staging_content_screen.dart';
import 'package:nimo/staging/staging_manager_operators_screen.dart';
import 'package:nimo/screens/login/login_screen.dart';

class StagingDashboard extends StatefulWidget {
  const StagingDashboard({required this.role, required this.api, super.key});

  final String role;
  final NimoStagingApi api;

  @override
  State<StagingDashboard> createState() => _StagingDashboardState();
}

class _StagingDashboardState extends State<StagingDashboard> {
  late Future<List<Map<String, dynamic>>> _applications;

  bool get _isAdmin => widget.role == 'admin';

  @override
  void initState() {
    super.initState();
    _applications = widget.api.getApplications();
  }

  void _refresh() {
    setState(() => _applications = widget.api.getApplications());
  }

  Future<void> _openCatalog(String kind) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StagingCatalogScreen(api: widget.api, kind: kind),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StagingNotificationsScreen(api: widget.api, isAdmin: _isAdmin),
    ));
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        title: Text(_isAdmin ? 'NiMo Admin' : 'NiMo Manager/Operator'),
        actions: [
          if (_isAdmin) ...[
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => StagingManagerOperatorsScreen(api: widget.api)),
              ),
              icon: const Icon(Icons.manage_accounts),
              tooltip: 'Manager/Operator खाते',
            ),
            IconButton(
              onPressed: () => _openCatalog('services'),
              icon: const Icon(Icons.miscellaneous_services),
              tooltip: 'सेवा व्यवस्थापन',
            ),
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => StagingContentScreen(api: widget.api)),
              ),
              icon: const Icon(Icons.campaign),
              tooltip: 'बॅनर आणि बातम्या',
            ),
            IconButton(
              onPressed: () => _openCatalog('categories'),
              icon: const Icon(Icons.category),
              tooltip: 'Category व्यवस्थापन',
            ),
          ],
          IconButton(onPressed: _openNotifications, icon: const Icon(Icons.notifications_none), tooltip: 'सूचना'),
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Logout'),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: const Color(0xFFFCE4EC),
            child: Text(
              _isAdmin ? 'प्रशासक डॅशबोर्ड • Staging' : 'Manager/Operator डॅशबोर्ड • Staging',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _applications,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return _errorView(error is NimoApiException ? error.message : 'अर्ज लोड झाले नाहीत.');
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('सध्या कोणतेही अर्ज उपलब्ध नाहीत.'));
                }
                return RefreshIndicator(
                  onRefresh: () async => _refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final id = item['id']?.toString() ?? '';
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.description)),
                          title: Text('अर्ज क्र. ${item['application_number'] ?? id}'),
                          subtitle: Text('स्थिती: ${item['status'] ?? '-'}\nपेमेंट: ${item['payment_status'] ?? '-'}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: id.isEmpty
                              ? null
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => StagingApplicationDetail(
                                        applicationId: id,
                                        api: widget.api,
                                        isAdmin: _isAdmin,
                                      ),
                                    ),
                                  ).then((_) => _refresh()),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _refresh, child: const Text('पुन्हा प्रयत्न करा')),
            ],
          ),
        ),
      );
}

class StagingNotificationsScreen extends StatefulWidget {
  const StagingNotificationsScreen({required this.api, required this.isAdmin, super.key});
  final NimoStagingApi api;
  final bool isAdmin;

  @override
  State<StagingNotificationsScreen> createState() => _StagingNotificationsScreenState();
}

class _StagingNotificationsScreenState extends State<StagingNotificationsScreen> {
  late Future<List<Map<String, dynamic>>> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.api.getNotifications();
  }

  void _reload() => setState(() => _items = widget.api.getNotifications());

  Future<void> _open(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    final applicationId = item['applicationId']?.toString() ?? '';
    try {
      if (id.isNotEmpty) await widget.api.markNotificationRead(id);
      if (!mounted) return;
      if (applicationId.isNotEmpty) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => StagingApplicationDetail(
            applicationId: applicationId,
            api: widget.api,
            isAdmin: widget.isAdmin,
          ),
        ));
      }
    } catch (error) {
      if (mounted) {
        final message = error is NimoApiException ? error.message : 'सूचना उघडता आली नाही.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('सूचना'),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
      actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text(snapshot.error is NimoApiException ? (snapshot.error as NimoApiException).message : 'सूचना मिळाल्या नाहीत.'));
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const Center(child: Text('सध्या नवीन सूचना नाहीत.'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final item = items[index];
            final unread = item['readAt'] == null;
            return Card(
              child: ListTile(
                leading: Icon(unread ? Icons.notifications_active : Icons.notifications_none, color: unread ? const Color(0xFFE91E63) : Colors.grey),
                title: Text(item['title']?.toString() ?? 'NiMo सूचना'),
                subtitle: Text(item['body']?.toString() ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(item),
              ),
            );
          },
        );
      },
    ),
  );
}

class StagingCatalogScreen extends StatefulWidget {
  const StagingCatalogScreen({required this.api, required this.kind, super.key});

  final NimoStagingApi api;
  final String kind;

  @override
  State<StagingCatalogScreen> createState() => _StagingCatalogScreenState();
}

class _StagingCatalogScreenState extends State<StagingCatalogScreen> {
  late Future<List<Map<String, dynamic>>> _items;
  bool _saving = false;

  bool get _services => widget.kind == 'services';
  String get _title => _services ? 'सेवा व्यवस्थापन' : 'Category व्यवस्थापन';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setStateIfMounted(() => _items = widget.api.getCatalog(widget.kind));
  }

  void setStateIfMounted(VoidCallback callback) {
    if (mounted) setState(callback);
  }

  Future<void> _uploadMedia(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw const NimoApiException('फाईल वाचता आली नाही.');
      }
      final extension = (file.extension ?? '').toLowerCase();
      final contentType = extension == 'pdf'
          ? 'application/pdf'
          : (extension == 'png' ? 'image/png' : 'image/jpeg');
      setStateIfMounted(() => _saving = true);
      final uploaded = await widget.api.uploadCatalogMedia(
        widget.kind, id, bytes, contentType,
      );
      final originalPayload = item['payload'] is Map
          ? Map<String, dynamic>.from(item['payload'] as Map)
          : <String, dynamic>{};
      final existingMedia = originalPayload['privateMedia'] is List
          ? List<dynamic>.from(originalPayload['privateMedia'] as List)
          : <dynamic>[];
      existingMedia.add({
        'storageKey': uploaded['storageKey'],
        'contentType': uploaded['contentType'],
        'sizeBytes': uploaded['sizeBytes'],
        'name': file.name,
      });
      originalPayload['privateMedia'] = existingMedia;
      await widget.api.saveCatalogRecord(widget.kind, id, {
        'name': item['name'],
        'active': item['active'] == true,
        'payload': originalPayload,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('फाईल सुरक्षित Private R2 मध्ये अपलोड झाली.')),
      );
      _load();
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException ? error.message : 'फाईल अपलोड करता आली नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _viewMedia(Map<String, dynamic> item) async {
    final payload = item['payload'] is Map
        ? Map<String, dynamic>.from(item['payload'] as Map)
        : <String, dynamic>{};
    final media = payload['privateMedia'] is List
        ? (payload['privateMedia'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    if (media.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('या नोंदीसाठी अपलोड केलेली फाईल नाही.')));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Private फाईल्स'),
        content: SizedBox(
          width: 420,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: media.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final file = media[index];
              final type = file['contentType']?.toString() ?? '';
              return ListTile(
                leading: Icon(type == 'application/pdf' ? Icons.picture_as_pdf : Icons.image),
                title: Text(file['name']?.toString() ?? 'फाईल ${index + 1}', maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(type),
                trailing: IconButton(
                  tooltip: 'सुरक्षित डाउनलोड / शेअर',
                  icon: const Icon(Icons.download),
                  onPressed: _saving ? null : () async {
                    final key = file['storageKey']?.toString() ?? '';
                    final id = item['id']?.toString() ?? '';
                    if (key.isEmpty || id.isEmpty) return;
                    setStateIfMounted(() => _saving = true);
                    try {
                      final bytes = await widget.api.downloadCatalogMedia(widget.kind, id, key);
                      final dir = await getTemporaryDirectory();
                      final safeName = (file['name']?.toString() ?? 'nimo-file').replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
                      final path = '${dir.path}/$safeName';
                      final saved = await File(path).writeAsBytes(bytes, flush: true);
                      await Share.shareXFiles([XFile(saved.path, mimeType: type)], text: 'NiMo Private Catalog File');
                    } catch (error) {
                      if (mounted) {
                        final message = error is NimoApiException ? error.message : 'फाईल डाउनलोड करता आली नाही.';
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('बंद'))],
      ),
    );
  }

  Future<void> _edit(Map<String, dynamic>? existing) async {
    final original = Map<String, dynamic>.from(existing ?? {});
    final rawPayload = original['payload'];
    final payload = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : <String, dynamic>{};
    final nameController = TextEditingController(text: original['name']?.toString() ?? '');
    final priceController = TextEditingController(text: payload['price']?.toString() ?? '');
    final discountController = TextEditingController(text: payload['discountedPrice']?.toString() ?? '');
    final detailsController = TextEditingController(text: payload['details']?.toString() ?? '');
    final benefitsController = TextEditingController(text: payload['benefits']?.toString() ?? '');
    final eligibilityController = TextEditingController(text: payload['eligibility']?.toString() ?? '');
    final exclusionsController = TextEditingController(text: payload['exlusions']?.toString() ?? payload['exclusions']?.toString() ?? '');
    final documentsController = TextEditingController(text: payload['documents']?.toString() ?? '');
    final tagsController = TextEditingController(text: (payload['tags'] is List ? (payload['tags'] as List).join(', ') : ''));
    final categoriesController = TextEditingController(text: (payload['categories'] is List ? (payload['categories'] as List).join(', ') : ''));
    final requiredDocsController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(payload['requiredDocs'] is List ? payload['requiredDocs'] : <dynamic>[]),
    );
    final formFieldsController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(payload['fromInputs'] is List ? payload['fromInputs'] : <dynamic>[]),
    );
    final languageDetailsController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(payload['langDetails'] is List ? payload['langDetails'] : <dynamic>[]),
    );
    bool active = original['active'] != false;
    String? jsonValidationError;
    final idController = TextEditingController(text: original['id']?.toString() ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'नवीन ${_services ? 'सेवा' : 'Category'}' : 'माहिती संपादित करा'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null)
                    TextField(
                      controller: idController,
                      decoration: const InputDecoration(
                        labelText: 'Unique ID (English letters/numbers)',
                        helperText: 'उदा. pan-card किंवा income-tax-return',
                      ),
                    ),
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'नाव *')),
                  if (_services) ...[
                    TextField(controller: priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'मूळ किंमत (जुनी रक्कम जशी आहे तशी)')),
                    TextField(controller: discountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount किंमत')),
                    TextField(controller: categoriesController, decoration: const InputDecoration(labelText: 'Category IDs (comma separated)')),
                    TextField(controller: tagsController, decoration: const InputDecoration(labelText: 'Tags (comma separated)')),
                    TextField(controller: detailsController, maxLines: 3, decoration: const InputDecoration(labelText: 'तपशील')),
                    TextField(controller: benefitsController, maxLines: 2, decoration: const InputDecoration(labelText: 'फायदे')),
                    TextField(controller: eligibilityController, maxLines: 2, decoration: const InputDecoration(labelText: 'पात्रता')),
                    TextField(controller: exclusionsController, maxLines: 2, decoration: const InputDecoration(labelText: 'अपात्रता / Exclusions')),
                    TextField(controller: documentsController, maxLines: 2, decoration: const InputDecoration(labelText: 'कागदपत्रांची माहिती')),
                    const SizedBox(height: 12),
                    const Align(alignment: Alignment.centerLeft, child: Text('अधिक सेवा सेटिंग्ज (JSON)', style: TextStyle(fontWeight: FontWeight.bold))),
                    TextField(
                      controller: requiredDocsController,
                      minLines: 3,
                      maxLines: 8,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        labelText: 'Required Documents',
                        helperText: 'प्रत्येक नोंदीत name आणि mandatory.front/back/status वापरा.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: formFieldsController,
                      minLines: 3,
                      maxLines: 8,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        labelText: 'फॉर्म फील्ड्स (fromInputs)',
                        helperText: 'जुन्या Marathi form field संरचनेप्रमाणे JSON array.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: languageDetailsController,
                      minLines: 3,
                      maxLines: 8,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        labelText: 'बहुभाषिक माहिती (langDetails)',
                        helperText: 'code आणि html मधील details/benefits/eligibility/exclusions/document.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (jsonValidationError != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(jsonValidationError!, style: const TextStyle(color: Colors.red)),
                      ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('सक्रिय'),
                    value: active,
                    onChanged: (value) => setDialogState(() => active = value),
                  ),
                  const Text(
                    'सेवा / Category जतन केल्यानंतर यादीतील Upload बटण वापरून JPG, PNG किंवा PDF (कमाल 10 MB) सुरक्षितपणे अपलोड करा.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    (existing == null && idController.text.trim().isEmpty)) return;
                if (_services) {
                  try {
                    final requiredDocs = jsonDecode(requiredDocsController.text);
                    final formFields = jsonDecode(formFieldsController.text);
                    final languageDetails = jsonDecode(languageDetailsController.text);
                    if (requiredDocs is! List || formFields is! List || languageDetails is! List) {
                      throw const FormatException('JSON array आवश्यक आहे.');
                    }
                    jsonValidationError = null;
                  } on FormatException {
                    setDialogState(() => jsonValidationError = 'JSON चुकीचा आहे. तिन्ही सेटिंग्जमध्ये वैध JSON array द्या.');
                    return;
                  }
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('जतन करा'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final id = existing?['id']?.toString() ?? idController.text.trim();
      final name = nameController.text.trim();
      final updatedPayload = <String, dynamic>{
        ...payload,
        'id': id,
        'name': name,
        'active': active,
      };
      if (_services) {
        num? parseAmount(String value) => num.tryParse(value.trim());
        final price = parseAmount(priceController.text);
        final discount = parseAmount(discountController.text);
        if (price != null) updatedPayload['price'] = price;
        if (discount != null) updatedPayload['discountedPrice'] = discount;
        updatedPayload['details'] = detailsController.text;
        updatedPayload['benefits'] = benefitsController.text;
        updatedPayload['eligibility'] = eligibilityController.text;
        updatedPayload['exlusions'] = exclusionsController.text;
        updatedPayload['documents'] = documentsController.text;
        updatedPayload['tags'] = tagsController.text.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty).toList();
        updatedPayload['categories'] = categoriesController.text.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty).toList();
        updatedPayload['requiredDocs'] = jsonDecode(requiredDocsController.text) as List<dynamic>;
        updatedPayload['fromInputs'] = jsonDecode(formFieldsController.text) as List<dynamic>;
        updatedPayload['langDetails'] = jsonDecode(languageDetailsController.text) as List<dynamic>;
      }
      setState(() => _saving = true);
      try {
        await widget.api.saveCatalogRecord(widget.kind, id, {
          'name': name,
          'active': active,
          'payload': updatedPayload,
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('माहिती जतन झाली.')));
        _load();
      } catch (error) {
        if (!mounted) return;
        final message = error is NimoApiException ? error.message : 'माहिती जतन करता आली नाही.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }

    nameController.dispose();
    priceController.dispose();
    discountController.dispose();
    detailsController.dispose();
    benefitsController.dispose();
    eligibilityController.dispose();
    exclusionsController.dispose();
    documentsController.dispose();
    tagsController.dispose();
    categoriesController.dispose();
    requiredDocsController.dispose();
    formFieldsController.dispose();
    languageDetailsController.dispose();
    idController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        title: Text(_title),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : () => _edit(null),
        icon: const Icon(Icons.add),
        label: Text(_services ? 'नवीन सेवा' : 'नवीन Category'),
        backgroundColor: const Color(0xFFE91E63),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(child: Text(error is NimoApiException ? error.message : 'माहिती लोड झाली नाही.'));
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) return Center(child: Text('$_title मध्ये अद्याप नोंदी नाहीत.'));
          return RefreshIndicator(
            onRefresh: () async => _load(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  child: ListTile(
                    leading: Icon(_services ? Icons.miscellaneous_services : Icons.category, color: const Color(0xFFE91E63)),
                    title: Text(item['name']?.toString() ?? item['id']?.toString() ?? '-'),
                    subtitle: Text('${item['id']} • ${item['active'] == true ? 'सक्रिय' : 'बंद'}'),
                    trailing: _saving
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Private फाईल्स पाहा / डाउनलोड',
                                onPressed: () => _viewMedia(item),
                                icon: const Icon(Icons.folder_open),
                              ),
                              IconButton(
                                tooltip: 'फोटो / PDF अपलोड',
                                onPressed: () => _uploadMedia(item),
                                icon: const Icon(Icons.upload_file),
                              ),
                              const Icon(Icons.edit),
                            ],
                          ),
                    onTap: _saving ? null : () => _edit(item),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class StagingApplicationDetail extends StatefulWidget {
  const StagingApplicationDetail({
    required this.applicationId,
    required this.api,
    required this.isAdmin,
    super.key,
  });

  final String applicationId;
  final NimoStagingApi api;
  final bool isAdmin;

  @override
  State<StagingApplicationDetail> createState() => _StagingApplicationDetailState();
}

class _StagingApplicationDetailState extends State<StagingApplicationDetail> {
  late Future<Map<String, dynamic>> _application;
  late Future<List<Map<String, dynamic>>> _documents;
  late Future<List<Map<String, dynamic>>> _managerOperators;
  late Future<List<Map<String, dynamic>>> _resubmissionRequests;
  bool _saving = false;
  String? _downloadingDocumentId;
  String? _selectedManagerOperatorId;

  @override
  void initState() {
    super.initState();
    _application = widget.api.getApplication(widget.applicationId);
    _documents = widget.api.getApplicationDocuments(widget.applicationId);
    _resubmissionRequests = widget.api.getResubmissionRequests(widget.applicationId);
    _managerOperators = widget.isAdmin
        ? widget.api.getManagerOperators()
        : Future.value(<Map<String, dynamic>>[]);
  }

  List<String> _allowedNext(String status) {
    if (widget.isAdmin) {
      switch (status) {
        case 'pending':
          return ['under_review'];
        case 'under_review':
          return ['correction_required', 'rejected'];
        case 'correction_required':
          return ['under_review'];
        case 'work_submitted':
          return ['completed', 'correction_required'];
        default:
          return [];
      }
    }
    switch (status) {
      case 'assigned':
        return ['in_progress'];
      case 'in_progress':
        return ['work_submitted'];
      default:
        return [];
    }
  }

  String _label(String status) {
    const labels = {
      'under_review': 'तपासणी सुरू',
      'correction_required': 'दुरुस्ती आवश्यक',
      'in_progress': 'काम सुरू',
      'work_submitted': 'काम सादर',
      'completed': 'पूर्ण',
      'rejected': 'नाकारले',
      'assigned': 'नेमून दिले',
      'pending': 'प्रलंबित',
    };
    return labels[status] ?? status;
  }

  Future<void> _assignManagerOperator(String managerOperatorId) async {
    setState(() => _saving = true);
    try {
      await widget.api.assignApplication(widget.applicationId, managerOperatorId);
      if (!mounted) return;
      setState(() {
        _application = widget.api.getApplication(widget.applicationId);
        _saving = false;
        _selectedManagerOperatorId = managerOperatorId;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('अर्ज Manager/Operator कडे नेमून दिला.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = error is NimoApiException
          ? error.message
          : 'अर्ज नेमून देता आला नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _changeStatus(String next) async {
    setState(() => _saving = true);
    try {
      await widget.api.updateStatus(widget.applicationId, next);
      if (!mounted) return;
      setState(() {
        _application = widget.api.getApplication(widget.applicationId);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिती बदलली: ${_label(next)}')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = error is NimoApiException ? error.message : 'स्थिती बदलता आली नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _requestCorrections() async {
    final itemsController = TextEditingController();
    final noteController = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('माहिती / कागदपत्र पुन्हा मागवा'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('प्रत्येक अपुरी माहिती किंवा कागदपत्र स्वतंत्र ओळीत लिहा.'),
              const SizedBox(height: 10),
              TextField(
                controller: itemsController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'काय अपुरे आहे? *',
                  hintText: 'उदा. आधार कार्डची मागील बाजू\\nउत्पन्नाचा दाखला',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'ग्राहकासाठी सूचना (ऐच्छिक)',
                  border: OutlineInputBorder(),
                ),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ग्राहकाला पाठवा')),
        ],
      ),
    );
    if (submitted != true || !mounted) {
      itemsController.dispose();
      noteController.dispose();
      return;
    }
    final missingItems = itemsController.text.split('\\n').map((item) => item.trim()).where((item) => item.isNotEmpty).toSet().toList();
    final note = noteController.text.trim();
    itemsController.dispose();
    noteController.dispose();
    if (missingItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('किमान एक अपुरी माहिती लिहा.')));
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.api.requestApplicationResubmission(
        widget.applicationId,
        missingItems: missingItems,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      setState(() {
        _application = widget.api.getApplication(widget.applicationId);
        _documents = widget.api.getApplicationDocuments(widget.applicationId);
        _resubmissionRequests = widget.api.getResubmissionRequests(widget.applicationId);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ग्राहकाला पुन्हा कागदपत्रे पाठवण्याची सूचना दिली.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = error is NimoApiException ? error.message : 'विनंती पाठवता आली नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _downloadDocument(String documentId, String fileName) async {
    setState(() => _downloadingDocumentId = documentId);
    try {
      final bytes = await widget.api.downloadApplicationDocument(
        widget.applicationId,
        documentId,
      );
      final directory = await getTemporaryDirectory();
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final file = File('${directory.path}/${DateTime.now().millisecondsSinceEpoch}_$safeName');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'NiMo अर्ज कागदपत्र: $fileName',
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException
          ? error.message
          : 'कागदपत्र डाउनलोड करता आले नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _downloadingDocumentId = null);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('अर्ज तपशील')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _application,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            final error = snapshot.error;
            return Center(child: Text(error is NimoApiException ? error.message : 'अर्ज मिळाला नाही.'));
          }
          final app = snapshot.data!;
          final status = app['status']?.toString() ?? '';
          final nextStatuses = _allowedNext(status);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('अर्ज क्र. ${app['application_number'] ?? app['id']}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _detail('अर्ज ID', app['id']),
              _detail('ग्राहक ID', app['customer_id']),
              _detail('Manager/Operator ID', app['manager_operator_id']),
              if (widget.isAdmin && ['under_review', 'assigned'].contains(status)) ...[
                const SizedBox(height: 8),
                const Text('Manager/Operator नियुक्त करा', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _managerOperators,
                  builder: (context, managerSnapshot) {
                    if (managerSnapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (managerSnapshot.hasError) {
                      final error = managerSnapshot.error;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(error is NimoApiException
                              ? error.message
                              : 'Manager/Operator यादी लोड झाली नाही.'),
                          TextButton(
                            onPressed: () => setState(() {
                              _managerOperators = widget.api.getManagerOperators();
                            }),
                            child: const Text('पुन्हा प्रयत्न करा'),
                          ),
                        ],
                      );
                    }
                    final managers = managerSnapshot.data ?? [];
                    if (managers.isEmpty) {
                      return const Text('सध्या सक्रिय Manager/Operator खाते उपलब्ध नाही.');
                    }
                    final currentId = app['manager_operator_id']?.toString();
                    final selectedId = _selectedManagerOperatorId ??
                        (managers.any((m) => m['id'] == currentId) ? currentId : null);
                    return Column(
                      children: [
                        DropdownButtonFormField<String>(
                          value: selectedId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'खाते निवडा',
                          ),
                          items: managers.map((manager) {
                            final id = manager['id']?.toString() ?? '';
                            final name = manager['name']?.toString();
                            final email = manager['email']?.toString();
                            final label = (name != null && name.isNotEmpty)
                                ? name
                                : (email != null && email.isNotEmpty ? email : id);
                            return DropdownMenuItem<String>(
                              value: id,
                              child: Text('$label${email != null && email.isNotEmpty ? ' • $email' : ''}',
                                  overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _selectedManagerOperatorId = value),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saving || selectedId == null
                                ? null
                                : () => _assignManagerOperator(selectedId),
                            icon: const Icon(Icons.assignment_ind),
                            label: Text(_saving ? 'कृपया थांबा...' : 'अर्ज नेमून द्या'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
              _detail('स्थिती', _label(status)),
              _detail('पेमेंट स्थिती', app['payment_status']),
              const Divider(height: 28),
              const Text('अर्जाची कागदपत्रे', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _documents,
                builder: (context, documentSnapshot) {
                  if (documentSnapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (documentSnapshot.hasError) {
                    final error = documentSnapshot.error;
                    final message = error is NimoApiException
                        ? error.message
                        : 'कागदपत्रांची यादी लोड झाली नाही.';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(message),
                        TextButton(
                          onPressed: () => setState(() {
                            _documents = widget.api.getApplicationDocuments(widget.applicationId);
                          }),
                          child: const Text('पुन्हा प्रयत्न करा'),
                        ),
                      ],
                    );
                  }
                  final documents = documentSnapshot.data ?? [];
                  if (documents.isEmpty) {
                    return const Text('या अर्जासाठी कागदपत्रे उपलब्ध नाहीत.');
                  }
                  return Column(
                    children: documents.map((document) {
                      final documentId = document['id']?.toString() ?? '';
                      final fileName = document['originalName']?.toString() ?? 'कागदपत्र';
                      final kind = document['kind']?.toString() ?? '';
                      final isDownloading = _downloadingDocumentId == documentId;
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            (document['contentType']?.toString() ?? '').contains('pdf')
                                ? Icons.picture_as_pdf
                                : Icons.image,
                            color: const Color(0xFFE91E63),
                          ),
                          title: Text(fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text('$kind • ${document['createdAt'] ?? ''}'),
                          trailing: IconButton(
                            tooltip: 'डाउनलोड / शेअर',
                            onPressed: documentId.isEmpty || _downloadingDocumentId != null
                                ? null
                                : () => _downloadDocument(documentId, fileName),
                            icon: isDownloading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.download),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              if (!widget.isAdmin && ['assigned', 'in_progress'].contains(status)) ...[
                const Divider(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _requestCorrections,
                    icon: const Icon(Icons.assignment_return),
                    label: const Text('माहिती / कागदपत्र पुन्हा मागवा'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                  ),
                ),
              ],
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _resubmissionRequests,
                builder: (context, requestSnapshot) {
                  if (requestSnapshot.connectionState != ConnectionState.done || requestSnapshot.hasError || (requestSnapshot.data ?? []).isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final requests = requestSnapshot.data!;
                  return ExpansionTile(
                    title: const Text('पुन्हा मागवलेल्या माहितीचा इतिहास'),
                    children: requests.map((request) {
                      final items = request['missingItems'] is List
                          ? (request['missingItems'] as List).join(' • ')
                          : '';
                      final done = request['status'] == 'submitted';
                      return ListTile(
                        leading: Icon(done ? Icons.check_circle : Icons.hourglass_top, color: done ? Colors.green : Colors.orange),
                        title: Text(items),
                        subtitle: Text((request['responseText']?.toString().isNotEmpty ?? false)
                          ? request['responseText'].toString()
                          : (request['note']?.toString() ?? (done ? 'ग्राहकाने पुन्हा पाठवले' : 'ग्राहकाकडून प्रतीक्षा'))),
                      );
                    }).toList(),
                  );
                },
              ),
              if (nextStatuses.isNotEmpty) ...[
                const Divider(height: 28),
                const Text('पुढील स्थिती', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final next in nextStatuses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => _changeStatus(next),
                      child: Text(_saving ? 'कृपया थांबा...' : _label(next)),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              const Text(
                'कागदपत्रे सुरक्षित Staging API मधूनच मिळतात. डाउनलोड करण्यासाठी इंटरनेट आवश्यक आहे.',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _detail(String label, dynamic value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 145, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
            Expanded(child: Text(value?.toString() ?? '-')),
          ],
        ),
      );
}
