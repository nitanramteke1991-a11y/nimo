import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/widgets/common_image_view.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsCard extends StatelessWidget {
  const NewsCard(
      {super.key,
      required this.link,
      required this.title,
      required this.image,
      required this.dateTime});
  final String title;
  final String link;
  final DateTime dateTime;
  final String image;
  static String getTimeAgo(DateTime postedTime) {
    final now = DateTime.now();
    final difference = now.difference(postedTime);

    if (difference.inDays > 0) {
      final days = difference.inDays;
      return '${days == 1 ? '1 day' : '$days days'} ago';
    } else if (difference.inHours > 0) {
      final hours = difference.inHours;
      return '${hours == 1 ? '1 hour' : '$hours hours'} ago';
    } else if (difference.inMinutes > 0) {
      final minutes = difference.inMinutes;
      return '${minutes == 1 ? '1 min' : '$minutes mins'} ago';
    } else {
      return 'just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 8),
      child: InkWell(
        onTap: () async {
          if (await canLaunchUrl(Uri.parse(link))) {
            launchUrl(Uri.parse(link));
          }
        },
        child: Card(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CommonImageView(
                      height: 50,
                      width: 50,
                      url: image.isNotEmpty
                          ? image
                          : "https://img.freepik.com/premium-vector/d-label-with-megaphone-speech-bubble-with-news-message_348818-2353.jpg?semt=ais_hybrid",
                    ),
                  ),
                ),
                Expanded(
                  // Removed `const`
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: myBlack,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    getTimeAgo(dateTime),
                    style: const TextStyle(color: myWhite, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
