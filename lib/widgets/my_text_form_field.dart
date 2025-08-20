import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';

class MyTextFormField extends StatelessWidget {
  const MyTextFormField(
      {super.key,
      required TextEditingController textEditingController,
      required this.hintText,
      this.readOnly = false,
      this.validator,
      this.maxLine = 1,
      this.keyboardType = TextInputType.name,
      this.label = ''})
      : _textEditingController = textEditingController;

  final TextEditingController _textEditingController;
  final String hintText;
  final String label;
  final int maxLine;
  final String? Function(String? value)? validator;
  final TextInputType keyboardType;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != '') MyboldText(text: label, size: 15),
          const SizedBox(
            height: 5,
          ),
          TextFormField(
              maxLines: maxLine,
              keyboardType: keyboardType,
              enabled: !readOnly,
              controller: _textEditingController,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                contentPadding: EdgeInsets.symmetric(
                    horizontal: 15, vertical: maxLine > 1 ? 10 : 1),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                hintText: hintText,
              ),
              validator: validator ??
                  (value) {
                    return null;
                  }),
        ],
      ),
    );
  }
}
