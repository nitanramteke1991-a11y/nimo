import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:nimo/screens/login/login_screen.dart';
import 'package:nimo/staging/nimo_staging_api.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _tab = 0;
  late Future<List<Map<String, dynamic>>> _services;
  late Future<List<Map<String, dynamic>>> _categories;
  late Future<List<Map<String, dynamic>>> _applications;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _services = widget.api.getCustomerCatalog('services');
    _categories = widget.api.getCustomerCatalog('categories');
    _applications = widget.api.getApplications();
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await Future.wait([_services, _categories, _applications]);
    } catch (_) {
      // Each tab displays its own retryable error state.
    }
  }

  Future<void> _logout() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['NiMo', 'सर्व सेवा', 'माझे अर्ज'];
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        title: Text(titles[_tab]),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'लॉगआउट'),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _homeTab(),
          _servicesTab(),
          _applicationsTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'होम'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'सेवा'),
          NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'माझे अर्ज'),
        ],
      ),
    );
  }

  Widget _homeTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE91E63), Color(0xFFAD1457)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NiMo Online Services', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('सर्व सेवा एकाच ठिकाणी!', style: TextStyle(color: Colors.white, fontSize: 15)),
                SizedBox(height: 12),
                Text('सरकारी आणि नागरिक सेवा सहजपणे मिळवा.', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('लोकप्रिय सेवा', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _servicePreview(),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => setState(() => _tab = 1),
            icon: const Icon(Icons.apps),
            label: const Text('सर्व सेवा पहा'),
          ),
        ],
      ),
    );
  }

  Widget _servicePreview() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _services,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) return _errorCard('सेवा लोड झाल्या नाहीत.');
      final items = (snapshot.data ?? []).take(4).toList();
      if (items.isEmpty) return _emptyCard('सध्या सेवा उपलब्ध नाहीत.');
      return Column(
        children: items.map((item) => _serviceTile(item)).toList(),
      );
    },
  );

  Widget _servicesTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _categories,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done || snapshot.hasError || (snapshot.data ?? []).isEmpty) {
                return const SizedBox.shrink();
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: snapshot.data!.map((category) => Chip(
                  avatar: const Icon(Icons.category_outlined, size: 17),
                  label: Text(category['name']?.toString() ?? 'Category'),
                  backgroundColor: const Color(0xFFFCE4EC),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _services,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) return _errorCard('सेवा लोड झाल्या नाहीत. इंटरनेट तपासून पुन्हा प्रयत्न करा.');
              final items = snapshot.data ?? [];
              if (items.isEmpty) return _emptyCard('सध्या कोणतीही सक्रिय सेवा उपलब्ध नाही.');
              return Column(children: items.map(_serviceTile).toList());
            },
          ),
        ],
      ),
    );
  }

  Widget _serviceTile(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final price = item['price'];
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFCE4EC),
          child: Icon(Icons.article_outlined, color: Color(0xFFE91E63)),
        ),
        title: Text(item['name']?.toString() ?? 'सेवा', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          if ((item['details']?.toString() ?? '').isNotEmpty) item['details'].toString(),
          if (price != null) 'शुल्क: ₹$price',
        ].join('\n')),
        isThreeLine: (item['details']?.toString() ?? '').isNotEmpty && price != null,
        trailing: const Icon(Icons.chevron_right),
        onTap: id.isEmpty ? null : () => _openService(item),
      ),
    );
  }

  Future<void> _openService(Map<String, dynamic> service) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CustomerApplyScreen(api: widget.api, service: service)),
    );
    if (created == true && mounted) {
      setState(() {
        _tab = 2;
        _applications = widget.api.getApplications();
      });
    }
  }

  Widget _applicationsTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _applications,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return _errorCard('तुमचे अर्ज लोड झाले नाहीत.');
          final items = snapshot.data ?? [];
          if (items.isEmpty) return _emptyCard('तुम्ही अजून कोणताही अर्ज केलेला नाही.');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.description, color: Color(0xFFE91E63)),
                  title: Text('अर्ज क्र. ${item['application_number'] ?? item['id'] ?? '-'}'),
                  subtitle: Text('स्थिती: ${item['status'] ?? '-'}  •  पेमेंट: ${item['payment_status'] ?? '-'}'),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _errorCard(String message) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: _refresh, child: const Text('पुन्हा प्रयत्न करा')),
      ]),
    ),
  );

  Widget _emptyCard(String message) => Card(
    child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(message))),
  );
}

class CustomerApplyScreen extends StatefulWidget {
  const CustomerApplyScreen({required this.api, required this.service, super.key});
  final NimoStagingApi api;
  final Map<String, dynamic> service;

  @override
  State<CustomerApplyScreen> createState() => _CustomerApplyScreenState();
}

class _CustomerApplyScreenState extends State<CustomerApplyScreen> {
  final Map<String, TextEditingController> _controllers = {};
  bool _saving = false;

  List<Map<String, dynamic>> get _fields {
    final raw = widget.service['fromInputs'];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _fields.length; i++) {
      final field = _fields[i];
      _controllers['$i'] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    for (var i = 0; i < _fields.length; i++) {
      final field = _fields[i];
      final required = field['required'] == true || field['isRequired'] == true;
      if (required && (_controllers['$i']?.text.trim().isEmpty ?? true)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${field['label'] ?? field['name'] ?? 'आवश्यक माहिती'} भरा.')),
        );
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final formData = <Map<String, dynamic>>[];
      for (var i = 0; i < _fields.length; i++) {
        final field = _fields[i];
        formData.add({
          'label': field['label']?.toString() ?? field['name']?.toString() ?? 'माहिती ${i + 1}',
          'value': _controllers['$i']?.text.trim() ?? '',
        });
      }
      final result = await widget.api.createCustomerApplication(
        serviceId: widget.service['id'].toString(),
        formData: formData,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('अर्ज नोंदवला. अर्ज क्रमांक: ${result['id']}')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException ? error.message : 'अर्ज नोंदवता आला नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    return Scaffold(
      appBar: AppBar(
        title: const Text('सेवेचा अर्ज'),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(service['name']?.toString() ?? 'सेवा', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (service['details'] != null) Text(service['details'].toString()),
          if (service['price'] != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('शुल्क: ₹${service['price']}', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 18),
          if (_fields.isEmpty)
            const Text('या सेवेसाठी अर्ज फॉर्म अजून उपलब्ध नाही. कृपया सेवा केंद्राशी संपर्क साधा.'),
          for (var i = 0; i < _fields.length; i++) ...[
            TextFormField(
              controller: _controllers['$i'],
              decoration: InputDecoration(
                labelText: '${_fields[i]['label'] ?? _fields[i]['name'] ?? 'माहिती ${i + 1}'}',
                border: const OutlineInputBorder(),
              ),
              keyboardType: _fields[i]['type'] == 'number' ? TextInputType.number : TextInputType.text,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _saving || _fields.isEmpty ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
              child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('अर्ज सबमिट करा'),
            ),
          ),
        ],
      ),
    );
  }
}
