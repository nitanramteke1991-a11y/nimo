import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
import '../payment/payment_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final NimoStagingApi _api = NimoStagingApi();
  final TextEditingController _amountController = TextEditingController();
  late Future<Map<String, dynamic>> _walletFuture;

  @override
  void initState() {
    super.initState();
    _walletFuture = _api.getMyWallet();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _api.dispose();
    super.dispose();
  }

  void _refresh() => setState(() => _walletFuture = _api.getMyWallet());

  Future<void> _addMoney() async {
    _amountController.clear();
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Wallet मध्ये पैसे भरा'),
        content: TextField(
          controller: _amountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'रक्कम (₹10 ते ₹10,000)', prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: const Text('रद्द करा')),
          ElevatedButton(onPressed: () {
            final value = int.tryParse(_amountController.text.trim());
            if (value != null && value >= 10 && value <= 10000) {
              Navigator.pop(dialogContext, value);
            }
          }, child: const Text('पुढे जा')),
        ],
      ),
    );
    if (amount == null || !mounted) return;
    final result = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => RazorpayPayment(amount: amount, addPaymentToWallet: true),
    ));
    if (result == true && mounted) _refresh();
  }

  String _rupees(dynamic paise) =>
      '₹${((paise is num ? paise.toDouble() : 0) / 100).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(45),
        child: myAppBar(context: context, title: 'माझे Wallet'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: myPrimaryColor,
        onPressed: _addMoney,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('पैसे भरा', style: TextStyle(color: Colors.white)),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _walletFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Wallet माहिती मिळाली नाही.'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _refresh, child: const Text('पुन्हा प्रयत्न करा')),
            ]));
          }
          final data = snapshot.data ?? {};
          final transactions = (data['transactions'] as List? ?? const [])
              .whereType<Map>().toList();
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: myPrimaryColor,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('उपलब्ध Wallet शिल्लक',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                    const SizedBox(height: 10),
                    Text(_rupees(data['balancePaise']),
                        style: const TextStyle(color: Colors.white, fontSize: 34,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    const Text('Wallet रक्कम Subscription पेमेंटपासून स्वतंत्र आहे.',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
                const SizedBox(height: 24),
                const Text('व्यवहार इतिहास',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                if (transactions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 36),
                    child: Center(child: Text('अजून कोणताही Wallet व्यवहार नाही.')),
                  )
                else
                  ...transactions.map((tx) {
                    final kind = tx['kind']?.toString() ?? 'transaction';
                    final credit = kind == 'topup' || kind == 'credit';
                    final date = DateTime.tryParse(tx['created_at']?.toString() ?? '');
                    final title = tx['description']?.toString() ??
                        (credit ? 'Wallet मध्ये पैसे जमा' : 'Wallet मधून पेमेंट');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        child: Icon(credit ? Icons.south_west : Icons.north_east),
                      ),
                      title: Text(title),
                      subtitle: Text(date == null ? kind :
                          date.toLocal().toString().substring(0, 16)),
                      trailing: Text(
                        '${credit ? '+' : '-'}${_rupees(tx['amount_paise'])}',
                        style: TextStyle(fontWeight: FontWeight.w600,
                          color: credit ? Colors.green : myPrimaryColor),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
