import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter/src/widgets/placeholder.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:nimo/constant/constants.dart';

class FullText extends StatelessWidget {
  const FullText({super.key, required this.htmlText});
  final String htmlText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
          preferredSize: const Size.fromHeight(45),
          child: myAppBar(context: context, title: '  ')),
      body: SafeArea(
          child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: SingleChildScrollView(child: Html(data: htmlText)),
      )),
    );
  }
}
