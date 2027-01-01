import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/payment/payment_screen.dart';
import 'package:nimo/staging/nimo_staging_api.dart';

class PlanDetailsScreen extends StatefulWidget {
  const PlanDetailsScreen({super.key});
  @override
  State<PlanDetailsScreen> createState() => _PlanDetailsScreenState();
}

class _PlanDetailsScreenState extends State<PlanDetailsScreen> {
  final NimoStagingApi _api = NimoStagingApi();
  late Future<List<Map<String, dynamic>>> _plansFuture;
  Map<String, dynamic>? _subscription;
  bool _loadingSubscription = true;
  bool _activating = false;

  @override
  void initState() {
    super.initState();
    _plansFuture = _api.getCustomerContent('subscriptionPlans');
    _loadSubscription();
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  Future<void> _loadSubscription() async {
    try {
      final data = await _api.getMySubscription();
      if (!mounted) return;
      setState(() {
        _subscription = data['current'] is Map
            ? Map<String, dynamic>.from(data['current'] as Map)
            : null;
        _loadingSubscription = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSubscription = false);
    }
  }

  Map<String, dynamic> _payload(Map<String, dynamic> record) =>
      record['payload'] is Map
          ? Map<String, dynamic>.from(record['payload'] as Map)
          : record;

  String _title(Map<String, dynamic> plan) =>
      (plan['titleMr'] ?? plan['title'] ?? plan['name'] ?? 'Subscription').toString();
  int _price(Map<String, dynamic> plan) =>
      int.tryParse((plan['price'] ?? plan['amount'] ?? 0).toString()) ?? 0;
  int _validity(Map<String, dynamic> plan) =>
      int.tryParse((plan['validityDays'] ?? plan['durationDays'] ?? plan['validity'] ?? 0).toString()) ?? 0;
  List<String> _benefits(Map<String, dynamic> plan) {
    final raw = plan['benefits'] ?? plan['details'];
    return raw is List ? raw.map((e) => e.toString()).toList() : <String>[];
  }

  Future<void> _selectPlan(Map<String, dynamic> record) async {
    final id = (record['id'] ?? record['documentId'] ?? '').toString();
    final plan = _payload(record);
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('या प्लॅनचा ID उपलब्ध नाही.')),
      );
      return;
    }
    final price = _price(plan);
    if (price < 0) return;
    if (price == 0) {
      setState(() => _activating = true);
      try {
        await _api.activateFreeSubscription(id);
        await _loadSubscription();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('मोफत Subscription सक्रिय झाले.')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
        }
      } finally {
        if (mounted) setState(() => _activating = false);
      }
      return;
    }
    final result = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => RazorpayPayment(amount: price, subscriptionPlanId: id),
    ));
    if (result == true) await _loadSubscription();
  }

  Color _cardColor(String type) {
    switch (type.toLowerCase()) {
      case 'silver': return const Color(0xFF874D91);
      case 'gold': return const Color(0xFFB77916);
      case 'diamond': return const Color(0xFFB52A78);
      default: return myPrimaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: myAppBar(context: context, title: 'माझी Subscription'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _plansFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Plans मिळू शकले नाहीत. पुन्हा प्रयत्न करा.'));
          }
          final records = (snapshot.data ?? []).where((record) {
            final p = _payload(record);
            final published = p['isPublished'] == true ||
                p['published'] == true || p['status'] == 'published';
            return published && p['isVisible'] != false && p['visible'] != false &&
                p['isActive'] != false && p['active'] != false;
          }).toList();

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _plansFuture = _api.getCustomerContent('subscriptionPlans'));
              await _loadSubscription();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loadingSubscription)
                  const LinearProgressIndicator()
                else if (_subscription != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('सध्याचा सक्रिय प्लॅन',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(((_subscription!['plan'] as Map?)?['titleMr'] ??
                          (_subscription!['plan'] as Map?)?['title'] ??
                          _subscription!['planId'] ?? '').toString()),
                      Text('वैधता समाप्त: ${_subscription!['endsAt'] ?? ''}'),
                    ]),
                  ),
                  const SizedBox(height: 18),
                ],
                if (records.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 50),
                    child: Center(child: Text('सध्या कोणतेही प्रकाशित प्लॅन उपलब्ध नाहीत.')),
                  ),
                ...records.map((record) {
                  final plan = _payload(record);
                  final color = _cardColor((plan['planType'] ?? plan['type'] ?? '').toString());
                  final price = _price(plan);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    color: color,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_title(plan), style: const TextStyle(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(price == 0 ? 'मोफत' : '₹$price',
                          style: const TextStyle(color: Colors.white, fontSize: 28)),
                        Text('वैधता: ${_validity(plan)} दिवस',
                          style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 12),
                        ..._benefits(plan).map((benefit) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            const Icon(Icons.check_circle, color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(benefit,
                              style: const TextStyle(color: Colors.white))),
                          ]),
                        )),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _activating ? null : () => _selectPlan(record),
                            child: Text(price == 0 ? 'मोफत सक्रिय करा' : 'Razorpay ने खरेदी करा'),
                          ),
                        ),
                      ]),
                    ),
                  );
                }),
                if (_activating) const Center(child: CircularProgressIndicator()),
              ],
            ),
          );
        },
      ),
    );
  }
}
