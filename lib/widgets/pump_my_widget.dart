import 'package:flutter/material.dart';

class PumpMyWidget extends StatefulWidget {
  const PumpMyWidget(
      {required this.widget,
      this.pumpCurves = Curves.ease,
      this.pumpDuration = const Duration(milliseconds: 100),
      super.key});

  final Widget widget;
  final Curve pumpCurves;
  final Duration pumpDuration;

  @override
  State<PumpMyWidget> createState() => _PumpMyWidgetState();
}

class _PumpMyWidgetState extends State<PumpMyWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    _animationController =
        AnimationController(vsync: this, duration: widget.pumpDuration)
          ..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.5, end: 1).animate(CurvedAnimation(
        parent: _animationController, curve: widget.pumpCurves));
    super.initState();
  }

  bool stop = false;

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
        scale: _animation,
        child: GestureDetector(
            onTap: () {
              setState(() {
                stop = !stop;
              });
              if (stop) {
                _animationController.stop();
              } else {
                // _animationController.reset();
                _animationController.repeat(reverse: true);
              }
            },
            child: widget.widget));
  }
}
