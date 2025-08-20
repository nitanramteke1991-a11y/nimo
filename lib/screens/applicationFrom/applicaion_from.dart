import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/screens/application/apply_application_screen.dart';
import 'package:nimo/widgets/submit_button.dart';

class ApplicationForm extends StatefulWidget {
  final List inputTitles; // List of strings for input field titles
  final BannerModel banner;
  final ServiceModel? service;
  final bool isApplyScreen;
  final List<Map<String, String>>? fromData;

  const ApplicationForm({
    super.key,
    required this.inputTitles,
    required this.banner,
    required this.isApplyScreen,
    this.service,
    this.fromData,
  });

  @override
  State<ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends State<ApplicationForm> {
  // List of maps to store user input
  late List<Map<String, String>> inputValues;

  @override
  void initState() {
    super.initState();
    // Initialize the list of maps with empty values
    inputValues = List.generate(
      widget.inputTitles.length,
      (index) => {widget.inputTitles[index]: ''},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Application Form"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView.builder(
          itemCount: widget.inputTitles.length,
          itemBuilder: (context, index) {
            final title = widget.inputTitles[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: TextField(
                decoration: InputDecoration(
                  labelText: title,
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  // Update the corresponding map in the list
                  setState(() {
                    inputValues[index][title] = value;
                  });
                },
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16.0),
        width: double.infinity, // Takes full width
        child: SubmitButton(
          onTap: () {
            Navigator.push(
              context,
              CupertinoPageRoute(
                builder: (ctx) => ApplyApplicationScreen(
                  banner: widget.banner,
                  service: widget.service,
                  isApplyScreen: true,
                  fromData: inputValues,
                ),
              ),
            );
          },
          lable: "Next",
          width: double.infinity, // Ensures full width
        ),
      ),
    );
  }
}
