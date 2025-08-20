
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:nimo/constant/constants.dart';

import 'package:http/http.dart' as http;
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:url_launcher/url_launcher.dart';
class MyPdf extends StatefulWidget {
  final String url;
  
  const MyPdf({super.key, required this.url});

  @override
  State<MyPdf> createState() => _MyPdfState();
}

class _MyPdfState extends State<MyPdf> {
  
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: PreferredSize( preferredSize: Size.fromHeight(45),child: myAppBar(context: context, title: ' ',
      trailing: IconButton(onPressed: (){
         downloadPDF(url: widget.url);
      }, icon:const  Icon(Icons.download_for_offline,color: myPrimaryColor,))
      ),),
        body: Column(
      children: [
        SizedBox(
          height: size.height * 0.035,
        ),//https://firebasestorage.googleapis.com/v0/b/bwi-nimo.appspot.com/o/services%2F0zp5HbCKfJ47i2HtSZZ0%2ForderInvoices_0KtSb8ox18brGdz3kgDN_invoice.pdf?alt=media&token=71c85c39-ff12-49a4-99fc-c3d54f10b644
        // ScreenHeader(size: size, title: widget.orderId, isBackButton: true),
        Expanded(
          child: Container(
              child: PDF().cachedFromUrl(
            widget.url,
            maxAgeCacheObject: Duration(days: 30), //duration of cache
            placeholder: (progress) => Center(child: Text('$progress %')),
            errorWidget: (error) => Center(child: Text(error.toString())),
          )),
        ),
        // ElevatedButton(
        //     style: ElevatedButton.styleFrom(
        //         backgroundColor: Colors.green,
        //         minimumSize: Size(double.infinity, 50)),
        //     onPressed: () {
        //       downloadPDF(url: widget.url);
        //     },
        //     child: Text('Download Pdf'))
      ],
    ));
  }

  

  Future<void> downloadPDF({required String url}) async {
    // if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    // } else {
    //   throw 'Could not launch';
    // }
    // Map<Permission, PermissionStatus> statuses = await [
    //   Permission.storage,
    //   //add more permission to request here.
    // ].request();

    // if (statuses[Permission.storage]!.isGranted) {
    //   final status = await Permission.storage.request();
    //   try {
    //     if (status.isGranted) {
    //       Directory directory = Directory('/storage/emulated/0/Download');

    //       var dir;

    //       if (defaultTargetPlatform == TargetPlatform.android) {
    //         dir = await getApplicationDocumentsDirectory();
    //       } else {
    //         dir = await getDownloadsDirectory();
    //       }
    //       print(directory);
    //       Fluttertoast.showToast(msg: 'Downloading...');
    //       try {
    //         var request = await http.get(Uri.parse(widget.url));
    //         var bytes = request.bodyBytes;

    //         if (defaultTargetPlatform == TargetPlatform.android) {
    //           print("INSIDE ANDROUD");
    //           const downloadsFolderPath = '/storage/emulated/0/Download/';
    //           Directory dir = Directory(downloadsFolderPath);
    //           File file = File(
    //               '${dir.toString()}/Invoice-${widget.orderId}${DateFormat('ss').format(DateTime.now())}.pdf');
    //           await file.writeAsBytes(bytes, mode: FileMode.write);
    //           Fluttertoast.showToast(msg: 'File saved:${file.toString()}.');
    //         } else {
    //           print("INSIDE IOS");
    //           Directory documents = await getApplicationDocumentsDirectory();

    //           print(documents.path);
    //           print(documents.absolute);
    //           File file = File(
    //               '${documents.path}/Invoice-${widget.orderId}${DateFormat('ss').format(DateTime.now())}.pdf');
    //           await file.writeAsBytes(bytes, mode: FileMode.write);
    //           Fluttertoast.showToast(msg: 'File Downloaded.');
    //         }
    //       } catch (error) {
    //         print('Failed to download PDF: $error');
    //       }
    //     } else {
    //       print('Permission Denied');
    //     }
    //   } catch (e) {
    //     print('$e');
    //     Fluttertoast.showToast(msg: '$e');
    //   }
    // }
  }
}




class ImageViewer extends StatelessWidget {

   const  ImageViewer({super.key,
   required this.image
   });
  final image; // Replace with your PDF link

  
  Future<void> downloadAndSaveImage(String imageUrl,context) async {
    final response = await http.get(Uri.parse(imageUrl));

    if (response.statusCode == 200) {
      // Get the image data as bytes
      Uint8List bytes = response.bodyBytes;
      String downloadsDirectory =
          (await Directory('/storage/emulated/0/Download').create()).path;
      // Specify the file path where you want to save the image
      File file = await File('${downloadsDirectory}/' +
          DateTime.now().millisecondsSinceEpoch.toString() +
          '.png');
      print(file.path);
      // Write the decoded data to the file.
      try {
        mySnackBar(
            context, '${AppLocalizations.of(context)!.startDownload}...');
        file.writeAsBytes(bytes).then((value) {
          mySnackBar(
              context, '${AppLocalizations.of(context)!.downloadComplete}...');
        });
      } catch (e) {
        mySnackBar(context, '${AppLocalizations.of(context)!.downloadFail}...');

        print(e);
      }
      // String imagePath = downloadsDirectory;

      // Create a File object and write the image bytes to it
      // File imageFile = File(imagePath);
      // await imageFile.writeAsBytes(bytes);
    } else {
      throw Exception('Failed to download image');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
           appBar: PreferredSize( preferredSize: const Size.fromHeight(45),child: myAppBar(context: context, title: " ",
           trailing: IconButton(onPressed: (){
             downloadAndSaveImage(image, context);
           }, icon: const   Icon(Icons.download_for_offline_rounded,color: myPrimaryColor,))
           ),
           
           ),

      body:  Center(child: showImage(image)),
    );
  }
}
