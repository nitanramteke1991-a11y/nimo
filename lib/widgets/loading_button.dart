import 'package:flutter/material.dart';

class LoadingButtonScreen extends StatefulWidget {
  const LoadingButtonScreen({super.key});

  @override
  State<LoadingButtonScreen> createState() => _LoadingButtonScreenState();
}

class _LoadingButtonScreenState extends State<LoadingButtonScreen> {
  bool loading = false;
  bool failed = false;
  bool success = false;

  onClick() {
    setState(() {
      loading = true;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          loading = false;
          if (!failed) {
            failed = true;
            success = false;
          } else {
            success = true;
            failed = false;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          foregroundColor: Colors.black,
          backgroundColor: Colors.white,
          centerTitle: true,
          title: const Text(
            'Loading Button',
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: MyLoadingButton(
          height: 50,
          width: 200,
          borderRadius: BorderRadius.circular(50),
          onTap: () {
            onClick();
          },
          loading: loading,
          success: success,
          failed: failed,
        ));
  }
}

class MyLoadingButton extends StatefulWidget {
  const MyLoadingButton(
      {required this.onTap,
      this.height = 50,
      this.width = 200,
      this.loading = false,
      this.success = false,
      this.failed = false,
      this.buttonColor = Colors.indigo,
      this.label = "Submit",
      this.failedLable = "Failed",
      this.successLable = "Success",
      this.faildColor = Colors.red,
      this.successColor = Colors.green,
      this.borderRadius = BorderRadius.zero,
      this.labelStyle = const TextStyle(color: Colors.white, fontSize: 17),
      super.key});

  final bool loading;
  final double height;
  final double width;
  final bool success;
  final bool failed;
  final Color buttonColor;
  final String label;
  final String failedLable;
  final String successLable;
  final Color faildColor;
  final Color successColor;
  final BorderRadius borderRadius;
  final TextStyle labelStyle;

  final void Function() onTap;

  @override
  State<MyLoadingButton> createState() => _MyLoadingButtonState();
}

class _MyLoadingButtonState extends State<MyLoadingButton> {
  Color buttonColor = Colors.indigo;
  String buttonText = 'Submit';
  bool highlightChanged = false;

  @override
  Widget build(BuildContext context) {
    if (widget.success) {
      buttonColor = widget.successColor;
      buttonText = widget.successLable;
    }
    if (widget.failed) {
      buttonColor = widget.faildColor;
      buttonText = widget.failedLable;
    }
    if (!widget.failed && !widget.success) {
      buttonColor = widget.buttonColor;
      buttonText = widget.label;
    }
    return Center(
        child: InkWell(
      borderRadius: widget.borderRadius,
      onTap: widget.onTap,
      onHighlightChanged: (value) {
        setState(() {
          highlightChanged = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        height: highlightChanged ? widget.height - 10 : widget.height,
        padding: const EdgeInsets.all(6),
        width: highlightChanged
            ? widget.width - 20
            : widget.loading
                ? widget.height
                : widget.width,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: widget.borderRadius,
        ),
        child: widget.loading
            ? const CircularProgressIndicator(
                color: Colors.white,
              )
            : FittedBox(
                child: Text(
                  buttonText,
                  style: widget.labelStyle,
                ),
              ),
      ),
    ));
  }
}
