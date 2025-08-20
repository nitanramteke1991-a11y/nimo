import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/screens/camera/camera_screen.dart';

class AddImageContainer extends StatefulWidget {
  const AddImageContainer(
      {required this.getImage,
      this.height = 150,
      this.initialImage = '',
      this.wight = double.infinity,
      this.borderRadius = BorderRadius.zero,
      this.imageFit = BoxFit.contain,
      this.magin,
      super.key});
  final Function(File) getImage;
  final double height;
  final double wight;
  final BorderRadius borderRadius;
  final BoxFit imageFit;
  final String initialImage;
  final EdgeInsets? magin;

  @override
  State<AddImageContainer> createState() => _AddImageContainerState();
}

class _AddImageContainerState extends State<AddImageContainer> {
  dynamic takemImage;
  @override
  void initState() {
    if (widget.initialImage != '') {
      takemImage = widget.initialImage;
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
            context,
            CupertinoPageRoute(
                builder: (ctx) => MyCameraScreen(
                      getImage: (image) {
                        widget.getImage(image);
                        setState(() {
                          takemImage = image;
                        });
                      },
                    )));
      },
      child: Container(
          height: widget.height,
          width: widget.wight,
          margin: widget.magin ?? const EdgeInsets.all(10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: widget.borderRadius == BorderRadius.zero
                  ? BorderRadius.circular(10)
                  : widget.borderRadius,
              border: Border.all(color: myGrey.withOpacity(0.9))),
          child: takemImage == null
              ? const Icon(
                  Icons.image,
                )
              : SizedBox(
                  height: widget.height,
                  width: widget.wight,
                  child: ClipRRect(
                    borderRadius: widget.borderRadius == BorderRadius.zero
                        ? BorderRadius.circular(10)
                        : widget.borderRadius,
                    child: showImage(takemImage!, fit: widget.imageFit),
                  ),
                )),
    );
  }
}
