import 'dart:async';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/widgets/news_card.dart';
import 'package:nimo/widgets/youtube_video_player.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:text_3d/text_3d.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List banners = [];
  List onlyImages = [];
  int currentIndexBanners = 0;
  int currentIndexImages = 0;
  String firstTitle = "";
  String secondTitle = "";
  static const _pageSize = 10;
  final PagingController<DocumentSnapshot?, Map<String, dynamic>>
      _pagingController = PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    fetchBanners();
    _pagingController.addPageRequestListener((pageKey) {
      getNews(pageKey);
    });
  }

  String? extractYoutubeVideoId(String url) {
    final List<RegExp> patterns = [
      // Standard video URLs
      RegExp(r'^https?:\/\/(?:www\.|m\.)?youtube\.com\/.*[?&]v=([^&#]+)'),
      RegExp(r'^https?:\/\/(?:www\.|m\.)?youtube\.com\/embed\/([^/?&#]+)'),
      RegExp(r'^https?:\/\/(?:www\.|m\.)?youtu\.be\/([^/?&#]+)'),
      // Live video URLs
      RegExp(r'^https?:\/\/(?:www\.|m\.)?youtube\.com\/live\/([^/?&#]+)'),
    ];

    for (var pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return match.group(1);
      }
    }
    return null;
  }

  Future<void> fetchBanners() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('newsBanners')
        .doc('youtubeVideos')
        .get();

    if (snapshot.exists) {
      setState(() {
        banners = snapshot.data()?["banners"] ?? [];
        onlyImages = snapshot.data()?["onlyImages"] ?? [];
        firstTitle = snapshot.data()?["firstTitle"] ?? "";
        secondTitle = snapshot.data()?["secondTitle"] ?? "";
      });
    }
  }

  Future<void> getNews(DocumentSnapshot? lastDocument) async {
    Query query = FirebaseFirestore.instance
        .collection('news')
        .orderBy('createdAt', descending: true)
        .limit(_pageSize);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();
    final newsList =
        snapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();
    final isLastPage = newsList.length < _pageSize;

    if (isLastPage) {
      _pagingController.appendLastPage(newsList);
    } else {
      final nextPageKey = snapshot.docs.last;
      _pagingController.appendPage(newsList, nextPageKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: myWhite,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: myAppBar(
            context: context,
            title: AppLocalizations.of(context)!.news,
            leading: false,
            appBarColor: myPrimaryColor,
            titlecolor: myWhite),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 10),
                if (firstTitle.isNotEmpty) _buildSectionHeader(firstTitle),
                const SizedBox(height: 10),
                _buildBannerCarousel(),
                const SizedBox(height: 10),
                if (secondTitle.isNotEmpty) _buildSectionHeader(secondTitle),
                const SizedBox(height: 10),
                _buildImageCarousel(),
              ],
            ),
          ),
          PagedSliverList<DocumentSnapshot?, Map<String, dynamic>>(
            pagingController: _pagingController,
            builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
              itemBuilder: (context, news, index) {
                return NewsCard(
                  dateTime: (news["createdAt"] as Timestamp).toDate(),
                  image: news["image"] ?? "",
                  link: news["link"] ?? "",
                  title: news["title"] ?? "",
                );
              },
              noItemsFoundIndicatorBuilder: (_) =>
                  const Center(child: Text("No News Available!")),
            ),
          ),
        ],
      ),
    );
  }

  bool isLiveVideo(String url) {
    return url.contains("/live/") || url.contains("live=1");
  }

  Widget _buildBannerCarousel() {
    if (banners.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 190.0,
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 16 / 9,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => currentIndexBanners = index);
            },
          ),
          items: banners.map((banner) {
            return InkWell(
              onTap: () {
                String url = banner["videoLink"];

                String? vid = extractYoutubeVideoId(url);
                if (vid != null) {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => YouTubePlayerCard(videoId: vid),
                      ));
                } else {
                  launchUrl(Uri.parse(url));
                }
              },
              child: _buildImageContainer(banner['image']),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        AnimatedSmoothIndicator(
          activeIndex: currentIndexBanners,
          count: banners.length,
          effect: const ExpandingDotsEffect(
            activeDotColor: myPrimaryColor,
            dotColor: Colors.grey,
            dotHeight: 8,
            dotWidth: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildImageCarousel() {
    if (onlyImages.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 190.0,
            autoPlay: true,
            enlargeCenterPage: true,
            aspectRatio: 16 / 9,
            autoPlayCurve: Curves.fastOutSlowIn,
            enableInfiniteScroll: true,
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => currentIndexImages = index);
            },
          ),
          items: onlyImages
              .map((image) => InkWell(
                  onTap: () {
                    String url = image["videoUrl"];

                    String? vid = extractYoutubeVideoId(url);
                    if (vid != null) {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                YouTubePlayerCard(videoId: vid),
                          ));
                    } else {
                      launchUrl(Uri.parse(url));
                    }
                  },
                  child: _buildImageContainer(image["imageUrl"])))
              .toList(),
        ),
        const SizedBox(height: 8),
        AnimatedSmoothIndicator(
          activeIndex: currentIndexImages,
          count: banners.length,
          effect: const ExpandingDotsEffect(
            activeDotColor: myPrimaryColor,
            dotColor: Colors.grey,
            dotHeight: 8,
            dotWidth: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildImageContainer(String imageUrl) {
    return Container(
      width: MediaQuery.of(context).size.width,
      margin: const EdgeInsets.symmetric(horizontal: 5.0),
      decoration: BoxDecoration(
        color: Colors.grey,
        borderRadius: BorderRadius.circular(8.0),
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: MediaQuery.of(context).size.width,
      decoration: const BoxDecoration(color: myPrimaryColor),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Center(
        child: ThreeDText(
          text: title,
          textStyle: TextStyle(
              fontSize: MediaQuery.of(context).size.width * 0.05,
              color: myYellow,
              fontWeight: FontWeight.bold),
          depth: 5,
          style: ThreeDStyle.standard,
        ),
      ),
    );
  }
}
