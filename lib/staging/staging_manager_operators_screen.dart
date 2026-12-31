import 'package:flutter/material.dart';
import 'package:nimo/staging/nimo_staging_api.dart';

class StagingManagerOperatorsScreen extends StatefulWidget {
  const StagingManagerOperatorsScreen({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<StagingManagerOperatorsScreen> createState() => _StagingManagerOperatorsScreenState();
}

class _StagingManagerOperatorsScreenState extends State<StagingManagerOperatorsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController(text: 'nitanramteke1991@gmail.com');
  late Future<List<Map<String, dynamic>>> _items;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _items = widget.api.getAdminManagerOperatorInvites();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _items = widget.api.getAdminManagerOperatorInvites());

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await widget.api.addManagerOperator(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
      );
      if (!mounted) return;
      _name.clear();
      _phone.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Manager/Operator ची नोंद सेव्ह झाली. आता त्या Gmail ने Google Login करता येईल.')),
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException ? error.message : 'माहिती सेव्ह झाली नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manager/Operator खाते'),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Manager आपले तपशील मालकाला देईल. Admin येथे नाव, मोबाईल आणि Gmail नोंदवेल. नोंदवलेल्या Gmail वरूनच Google Login केल्यावर भूमिका सक्रिय होईल.',
            style: TextStyle(height: 1.45),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'पूर्ण नाव', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'नाव भरा.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(labelText: 'मोबाईल नंबर', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone), counterText: ''),
                  validator: (v) => (v == null || !RegExp(r'^\\d{10}$').hasMatch(v.trim())) ? '10 अंकी मोबाईल नंबर भरा.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Gmail ID (याच ID ने Login होईल)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
                  validator: (v) => (v == null || !RegExp(r'^[^\\s@]+@gmail\\.com$', caseSensitive: false).hasMatch(v.trim())) ? 'योग्य Gmail ID भरा.' : null,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.person_add),
                    label: Text(_saving ? 'सेव्ह होत आहे...' : 'Manager/Operator जोडा'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 32),
          const Text('नोंदवलेली खाती', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _items,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
              if (snapshot.hasError) {
                final error = snapshot.error;
                return Column(children: [
                  Text(error is NimoApiException ? error.message : 'यादी मिळाली नाही.'),
                  TextButton(onPressed: _reload, child: const Text('पुन्हा प्रयत्न करा')),
                ]);
              }
              final items = snapshot.data ?? [];
              if (items.isEmpty) return const Text('अजून कोणतीही नोंद नाही.');
              return Column(
                children: items.map((item) {
                  final active = item['active'] == true;
                  final claimed = item['claimedUid'] != null;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(claimed ? Icons.verified_user : Icons.hourglass_top, color: claimed ? Colors.green : Colors.orange)),
                      title: Text(item['name']?.toString() ?? '-'),
                      subtitle: Text('${item['phone'] ?? '-'}\n${item['email'] ?? '-'}\n${claimed ? 'Google Login सक्रिय' : 'Google Login झाल्यावर सक्रिय होईल'}'),
                      isThreeLine: true,
                      trailing: Text(active ? (claimed ? 'सक्रिय' : 'प्रलंबित') : 'बंद'),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
