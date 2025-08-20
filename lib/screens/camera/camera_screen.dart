import 'dart:io';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:nimo/constant/constants.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';

class MyCameraScreen extends StatefulWidget {
  const MyCameraScreen({required this.getImage, Key? key}) : super(key: key);

  final void Function(File) getImage;

  @override
  MyCameraScreenState createState() => MyCameraScreenState();
}

class MyCameraScreenState extends State<MyCameraScreen> {
  CameraController? cameraController;
  Widget? cameraPreview;
  XFile? takenImage;
  FlashMode flashMode = FlashMode.auto;

  void picKImage({cam = true}) async {
    //debugPrint(' user profile == $userProfile');
    final ImagePicker picker = ImagePicker();
    final newProfile = await picker.pickImage(
        source: cam ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 100);
    if (newProfile == null) {
    } else {
      setState(() {
        takenImage = newProfile;
      });
    }
  }

  Future<void> initializeCamera() async {
    try {
      // Check and request camera permission.
      var status = await Permission.camera.request();
      if (status.isDenied) {
        // Permission denied.
        return;
      }

      // Get the list of available cameras.
      final cameras = await availableCameras();

      // Check if any cameras are available.
      if (cameras.isEmpty) {
        debugPrint('No cameras available');
        return;
      }

      // Initialize the camera controller with the selected camera.
      cameraController = CameraController(cameras[0], ResolutionPreset.high);

      // Initialize the camera controller.
      await cameraController!.initialize();

      // Initialize the camera preview.
      cameraPreview = CameraPreview(cameraController!);

      // Update the widget state.
      setState(() {
        cameraPreview = cameraPreview;
      });
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    initializeCamera();
  }

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: myTranspsarent,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                myBackButton(context: context, iconColor: myWhite),
                const Spacer(),
                SizedBox(
                  height: 50,
                  width: 100,
                  child: SubmitButton(
                      width: 100,
                      height: 40,
                      onTap: () {
                        widget.getImage(File(takenImage!.path));
                        Navigator.pop(context);
                      },
                      color: myTranspsarent,
                      labelColor: myWhite,
                      lable: 'Done'),
                )
              ],
            ),
            Expanded(
              child: Stack(children: [
                if (takenImage == null)
                  SizedBox(
                    height: double.infinity,
                    width: double.infinity,
                    child: cameraPreview ?? const Text('No camera found'),
                  ),

                if (takenImage != null)
                  SizedBox(
                    height: double.infinity,
                    width: double.infinity,
                    child: Image.file(
                      File(takenImage!.path),
                      fit: BoxFit.cover,
                    ),
                  ),
                // Positioned(
                //   top: 0,
                //   child: SizedBox(
                //     width: size.width,
                //     child: Container(
                //       decoration: BoxDecoration(
                //           gradient: LinearGradient(
                //               colors: [
                //             myBlack.withOpacity(0.8),
                //             myTranspsarent,
                //           ],
                //               begin: Alignment.topCenter,
                //               end: Alignment.bottomCenter)),
                //       child: Row(
                //         mainAxisAlignment: MainAxisAlignment.start,
                //         children: [
                //           myBackButton(context: context, iconColor: myWhite),
                //           const Spacer(),
                //           SizedBox(
                //             height: 50,
                //             width: 100,
                //             child: SubmitButton(
                //                 width: 100,
                //                 height: 40,
                //                 onTap: () {
                //                   widget.getImage(File(takenImage!.path));
                //                   Navigator.pop(context);
                //                 },
                //                 color: myTranspsarent,
                //                 labelColor: myWhite,
                //                 lable: 'Done'),
                //           )
                //         ],
                //       ),
                //     ),
                //   ),
                // ),
                if (takenImage == null)
                  Positioned(
                      bottom: 10,
                      left: 10,
                      child: Row(
                        children: [
                          myIconButton(
                              onTap: () async {
                                await cameraController!
                                    .setFlashMode(FlashMode.off);
                                setState(() {
                                  flashMode = FlashMode.off;
                                });
                              },
                              color: flashMode == FlashMode.off
                                  ? Colors.black.withOpacity(0.1)
                                  : null,
                              icon: Icon(
                                Icons.flash_off_sharp,
                                color: flashMode == FlashMode.off
                                    ? Colors.yellow
                                    : null,
                              )),
                          myIconButton(
                              onTap: () async {
                                await cameraController!
                                    .setFlashMode(FlashMode.off);
                                setState(() {
                                  flashMode = FlashMode.auto;
                                });
                              },
                              color: flashMode == FlashMode.auto
                                  ? Colors.black.withOpacity(0.1)
                                  : null,
                              icon: Icon(
                                Icons.flash_on,
                                color: flashMode == FlashMode.auto
                                    ? Colors.yellow
                                    : null,
                              )),
                          myIconButton(
                              onTap: () async {
                                await cameraController!
                                    .setFlashMode(FlashMode.torch);
                                setState(() {
                                  flashMode = FlashMode.torch;
                                });
                              },
                              color: flashMode == FlashMode.torch
                                  ? Colors.black.withOpacity(0.1)
                                  : null,
                              icon: Icon(
                                Icons.flashlight_on,
                                color: flashMode == FlashMode.torch
                                    ? Colors.yellow
                                    : null,
                              )),
                        ],
                      )),
              ]),
            ),
            Container(
              height: 150,
              color: myPrimaryColor,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    SubmitButton(
                        width: 100,
                        height: 40,
                        onTap: () {
                          picKImage(cam: false);
                        },
                        color: myWhite,
                        labelColor: myBlack,
                        lable: 'Gallery'),
                    myIconButton(
                        radiuspre: 10,
                        size: 60,
                        color: myWhite,
                        icon:
                            takenImage != null ? const Icon(Icons.close) : null,
                        onTap: () async {
                          if (takenImage == null) {
                            if (flashMode == FlashMode.auto) {
                              await cameraController!
                                  .setFlashMode(FlashMode.torch);
                            }
                            XFile image = await cameraController!.takePicture();
                            setState(() {
                              takenImage = image;
                            });
                            if (flashMode == FlashMode.auto) {
                              await cameraController!
                                  .setFlashMode(FlashMode.off);
                            }

                            debugPrint("your image :${image.toString()}");
                          } else {
                            setState(() {
                              takenImage = null;
                            });
                          }
                        }),
                    SubmitButton(width: 100, onTap: () {}, lable: ''),
                  ]),
            )
          ],
        ),
      ),
    );
  }
}
