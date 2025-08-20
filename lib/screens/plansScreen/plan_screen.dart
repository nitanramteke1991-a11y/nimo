import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/payment/payment_screen.dart';

class PlanDetailsScreen extends StatefulWidget {
  const PlanDetailsScreen({Key? key}) : super(key: key);

  @override
  _PlanDetailsScreenState createState() => _PlanDetailsScreenState();
}

class _PlanDetailsScreenState extends State<PlanDetailsScreen> {
  final PageController _pageController =
      PageController(viewportFraction: 0.85, initialPage: 1);
  final ValueNotifier<int> _currentIndex = ValueNotifier(0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size(MediaQuery.of(context).size.width, 60),
        child: myAppBar(context: context, title: "Choose Your Plan"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('plans').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No plans available"));
          }

          var plans = snapshot.data!.docs;

          return Column(
            children: [
              const SizedBox(
                height: 20,
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: plans.length,
                  onPageChanged: (index) {
                    _currentIndex.value = index;
                  },
                  itemBuilder: (context, index) {
                    var data = plans[index].data() as Map<String, dynamic>;
                    return _buildPlanCard(data);
                  },
                ),
              ),
              const SizedBox(height: 20),
              ValueListenableBuilder<int>(
                valueListenable: _currentIndex,
                builder: (context, index, child) {
                  return _buildAnimatedButton(
                      plans[index].data() as Map<String, dynamic>);
                },
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> data) {
    Color cardColor = _getCardColor(data['planType']);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 2,
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                data['planTitle'],
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                "₹ ${data['amount']}",
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: (data['details'] as List).map((detail) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          detail,
                          style: const TextStyle(
                              fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedButton(Map<String, dynamic> data) {
    Color buttonColor = _getCardColor(data['planType']);

    return GestureDetector(
      onTap: () {
        // Handle button action
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RazorpayPayment(
              amount: int.parse(data["amount"].toString()),
              addPaymentToWallet: true,
              application: null,
            ),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: 200,
        height: 50,
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: buttonColor.withOpacity(0.6),
              blurRadius: 10,
              spreadRadius: 2,
            )
          ],
        ),
        child: const Center(
          child: Text(
            "GET NOW",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Color _getCardColor(String planType) {
    switch (planType.toLowerCase()) {
      case 'silver':
        return const Color.fromARGB(255, 167, 69, 173);
      case 'gold':
        return const Color.fromARGB(255, 221, 0, 210);
      case 'diamond':
        return const Color.fromARGB(255, 221, 0, 129);
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentIndex.dispose();
    super.dispose();
  }
}
