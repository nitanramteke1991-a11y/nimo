import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:quill_html_editor/quill_html_editor.dart';

class MYHtmlEditor extends StatefulWidget {
  const MYHtmlEditor(
      {required this.getHtmlText,
      this.initialHtmlText = '',
      this.readOnly = false,
      super.key});
  final bool readOnly;
  final Function(String htmlText) getHtmlText;
  final String initialHtmlText;

  @override
  State<MYHtmlEditor> createState() => _MYHtmlEditorState();
}

class _MYHtmlEditorState extends State<MYHtmlEditor> {
  final QuillEditorController controller = QuillEditorController();
  List<ToolBarStyle> customToolBarList = [
    ToolBarStyle.bold,
    ToolBarStyle.italic,
    ToolBarStyle.underline,
    ToolBarStyle.strike,
    ToolBarStyle.blockQuote,
    ToolBarStyle.align,
    ToolBarStyle.clean,
    ToolBarStyle.clearHistory,
    ToolBarStyle.directionLtr,
    ToolBarStyle.directionRtl,
    ToolBarStyle.addTable,
    ToolBarStyle.editTable,
    ToolBarStyle.headerOne,
    ToolBarStyle.headerTwo,
    ToolBarStyle.indentAdd,
    ToolBarStyle.indentMinus,
    ToolBarStyle.listBullet,
    ToolBarStyle.listOrdered,
    ToolBarStyle.undo,
    ToolBarStyle.redo,
    ToolBarStyle.codeBlock,
    ToolBarStyle.link,
    ToolBarStyle.size,
    ToolBarStyle.color,
  ];
  bool loading = false;
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: widget.readOnly
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(55),
                child: myAppBar(
                    context: context,
                    title: 'Editor',
                    trailing: myIconButton(
                        onTap: () async {
                          setState(() {
                            loading = true;
                          });
                          await controller.getPlainText().then((value) {
                            debugPrint('value : $value');
                          });
                          String htmlText =
                              await controller.getText().then((value) {
                            mySnackBar(context, 'Saved !');
                            return value;
                          });
                          widget.getHtmlText(htmlText);
                          setState(() {
                            loading = false;
                            Navigator.pop(context);
                          });
                        },
                        icon: const Icon(
                          Icons.check_box_rounded,
                          color: myBlack,
                        ))),
              ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              if (!widget.readOnly)
                ToolBar(
                  toolBarColor: Colors.cyan.shade50,
                  activeIconColor: Colors.green,
                  padding: const EdgeInsets.all(15),
                  iconSize: 20,
                  toolBarConfig: customToolBarList,
                  controller: controller,

                  // customButtons: [
                  //   InkWell(onTap: () {}, child: const Icon(Icons.favorite)),
                  //   InkWell(onTap: () {}, child: const Icon(Icons.add_circle)),
                  // ],
                ),
              QuillHtmlEditor(
                  text: widget.initialHtmlText,
                  hintText: 'Type here...',
                  controller: controller,
                  isEnabled: !widget.readOnly,
                  minHeight: 300,
                  textStyle: textstyle17,
                  hintTextStyle: textDesSize15,
                  hintTextAlign: TextAlign.start,
                  padding: const EdgeInsets.only(left: 4, top: 5, right: 4),
                  hintTextPadding:
                      const EdgeInsets.only(left: 4, top: 5, right: 4),
                  backgroundColor: myWhite,
                  onFocusChanged: (hasFocus) =>
                      debugPrint('has focus $hasFocus'),
                  onTextChanged: (text) =>
                      debugPrint('widget text change $text'),
                  onEditorCreated: () => debugPrint('Editor has been loaded'),
                  onEditorResized: (height) =>
                      debugPrint('Editor resized $height'),
                  onSelectionChanged: (sel) =>
                      debugPrint('${sel.index},${sel.length}')),
            ],
          ),
        ),
      ),
    );
  }
}
