import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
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

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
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
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        title: Text(_isAdmin ? 'NiMo Admin' : 'NiMo Manager/Operator'),
        actions: [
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
  bool _saving = false;
  String? _downloadingDocumentId;

  @override
  void initState() {
    super.initState();
    _application = widget.api.getApplication(widget.applicationId);
    _documents = widget.api.getApplicationDocuments(widget.applicationId);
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
                'कागदपत्रे आणि डाउनलोड सुविधा पुढील टप्प्यात जोडली जातील. या Staging आवृत्तीत Production डेटा वापरला जात नाही.',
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
