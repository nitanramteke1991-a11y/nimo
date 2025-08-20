import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';

class SubmitButton extends StatefulWidget {
  const SubmitButton(
      {required this.onTap,
      required this.lable,
      this.loading = false,
      this.color = myPrimaryColor,
      this.height = 45.0,
      this.width = double.infinity,
      this.labelsize = 16.0,
      this.tapable = true,
      this.isAtBottom = false,
      this.labelColor = Colors.white,
      this.borderColor = Colors.transparent,
      this.loaderColor = Colors.white,
      this.borderRadius = 8,
      this.margin = 2,
      super.key});

  final void Function() onTap;
  final String lable;
  final bool loading;
  final Color color;
  final double height;
  final double width;
  final double labelsize;
  final bool tapable;
  final bool isAtBottom;
  final Color labelColor;
  final Color borderColor;
  final Color loaderColor;
  final double borderRadius;
  final double margin;

  @override
  State<SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<SubmitButton> {
  bool tapped = false;
  double margin = 0.0;
  @override
  Widget build(BuildContext context) {
    if (widget.isAtBottom) {
      setState(() {
        margin = 15;
      });
    } else {
      margin = widget.margin;
    }
    return InkWell(
      onHighlightChanged: (change) {
        setState(() {
          tapped = change;
        });
      },
      onTap: widget.tapable ? widget.onTap : null,
      child: Container(
        height: widget.height,
        width: widget.width,
        alignment: Alignment.center,
        margin: EdgeInsets.only(
          bottom: margin,
          top: widget.isAtBottom ? 2 : margin,
          left: margin,
          right: margin,
        ),
        padding: tapped
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
            : null,
        child: Container(
          height: tapped ? widget.height - 0 : widget.height,
          width: tapped ? widget.width - 0 : widget.width,
          decoration: BoxDecoration(
              color: widget.tapable ? widget.color : myGrey.withOpacity(0.3),
              border: Border.all(color: widget.borderColor),
              borderRadius: BorderRadius.circular(
                  double.parse('${widget.borderRadius}'))),
          alignment: Alignment.center,
          child: widget.loading
              ? Container(
                  height: double.parse('${widget.height}'),
                  width: double.parse('${widget.height}'),
                  padding: const EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(
                    color: widget.loaderColor,
                  ),
                )
              : Text(
                  widget.lable,
                  style: TextStyle(
                      fontFamily: 'Urbanist',
                      color: widget.tapable ? widget.labelColor : myGrey,
                      fontSize: double.parse('${widget.labelsize}')),
                ),
        ),
      ),
    );
  }
}
