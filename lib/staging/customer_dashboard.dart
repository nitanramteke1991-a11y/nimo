import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:nimo/screens/login/login_screen.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
import 'package:nimo/staging/customer_language.dart';
import 'package:nimo/staging/customer_documents.dart';
import 'package:nimo/staging/customer_play_video.dart';
import 'package:nimo/staging/nimo_razorpay_checkout.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _tab = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late Future<List<Map<String, dynamic>>> _services;
  late Future<List<Map<String, dynamic>>> _categories;
  late Future<List<Map<String, dynamic>>> _applications;
  late Future<List<Map<String, dynamic>>> _homeSections;
  late Future<List<Map<String, dynamic>>> _homeBanners;
  late Future<List<Map<String, dynamic>>> _newsItems;
  late Future<List<Map<String, dynamic>>> _liveChannels;
  late Future<List<Map<String, dynamic>>> _governmentResolutions;
  late Future<List<Map<String, dynamic>>> _offlineForms;
  late Future<List<Map<String, dynamic>>> _shortVideos;
  int _activePlayIndex = 0;
  String _language = 'मराठी';

  String _t({required String mr, required String hi, required String en}) => customerText(_language, mr: mr, hi: hi, en: en);

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _services = widget.api.getCustomerCatalog('services');
    _categories = widget.api.getCustomerCatalog('categories');
    _applications = widget.api.getApplications();
    _homeSections = widget.api.getCustomerContent('homeSections');
    _homeBanners = widget.api.getCustomerContent('banners');
    _newsItems = widget.api.getCustomerContent('news');
    _liveChannels = widget.api.getCustomerContent('liveChannels');
    _governmentResolutions = widget.api.getCustomerContent('governmentResolutions');
    _offlineForms = widget.api.getCustomerContent('offlineForms');
    _shortVideos = widget.api.getCustomerContent('shortVideos');
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await Future.wait([_services, _categories, _applications, _homeSections, _homeBanners, _newsItems, _liveChannels, _governmentResolutions, _offlineForms, _shortVideos]);
    } catch (_) {
      // Each tab displays its own retryable error state.
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openApplications() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('माझे अर्ज'), backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
      body: _applicationsTab(),
    )));
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CustomerNotificationsScreen(api: widget.api),
    ));
  }

  Future<void> _openWallet() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CustomerWalletScreen(api: widget.api),
    ));
  }

  Future<void> _openSubscription() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CustomerSubscriptionScreen(api: widget.api, language: _language),
    ));
  }

  Future<void> _logout() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
        title: const Text('NiMo', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'भाषा निवडा',
            onSelected: (value) => setState(() => _language = value),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'मराठी', child: Text('मराठी')),
              PopupMenuItem(value: 'हिंदी', child: Text('हिंदी')),
              PopupMenuItem(value: 'English', child: Text('English')),
            ],
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Center(child: Text(_language, style: const TextStyle(fontWeight: FontWeight.w600)))),
          ),
          IconButton(
            onPressed: _openNotifications,
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'सूचना',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'प्रोफाइल',
            onSelected: (value) {
              if (value == 'applications') _openApplications();
              if (value == 'wallet') _openWallet();
              if (value == 'subscription') _openSubscription();
              if (value == 'logout') _logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'applications', child: ListTile(leading: Icon(Icons.description_outlined), title: Text('माझे अर्ज'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'wallet', child: ListTile(leading: Icon(Icons.account_balance_wallet_outlined), title: Text('My Wallet'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'subscription', child: ListTile(leading: Icon(Icons.workspace_premium_outlined), title: Text('My Subscription'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'logout', child: ListTile(leading: Icon(Icons.logout), title: Text('लॉगआउट'), contentPadding: EdgeInsets.zero)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: _t(mr: 'सेवा शोधा...', hi: 'सेवाएँ खोजें...', en: 'Search services...'),
                prefixIcon: const Icon(Icons.search, color: Color(0xFFE91E63)),
                suffixIcon: _searchQuery.isEmpty ? null : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); },
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _homeTab(),
                _servicesTab(),
                _newsTab(),
                _playTab(),
                const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFCE4EC),
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          if (index == 4) {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OfficialWebsiteDirectoryScreen(api: widget.api, language: _language)));
            return;
          }
          setState(() => _tab = index);
        },
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: _t(mr: 'मुख्यपृष्ठ', hi: 'होम', en: 'Home')),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: _t(mr: 'सर्व सेवा', hi: 'सभी सेवाएँ', en: 'All Services')),
          NavigationDestination(icon: Icon(Icons.newspaper_outlined), selectedIcon: Icon(Icons.newspaper_rounded), label: _t(mr: 'बातम्या', hi: 'समाचार', en: 'News')),
          NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle), label: _t(mr: 'व्हिडिओ', hi: 'वीडियो', en: 'Play')),
          NavigationDestination(icon: Icon(Icons.language_outlined), selectedIcon: Icon(Icons.language), label: _t(mr: 'अधिकृत वेबसाइट', hi: 'आधिकारिक वेबसाइट', en: 'Official Website')),
        ],
      ),
    );
  }

  Widget _newsTab() => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(_t(mr: 'लाईव्ह चॅनल', hi: 'लाइव चैनल', en: 'Live Channels'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SizedBox(
          height: 92,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _liveChannels,
            builder: (context, snapshot) {
              final items = (snapshot.data ?? []).where((e) => e['payload'] is Map).toList();
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (items.isEmpty) return const Center(child: Text('Admin कडून Live Channel लिंक जोडल्या जातील.'));
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final p = Map<String, dynamic>.from(items[index]['payload'] as Map);
                  return SizedBox(width: 180, child: Card(color: const Color(0xFFFCE4EC), child: ListTile(
                    leading: const Icon(Icons.live_tv, color: Color(0xFFE91E63)),
                    title: Text(p['title']?.toString() ?? p['name']?.toString() ?? 'Live Channel', maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: const Text('LIVE'),
                    onTap: () => _openNewsLink(p['url']?.toString() ?? p['link']?.toString()),
                  )));
                },
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(_t(mr: 'ब्रेकिंग न्यूज', hi: 'ब्रेकिंग न्यूज़', en: 'Breaking News'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _newsItems,
          builder: (context, snapshot) {
            final items = (snapshot.data ?? []).where((e) {
              final p = e['payload'];
              return p is Map && (p['isBreaking'] == true || p['breaking'] == true || p['type'] == 'breaking');
            }).toList();
            if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
            if (items.isEmpty) return const Text('सध्या Breaking News उपलब्ध नाही.');
            return Column(children: items.map((e) => _newsCard(e, breaking: true)).toList());
          },
        ),
        const SizedBox(height: 18),
        Text(_t(mr: 'दिवसभरातील बातम्या', hi: 'दिनभर की खबरें', en: 'Today’s Headlines'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _newsItems,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return _errorCard('बातम्या लोड झाल्या नाहीत.');
            final items = (snapshot.data ?? []).where((e) {
              final p = e['payload'];
              return p is Map && p['isBreaking'] != true && p['breaking'] != true && p['type'] != 'breaking';
            }).toList();
            if (items.isEmpty) return _emptyCard('Admin कडून किंवा अधिकृत News Feed मधून बातम्या उपलब्ध होतील.');
            return Column(children: items.map((e) => _newsCard(e)).toList());
          },
        ),
      ],
    ),
  );

  Widget _newsCard(Map<String, dynamic> record, {bool breaking = false}) {
    final raw = record['payload'];
    final p = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final localizedTitle = customerContentText(p, 'title', _language);
    final title = localizedTitle.isNotEmpty ? localizedTitle : p['headline']?.toString() ?? _t(mr: 'बातमी', hi: 'समाचार', en: 'News');
    final publisher = p['publisher']?.toString() ?? p['source']?.toString() ?? p['portal']?.toString() ?? 'मूळ न्यूज पोर्टल';
    final localizedSummary = customerContentText(p, 'summary', _language);
    final summary = localizedSummary.isNotEmpty ? localizedSummary : customerContentText(p, 'description', _language);
    final image = p['image']?.toString() ?? p['imageUrl']?.toString() ?? '';
    final time = p['publishedAt']?.toString() ?? p['createdAt']?.toString() ?? '';
    final link = p['link']?.toString() ?? p['url']?.toString() ?? p['articleUrl']?.toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openNewsLink(link),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (image.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(image, width: 88, height: 82, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 88, height: 82, child: Icon(Icons.newspaper, color: Color(0xFFE91E63))))) else Container(width: 88, height: 82, decoration: BoxDecoration(color: const Color(0xFFFCE4EC), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.newspaper, color: Color(0xFFE91E63), size: 32)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (breaking) const Text('BREAKING', style: TextStyle(color: Color(0xFFE91E63), fontSize: 10, fontWeight: FontWeight.bold)),
              Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              if (summary.isNotEmpty) ...[const SizedBox(height: 4), Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54))],
              const SizedBox(height: 5),
              Text('$publisher${time.isEmpty ? '' : ' • $time'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.black54)),
              const SizedBox(height: 4),
              const Text('मूळ बातमी वाचा  ↗', style: TextStyle(color: Color(0xFFE91E63), fontSize: 11, fontWeight: FontWeight.w600)),
            ])),
          ]),
        ),
      ),
    );
  }

  Future<void> _openNewsLink(String? value) async {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('मूळ न्यूज पोर्टलची लिंक उपलब्ध नाही.')));
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('बातमी उघडता आली नाही.')));
    }
  }

  Widget _playTab() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _shortVideos,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) return Center(child: _errorCard('व्हिडिओ लोड झाले नाहीत.'));
      final items = (snapshot.data ?? []).where((record) {
        final raw = record['payload'];
        if (raw is! Map) return false;
        final payload = Map<String, dynamic>.from(raw);
        final title = customerContentText(payload, 'title', _language);
        final scheme = customerContentText(payload, 'schemeName', _language);
        return _searchQuery.isEmpty || '$title $scheme'.toLowerCase().contains(_searchQuery);
      }).toList();
      if (items.isEmpty) {
        return Center(child: _emptyCard('Admin कडून प्रकाशित योजना-विषयक शॉर्ट व्हिडिओ येथे दिसतील.'));
      }
      return PageView.builder(
        key: const PageStorageKey<String>('nimo-play-reels'),
        scrollDirection: Axis.vertical,
        itemCount: items.length,
        onPageChanged: (index) => setState(() => _activePlayIndex = index),
        itemBuilder: (context, index) => ShortVideoReel(
          key: ValueKey(items[index]['id']),
          api: widget.api,
          record: items[index],
          language: _language,
          active: index == _activePlayIndex,
        ),
      );
    },
  );

  Widget _simpleInfoTab(IconData icon, String title, String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 54, color: const Color(0xFFE91E63)),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
      ]),
    ),
  );

  Widget _homeTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
        children: [
          _adminManagedBanners(),
          const SizedBox(height: 18),
          _adminManagedHomeSections(),
          const SizedBox(height: 18),
          _walletAndSubscriptionShortcuts(),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => setState(() => _tab = 1),
            icon: const Icon(Icons.apps),
            label: const Text('सर्व सेवा पहा'),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE91E63), side: const BorderSide(color: Color(0xFFE91E63))),
          ),
        ],
      ),
    );
  }

  Widget _adminManagedBanners() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _homeBanners,
    builder: (context, snapshot) {
      final published = (snapshot.data ?? []).where((item) {
        final payload = item['payload'];
        return payload is Map && payload['isPublished'] == true;
      }).toList();
      if (published.isEmpty) {
        return CarouselSlider(
          options: CarouselOptions(height: 158, autoPlay: true, autoPlayInterval: const Duration(seconds: 4), autoPlayAnimationDuration: const Duration(milliseconds: 650), enlargeCenterPage: true, viewportFraction: 0.96, enableInfiniteScroll: true),
          items: const [
            _HomeBanner(title: 'सर्व सेवा एकाच ठिकाणी!', subtitle: 'सरकारी आणि ऑनलाइन सेवा आता सहज मिळवा.', icon: Icons.apps_rounded, colors: [Color(0xFFE91E63), Color(0xFFAD1457)]),
            _HomeBanner(title: 'ऑनलाइन सेवा घरबसल्या', subtitle: 'तुमच्या आवश्यक सेवांसाठी NiMo वापरा.', icon: Icons.phone_android_rounded, colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)]),
            _HomeBanner(title: 'सेवा शोधा आणि अर्ज करा', subtitle: 'सेवा निवडा, माहिती भरा आणि अर्जाची स्थिती पाहा.', icon: Icons.description_rounded, colors: [Color(0xFF1565C0), Color(0xFF00838F)]),
          ].map((banner) => _bannerCard(banner.title, banner.subtitle, icon: banner.icon, colors: banner.colors)).toList(),
        );
      }
      return CarouselSlider(
        options: CarouselOptions(height: 158, autoPlay: published.length > 1, autoPlayInterval: const Duration(seconds: 4), autoPlayAnimationDuration: const Duration(milliseconds: 650), enlargeCenterPage: true, viewportFraction: 0.96, enableInfiniteScroll: published.length > 1),
        items: published.map((record) {
          final p = Map<String, dynamic>.from(record['payload'] as Map);
          final title = customerContentText(p, 'title', _language);
          final subtitle = customerContentText(p, 'subtitle', _language);
          return _bannerCard(title.isEmpty ? 'NiMo' : title, subtitle.isEmpty ? customerContentText(p, 'description', _language) : subtitle, imageUrl: p['imageUrl']?.toString() ?? p['image']?.toString(), linkUrl: p['linkUrl']?.toString() ?? p['targetUrl']?.toString());
        }).toList(),
      );
    },
  );

  Widget _bannerCard(String title, String subtitle, {IconData icon = Icons.campaign_rounded, List<Color> colors = const [Color(0xFFE91E63), Color(0xFFAD1457)], String? imageUrl, String? linkUrl}) => GestureDetector(
    onTap: linkUrl == null || linkUrl.isEmpty ? null : () async { final uri = Uri.tryParse(linkUrl); if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) await launchUrl(uri, mode: LaunchMode.externalApplication); },
    child: Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: imageUrl == null || imageUrl.isEmpty ? LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight) : null, color: imageUrl == null || imageUrl.isEmpty ? null : Colors.black12, image: imageUrl == null || imageUrl.isEmpty ? null : DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover, onError: (_, __) {}), borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: colors.first.withOpacity(0.18), blurRadius: 12, offset: const Offset(0, 5))]), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 5, color: Colors.black54)])), const SizedBox(height: 7), Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.3, shadows: [Shadow(blurRadius: 5, color: Colors.black54)]))])), if (imageUrl == null || imageUrl.isEmpty) Icon(icon, color: Colors.white.withOpacity(0.92), size: 48)])),
  );

  Widget _adminManagedHomeSections() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _homeSections,
    builder: (context, snapshot) {
      final custom = (snapshot.data ?? []).where((item) => item['payload'] is Map && (item['payload'] as Map)['isPublished'] == true && (item['payload'] as Map)['visible'] != false).toList();
      const defaults = <Map<String, String>>[
        {'key': 'current-schemes', 'title': 'आता चालू असलेल्या योजना'},
        {'key': 'most-benefited', 'title': 'सर्वात जास्त लाभ घेतलेल्या योजना'},
        {'key': 'jobs', 'title': 'नोकरीविषयक'},
      ];
      final configured = custom.map((item) => Map<String, dynamic>.from(item['payload'] as Map)).toList();
      final sections = <Map<String, dynamic>>[];
      for (final fallback in defaults) {
        final matches = configured.where((item) =>
          item['sectionKey'] == fallback['key'] ||
          item['key'] == fallback['key'] ||
          (item['title']?.toString() ?? '') == fallback['title']
        ).toList();
        final match = matches.isEmpty ? null : matches.first;
        if (match != null && (match['visible'] == false || match['isVisible'] == false)) continue;
        sections.add({...fallback, if (match != null) ...match});
      }
      for (final item in configured) {
        final key = item['sectionKey']?.toString() ?? item['key']?.toString() ?? '';
        final title = item['title']?.toString() ?? '';
        final isDefault = defaults.any((entry) => entry['key'] == key || entry['title'] == title);
        if (!isDefault && item['visible'] != false && item['isVisible'] != false && title.isNotEmpty) sections.add(item);
      }
      sections.sort((a, b) => (int.tryParse((a['sortOrder'] ?? a['order'] ?? 999).toString()) ?? 999).compareTo(int.tryParse((b['sortOrder'] ?? b['order'] ?? 999).toString()) ?? 999));
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final section in sections) ...[
          Text(customerContentText(section, 'title', _language).isEmpty ? section['name']?.toString() ?? _t(mr: 'सेवा', hi: 'सेवा', en: 'Services') : customerContentText(section, 'title', _language), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _sectionServiceCards(section),
          const SizedBox(height: 18),
        ],
      ]);
    },
  );

  Widget _sectionServiceCards(Map<String, dynamic> section) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _services,
    builder: (context, snapshot) {
      final all = snapshot.data ?? [];
      final ids = (section['serviceIds'] is List ? section['serviceIds'] as List : section['schemeIds'] is List ? section['schemeIds'] as List : const []).map((e) => e.toString()).toSet();
      final title = (section['title'] ?? section['name'] ?? '').toString().toLowerCase();
      final items = ids.isNotEmpty ? all.where((e) => ids.contains(e['id']?.toString())).toList() : all.where((e) { final hay = '${e['name'] ?? ''} ${e['details'] ?? ''}'.toLowerCase(); if (title.contains('नोकरी')) return hay.contains('नोकरी') || hay.contains('job') || hay.contains('भरती'); if (title.contains('लाभ')) return true; return hay.contains('योजना') || hay.contains('scheme'); }).take(4).toList();
      if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
      if (items.isEmpty) return _emptyCard('या विभागासाठी सेवा Admin कडून जोडल्या जातील.');
      return Column(children: items.take(4).map(_serviceTile).toList());
    },
  );

  Widget _walletAndSubscriptionShortcuts() => Row(children: [
    Expanded(child: Card(child: ListTile(leading: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFFE91E63)), title: const Text('My Wallet'), subtitle: const Text('वॉलेट'), onTap: _openWallet))),
    Expanded(child: Card(child: ListTile(leading: const Icon(Icons.workspace_premium_outlined, color: Color(0xFFE91E63)), title: const Text('My Subscription'), subtitle: const Text('सदस्यत्व योजना'), onTap: _openSubscription))),
  ]);

  Widget _servicePreview() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _services,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) return _errorCard('सेवा लोड झाल्या नाहीत.');
      final items = (snapshot.data ?? []).where((item) => (item['name']?.toString().toLowerCase() ?? '').contains(_searchQuery)).take(4).toList();
      if (items.isEmpty) return _emptyCard('सध्या सेवा उपलब्ध नाहीत.');
      return Column(
        children: items.map((item) => _serviceTile(item)).toList(),
      );
    },
  );

  Widget _servicesTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _customerDocumentCollection(
            future: _offlineForms,
            collection: 'offlineForms',
            title: _t(mr: 'ऑफलाइन अर्ज व दाखले', hi: 'ऑफलाइन आवेदन व प्रमाणपत्र', en: 'Offline Forms & Certificates'),
            empty: _t(mr: 'Admin कडून PDF अर्ज उपलब्ध होतील.', hi: 'Admin द्वारा PDF फॉर्म उपलब्ध होंगे।', en: 'PDF forms will appear here when published by Admin.'),
            icon: Icons.picture_as_pdf_outlined,
          ),
          _customerDocumentCollection(
            future: _governmentResolutions,
            collection: 'governmentResolutions',
            title: _t(mr: 'शासन निर्णय (GR)', hi: 'शासन निर्णय (GR)', en: 'Government Resolutions (GR)'),
            empty: _t(mr: 'प्रकाशित शासन निर्णय येथे दिसतील.', hi: 'प्रकाशित शासन निर्णय यहाँ दिखाई देंगे।', en: 'Published Government Resolutions will appear here.'),
            icon: Icons.account_balance_outlined,
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _categories,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done || snapshot.hasError || (snapshot.data ?? []).isEmpty) {
                return const SizedBox.shrink();
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: snapshot.data!.map((category) => Chip(
                  avatar: const Icon(Icons.category_outlined, size: 17),
                  label: Text(category['name']?.toString() ?? 'Category'),
                  backgroundColor: const Color(0xFFFCE4EC),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _services,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) return _errorCard('सेवा लोड झाल्या नाहीत. इंटरनेट तपासून पुन्हा प्रयत्न करा.');
              final items = (snapshot.data ?? []).where((item) => (item['name']?.toString().toLowerCase() ?? '').contains(_searchQuery) || (item['details']?.toString().toLowerCase() ?? '').contains(_searchQuery)).toList();
              if (items.isEmpty) return _emptyCard(_searchQuery.isEmpty ? 'सध्या कोणतीही सक्रिय सेवा उपलब्ध नाही.' : 'या नावाची सेवा सापडली नाही.');
              return Column(children: items.map(_serviceTile).toList());
            },
          ),
        ],
      ),
    );
  }

  Widget _customerDocumentCollection({
    required Future<List<Map<String, dynamic>>> future,
    required String collection,
    required String title,
    required String empty,
    required IconData icon,
  }) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator());
      }
      if (snapshot.hasError) {
        return _errorCard('$title लोड झाले नाही.');
      }
      final query = _searchQuery;
      final records = (snapshot.data ?? []).where((record) {
        final payload = record['payload'];
        if (payload is! Map) return false;
        final titleText = customerContentText(Map<String, dynamic>.from(payload), 'title', _language);
        final description = customerContentText(Map<String, dynamic>.from(payload), 'description', _language);
        return query.isEmpty || '$titleText $description'.toLowerCase().contains(query);
      }).toList();
      final visible = records.where((record) {
        final payload = Map<String, dynamic>.from(record['payload'] as Map);
        return payload['hasDocument'] == true || customerDocumentUri(
          payload['pdfUrl']?.toString() ??
          payload['fileUrl']?.toString() ??
          payload['sourceUrl']?.toString() ??
          payload['url']?.toString() ??
          payload['link']?.toString(),
        ) != null;
      }).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (visible.isEmpty) _emptyCard(empty)
        else ...visible.map((record) {
          final payload = Map<String, dynamic>.from(record['payload'] as Map);
          final name = customerContentText(payload, 'title', _language);
          final description = customerContentText(payload, 'description', _language);
          final department = customerContentText(payload, 'department', _language);
          final uri = customerDocumentUri(
            payload['pdfUrl']?.toString() ??
            payload['fileUrl']?.toString() ??
            payload['sourceUrl']?.toString() ??
            payload['url']?.toString() ??
            payload['link']?.toString(),
          );
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(icon, color: const Color(0xFFE91E63)),
              title: Text(name.isEmpty ? record['id']?.toString() ?? title : name, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text([if (department.isNotEmpty) department, if (description.isNotEmpty) description].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Icon(payload['hasDocument'] == true ? Icons.picture_as_pdf : Icons.open_in_new, color: const Color(0xFFE91E63)),
              onTap: payload['hasDocument'] == true
                  ? () => _openPrivatePdf(collection, record['id']?.toString() ?? '', name.isEmpty ? title : name)
                  : uri == null ? null : () async {
                      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('दस्तऐवज उघडता आला नाही.')));
                      }
                    },
            ),
          );
        }),
        const SizedBox(height: 14),
      ]);
    },
  );

  Future<void> _openPrivatePdf(String collection, String recordId, String title) async {
    if (recordId.isEmpty) return;
    try {
      final bytes = await widget.api.downloadCustomerContentPdf(collection, recordId);
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/nimo-${collection}-${recordId}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CustomerPdfPreviewScreen(filePath: file.path, title: title),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF उघडता आली नाही: $error')));
    }
  }

  Widget _serviceTile(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final price = item['price'];
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFCE4EC),
          child: Icon(Icons.article_outlined, color: Color(0xFFE91E63)),
        ),
        title: Text(item['name']?.toString() ?? 'सेवा', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          if ((item['details']?.toString() ?? '').isNotEmpty) item['details'].toString(),
          if (price != null) 'शुल्क: ₹$price',
        ].join('\n')),
        isThreeLine: (item['details']?.toString() ?? '').isNotEmpty && price != null,
        trailing: const Icon(Icons.chevron_right),
        onTap: id.isEmpty ? null : () => _openService(item),
      ),
    );
  }

  Future<void> _openService(Map<String, dynamic> service) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CustomerApplyScreen(api: widget.api, service: service)),
    );
    if (created == true && mounted) {
      setState(() {
        _tab = 2;
        _applications = widget.api.getApplications();
      });
    }
  }

  Widget _applicationsTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _applications,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return _errorCard('तुमचे अर्ज लोड झाले नाहीत.');
          final items = snapshot.data ?? [];
          if (items.isEmpty) return _emptyCard('तुम्ही अजून कोणताही अर्ज केलेला नाही.');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.description, color: Color(0xFFE91E63)),
                  title: Text('अर्ज क्र. ${item['application_number'] ?? item['id'] ?? '-'}'),
                  subtitle: Text('स्थिती: ${item['status'] ?? '-'}  •  पेमेंट: ${item['payment_status'] ?? '-'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final id = item['id']?.toString() ?? '';
                    if (id.isEmpty) return;
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => CustomerApplicationDetailScreen(
                        api: widget.api,
                        applicationId: id,
                      ),
                    ));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _errorCard(String message) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: _refresh, child: const Text('पुन्हा प्रयत्न करा')),
      ]),
    ),
  );

  Widget _emptyCard(String message) => Card(
    child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(message))),
  );
}

class CustomerNotificationsScreen extends StatefulWidget {
  const CustomerNotificationsScreen({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<CustomerNotificationsScreen> createState() => _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState extends State<CustomerNotificationsScreen> {
  late Future<List<Map<String, dynamic>>> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = widget.api.getNotifications();
  }

  void _reload() => setState(() => _notifications = widget.api.getNotifications());

  Future<void> _openNotification(Map<String, dynamic> item) async {
    final notificationId = item['id']?.toString() ?? '';
    final applicationId = item['applicationId']?.toString() ?? '';
    try {
      if (notificationId.isNotEmpty) await widget.api.markNotificationRead(notificationId);
      if (!mounted) return;
      if (applicationId.isNotEmpty) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CustomerApplicationDetailScreen(api: widget.api, applicationId: applicationId),
        ));
      } else {
        _reload();
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error is NimoApiException ? error.message : 'सूचना उघडता आली नाही.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('सूचना'),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
      actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _notifications,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text(snapshot.error is NimoApiException ? (snapshot.error as NimoApiException).message : 'सूचना मिळाल्या नाहीत.'));
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const Center(child: Text('सध्या नवीन सूचना नाहीत.'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final item = items[index];
            final unread = item['readAt'] == null;
            return Card(
              child: ListTile(
                leading: Icon(unread ? Icons.notifications_active : Icons.notifications_none, color: unread ? const Color(0xFFE91E63) : Colors.grey),
                title: Text(item['title']?.toString() ?? 'NiMo सूचना'),
                subtitle: Text(item['body']?.toString() ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openNotification(item),
              ),
            );
          },
        );
      },
    ),
  );
}

class CustomerApplicationDetailScreen extends StatefulWidget {
  const CustomerApplicationDetailScreen({
    required this.api,
    required this.applicationId,
    super.key,
  });
  final NimoStagingApi api;
  final String applicationId;

  @override
  State<CustomerApplicationDetailScreen> createState() => _CustomerApplicationDetailScreenState();
}

class _CustomerApplicationDetailScreenState extends State<CustomerApplicationDetailScreen> {
  late Future<Map<String, dynamic>> _application;
  late Future<List<Map<String, dynamic>>> _documents;
  late Future<List<Map<String, dynamic>>> _resubmissionRequests;
  bool _uploadingCorrection = false;
  final TextEditingController _correctionTextController = TextEditingController();
  bool _downloading = false;
  bool _paying = false;
  NimoRazorpayCheckout? _checkout;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _application = widget.api.getApplication(widget.applicationId);
    _documents = widget.api.getApplicationDocuments(widget.applicationId);
    _resubmissionRequests = widget.api.getResubmissionRequests(widget.applicationId);
  }

  @override
  void dispose() {
    _checkout?.dispose();
    _correctionTextController.dispose();
    super.dispose();
  }

  Future<void> _payWithRazorpay() async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      final order = await widget.api.createRazorpayOrder(
        kind: 'application',
        applicationId: widget.applicationId,
      );
      _checkout?.dispose();
      _checkout = NimoRazorpayCheckout(
        onSuccess: (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('पेमेंट प्रतिसाद मिळाला. अर्जाचे पेमेंट सर्व्हरकडून पडताळल्यानंतर अपडेट होईल.')),
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) setState(_load);
          });
        },
        onFailure: (failure) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('पेमेंट अयशस्वी: ${failure.message ?? 'कृपया पुन्हा प्रयत्न करा.'}')),
          );
        },
      );
      await _checkout!.openOrder(order, description: 'NiMo Service Payment');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('पेमेंट सुरू झाले नाही: $error')),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _payWithWallet() async {
    if (_paying) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Wallet मधून पेमेंट'),
        content: const Text('या अर्जाचे शुल्क Wallet मधून वजा करायचे आहे का?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करा')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('पेमेंट करा')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _paying = true);
    try {
      await widget.api.payApplicationFromWallet(widget.applicationId);
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wallet पेमेंट पूर्ण झाले.')),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Wallet पेमेंट झाले नाही: $error')),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'माहिती उपलब्ध नाही';
    final local = parsed.toLocal();
    return '${local.day.toString().padLeft(2, '0')}-${local.month.toString().padLeft(2, '0')}-${local.year}';
  }

  Future<void> _download(Map<String, dynamic> document) async {
    if (_downloading) return;
    final id = document['id']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() => _downloading = true);
    try {
      final bytes = await widget.api.downloadApplicationDocument(widget.applicationId, id);
      final rawName = document['originalName']?.toString() ?? 'NiMo-document';
      final safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$safeName');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'NiMo अर्जाचे कागदपत्र');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कागदपत्र मिळाले नाही: $error')));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _uploadCorrectionDocument() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty || !mounted) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) throw const NimoApiException('फाईल वाचता आली नाही.');
      final extension = (file.extension ?? '').toLowerCase();
      final contentType = extension == 'pdf'
          ? 'application/pdf'
          : (extension == 'png' ? 'image/png' : 'image/jpeg');
      setState(() => _uploadingCorrection = true);
      await widget.api.uploadApplicationDocument(
        widget.applicationId,
        bytes,
        fileName: file.name,
        contentType: contentType,
      );
      if (!mounted) return;
      setState(() {
        _documents = widget.api.getApplicationDocuments(widget.applicationId);
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कागदपत्र अपलोड झाले. आता “पुन्हा पाठवा” दाबा.')));
    } catch (error) {
      if (mounted) {
        final message = error is NimoApiException ? error.message : 'कागदपत्र अपलोड झाले नाही.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _uploadingCorrection = false);
    }
  }

  Future<void> _submitCorrection(String requestId) async {
    setState(() => _uploadingCorrection = true);
    try {
      await widget.api.submitApplicationResubmission(
        widget.applicationId,
        requestId,
        responseText: _correctionTextController.text,
      );
      if (!mounted) return;
      _correctionTextController.clear();
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('माहिती / कागदपत्रे Manager कडे पुन्हा पाठवली.')));
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException ? error.message : 'माहिती पुन्हा पाठवता आली नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _uploadingCorrection = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('अर्जाची माहिती'),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
    ),
    body: RefreshIndicator(
      onRefresh: () async {
        setState(_load);
        try { await Future.wait([_application, _documents]); } catch (_) {}
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<Map<String, dynamic>>(
            future: _application,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
              if (snapshot.hasError || !snapshot.hasData) return const Text('अर्जाची माहिती लोड झाली नाही. खाली ओढून पुन्हा प्रयत्न करा.');
              final item = snapshot.data!;
              return Card(child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('अर्ज क्र. ${item['application_number'] ?? item['id'] ?? '-'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Divider(height: 24),
                  _detailRow('अर्जाची स्थिती', item['status']?.toString() ?? '-'),
                  _detailRow('पेमेंट स्थिती', item['payment_status']?.toString() ?? '-'),
                  if ((item['payment_status']?.toString().toLowerCase() ?? '') != 'paid') ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _paying ? null : _payWithRazorpay,
                        icon: const Icon(Icons.payment),
                        label: Text(_paying ? 'कृपया थांबा...' : 'Razorpay द्वारे पेमेंट करा'),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _paying ? null : _payWithWallet,
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        label: const Text('Wallet मधून पेमेंट करा'),
                      ),
                    ),
                  ],
                  _detailRow('अर्ज दिनांक', _date(item['created_at'])),
                  _detailRow('शेवटचा बदल', _date(item['updated_at'])),
                  const SizedBox(height: 8),
                  const Text('अर्जाची स्थिती बदलल्यास NiMo मधील उपलब्ध सूचना तपासा. पेमेंटची अंतिम खात्री अधिकृत पेमेंट पावतीवरूनच करा.', style: TextStyle(color: Colors.black54)),
                ]),
              ));
            },
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _resubmissionRequests,
            builder: (context, requestSnapshot) {
              if (requestSnapshot.connectionState != ConnectionState.done || requestSnapshot.hasError) {
                return const SizedBox.shrink();
              }
              final openRequests = (requestSnapshot.data ?? [])
                  .where((request) => request['status'] == 'requested')
                  .toList();
              if (openRequests.isEmpty) return const SizedBox.shrink();
              final request = openRequests.first;
              final missing = request['missingItems'] is List
                  ? (request['missingItems'] as List).whereType<String>().toList()
                  : <String>[];
              final requestId = request['id']?.toString() ?? '';
              return Card(
                color: const Color(0xFFFFF3E0),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.info_outline, color: Colors.deepOrange),
                      SizedBox(width: 8),
                      Expanded(child: Text('काही माहिती / कागदपत्रे पुन्हा पाठवा', style: TextStyle(fontWeight: FontWeight.bold))),
                    ]),
                    const SizedBox(height: 8),
                    ...missing.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('•  '),
                        Expanded(child: Text(item)),
                      ]),
                    )),
                    if ((request['note']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('सूचना: ${request['note']}'),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _correctionTextController,
                      minLines: 2,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'मागितलेली माहिती येथे लिहा (ऐच्छिक)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _uploadingCorrection ? null : _uploadCorrectionDocument,
                        icon: const Icon(Icons.upload_file),
                        label: Text(_uploadingCorrection ? 'अपलोड होत आहे...' : 'नवीन कागदपत्र अपलोड करा'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _uploadingCorrection || requestId.isEmpty ? null : () => _submitCorrection(requestId),
                        icon: const Icon(Icons.send),
                        label: const Text('माहिती / कागदपत्रे पुन्हा पाठवा'),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                      ),
                    ),
                    const Text('कागदपत्र अपलोड करा किंवा मागितलेली माहिती लिहा. त्यानंतर पुन्हा पाठवा.'),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text('अर्जाशी संबंधित कागदपत्रे', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _documents,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return const Text('कागदपत्रांची यादी उपलब्ध नाही. खाली ओढून पुन्हा प्रयत्न करा.');
              final docs = snapshot.data ?? [];
              if (docs.isEmpty) return const Text('या अर्जासाठी ग्राहकाला दाखवण्यायोग्य कागदपत्रे उपलब्ध नाहीत.');
              return Column(children: docs.map((doc) => Card(
                child: ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined, color: Color(0xFFE91E63)),
                  title: Text(doc['originalName']?.toString() ?? 'कागदपत्र'),
                  subtitle: Text('${doc['kind'] ?? 'Document'} • ${_date(doc['createdAt'])}'),
                  trailing: IconButton(
                    tooltip: 'डाउनलोड / शेअर',
                    onPressed: _downloading ? null : () => _download(doc),
                    icon: const Icon(Icons.download_outlined),
                  ),
                ),
              )).toList());
            },
          ),
          if (_downloading) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
        ],
      ),
    ),
  );

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 112, child: Text(label, style: const TextStyle(color: Colors.black54))),
      Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );
}

class CustomerWalletScreen extends StatefulWidget {
  const CustomerWalletScreen({required this.api, super.key});
  final NimoStagingApi api;

  @override
  State<CustomerWalletScreen> createState() => _CustomerWalletScreenState();
}

class _CustomerWalletScreenState extends State<CustomerWalletScreen> {
  late Future<Map<String, dynamic>> _wallet;
  NimoRazorpayCheckout? _checkout;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _wallet = widget.api.getMyWallet();
  }

  @override
  void dispose() {
    _checkout?.dispose();
    super.dispose();
  }

  Future<void> _topUp() async {
    final controller = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('वॉलेटमध्ये पैसे भरा'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'रक्कम (₹10 ते ₹10,000)',
            prefixText: '₹ ',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करा')),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 10 || value > 10000) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('₹10 ते ₹10,000 दरम्यान रक्कम भरा.')),
                );
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('पुढे जा'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !mounted) return;
    setState(() => _working = true);
    try {
      final order = await widget.api.createRazorpayOrder(
        kind: 'wallet_topup',
        amountRupees: amount,
      );
      _openCheckout(order, 'Wallet Top-up');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('पेमेंट सुरू झाले नाही: $error')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _openCheckout(Map<String, dynamic> order, String description) {
    _checkout?.dispose();
    _checkout = NimoRazorpayCheckout(
      onSuccess: (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('पेमेंट प्रतिसाद मिळाला. Wallet मध्ये रक्कम जमा झाल्याची खात्री सर्व्हरकडून झाल्यावर दिसेल.')),
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(_load);
        });
      },
      onFailure: (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('पेमेंट अयशस्वी: ${failure.message ?? 'कृपया पुन्हा प्रयत्न करा.'}')),
        );
      },
      onExternalWallet: (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('बाह्य Wallet निवडले आहे.')),
        );
      },
    );
    _checkout!.openOrder(order, description: description).catchError((error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Razorpay उघडता आले नाही: $error')),
      );
    });
  }

  String _rupees(dynamic minor) {
    final value = minor is num ? minor / 100 : 0;
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('My Wallet'),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
    ),
    body: RefreshIndicator(
      onRefresh: () async {
        setState(_load);
        try { await _wallet; } catch (_) {}
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<Map<String, dynamic>>(
            future: _wallet,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())));
              }
              if (snapshot.hasError) {
                return Card(child: ListTile(
                  title: const Text('Wallet माहिती मिळाली नाही'),
                  subtitle: const Text('खाली ओढून पुन्हा प्रयत्न करा.'),
                  trailing: IconButton(onPressed: () => setState(_load), icon: const Icon(Icons.refresh)),
                ));
              }
              final data = snapshot.data ?? {};
              final balance = data['balancePaise'] ?? 0;
              final amount = _rupees(balance);
              return Card(
                color: const Color(0xFFFCE4EC),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('उपलब्ध Wallet शिल्लक', style: TextStyle(color: Colors.black54)),
                    const SizedBox(height: 6),
                    Text('₹$amount', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFFE91E63))),
                    const SizedBox(height: 14),
                    SizedBox(width: double.infinity, child: FilledButton.icon(
                      onPressed: _working ? null : _topUp,
                      icon: const Icon(Icons.add),
                      label: Text(_working ? 'कृपया थांबा...' : 'Razorpay द्वारे पैसे भरा'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                    )),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          const Text('Wallet व्यवहार', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          FutureBuilder<Map<String, dynamic>>(
            future: _wallet,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
              if (snapshot.hasError) return const Text('व्यवहार इतिहास उपलब्ध नाही. खाली ओढून पुन्हा प्रयत्न करा.');
              final rows = (snapshot.data?['transactions'] is List)
                  ? (snapshot.data!['transactions'] as List).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
                  : <Map<String, dynamic>>[];
              if (rows.isEmpty) return const Card(child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('अद्याप Wallet व्यवहार नाहीत.'),
              ));
              return Column(children: rows.map((item) {
                final kind = item['kind']?.toString() ?? 'transaction';
                final amount = _rupees(item['amount_paise'] ?? 0);
                final label = kind == 'topup' ? 'Wallet मध्ये जमा' : kind == 'debit' ? 'Wallet मधून खर्च' : kind == 'refund' ? 'परतावा जमा' : 'Wallet समायोजन';
                final isDebit = kind == 'debit';
                return Card(child: ListTile(
                  leading: Icon(isDebit ? Icons.arrow_upward : Icons.arrow_downward, color: isDebit ? Colors.deepOrange : Colors.green),
                  title: Text(label),
                  subtitle: Text('${item['description'] ?? item['created_at'] ?? ''}'),
                  trailing: Text('${isDebit ? '-' : '+'}₹$amount', style: const TextStyle(fontWeight: FontWeight.bold)),
                ));
              }).toList());
            },
          ),
          const SizedBox(height: 12),
          const Text('सूचना: Subscription चे पेमेंट आणि Wallet व्यवहार स्वतंत्र दाखवले जातात. पेमेंटची अंतिम खात्री सर्व्हरवरील Razorpay webhook द्वारेच होते.'),
        ],
      ),
    ),
  );
}

class CustomerSubscriptionScreen extends StatefulWidget {
  const CustomerSubscriptionScreen({required this.api, required this.language, super.key});
  final NimoStagingApi api;
  final String language;

  @override
  State<CustomerSubscriptionScreen> createState() => _CustomerSubscriptionScreenState();
}

class _CustomerSubscriptionScreenState extends State<CustomerSubscriptionScreen> {
  late Future<List<Map<String, dynamic>>> _plans;
  late Future<Map<String, dynamic>> _subscription;
  bool _activating = false;
  NimoRazorpayCheckout? _checkout;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _plans = widget.api.getCustomerContent('subscriptionPlans');
    _subscription = widget.api.getMySubscription();
  }

  @override
  void dispose() {
    _checkout?.dispose();
    super.dispose();
  }

  Future<void> _payPlan(String planId) async {
    if (_activating || planId.isEmpty) return;
    setState(() => _activating = true);
    try {
      final order = await widget.api.createRazorpayOrder(
        kind: 'subscription',
        planId: planId,
      );
      _checkout?.dispose();
      _checkout = NimoRazorpayCheckout(
        onSuccess: (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('पेमेंट प्रतिसाद मिळाला. सदस्यत्व सक्रिय झाल्याची खात्री सर्व्हरकडून झाल्यावर दिसेल.')),
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) setState(_load);
          });
        },
        onFailure: (failure) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('पेमेंट अयशस्वी: ${failure.message ?? 'कृपया पुन्हा प्रयत्न करा.'}')),
          );
        },
      );
      await _checkout!.openOrder(order, description: 'NiMo Subscription');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Subscription पेमेंट सुरू झाले नाही: $error')),
      );
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  Future<void> _activateFree(String planId) async {
    if (_activating) return;
    setState(() => _activating = true);
    try {
      await widget.api.activateFreeSubscription(planId);
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('मोफत Subscription सक्रिय झाले.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Subscription सक्रिय झाले नाही: $error')),
      );
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  String _localized(Map<String, dynamic> payload, String key) =>
      customerContentText(payload, key, widget.language);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('My Subscription'),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _plans,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Subscription Plans लोड झाले नाहीत.'),
              TextButton(onPressed: () => setState(_load), child: const Text('पुन्हा प्रयत्न करा')),
            ]),
          ));
        }
        final plans = (snapshot.data ?? []).where((record) {
          final raw = record['payload'];
          if (raw is! Map) return false;
          final payload = Map<String, dynamic>.from(raw);
          return payload['isPublished'] == true &&
              payload['isVisible'] != false &&
              payload['visible'] != false &&
              payload['isActive'] != false;
        }).toList();
        return FutureBuilder<Map<String, dynamic>>(
          future: _subscription,
          builder: (context, subscriptionSnapshot) {
            final data = subscriptionSnapshot.data ?? <String, dynamic>{};
            final current = data['current'] is Map
                ? Map<String, dynamic>.from(data['current'] as Map)
                : null;
            final history = data['history'] is List
                ? (data['history'] as List).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
                : <Map<String, dynamic>>[];
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (subscriptionSnapshot.connectionState != ConnectionState.done)
                  const LinearProgressIndicator(),
                if (subscriptionSnapshot.hasError)
                  Card(child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('सदस्यत्व माहिती उपलब्ध नाही'),
                    subtitle: const Text('इंटरनेट तपासून पुन्हा प्रयत्न करा.'),
                    trailing: IconButton(onPressed: () => setState(_load), icon: const Icon(Icons.refresh)),
                  )),
                if (current != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('सध्याचा सक्रिय प्लॅन', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(_localized(Map<String, dynamic>.from(current['plan'] is Map ? current['plan'] as Map : {}), 'title').isNotEmpty
                            ? _localized(Map<String, dynamic>.from(current['plan'] is Map ? current['plan'] as Map : {}), 'title')
                            : current['planId']?.toString() ?? 'Subscription'),
                        Text('स्थिती: ${current['status'] ?? '-'}'),
                        Text('वैध: ${current['startsAt'] ?? '-'} ते ${current['endsAt'] ?? '-'}'),
                        Text('पेमेंट: ${current['paymentStatus'] ?? '-'}'),
                      ]),
                    ),
                  )
                else if (!subscriptionSnapshot.hasError)
                  const Card(child: ListTile(
                    leading: Icon(Icons.workspace_premium_outlined, color: Color(0xFFE91E63)),
                    title: Text('सध्या सक्रिय Subscription नाही'),
                    subtitle: Text('खाली उपलब्ध योजना पाहा.'),
                  )),
                const SizedBox(height: 8),
                const Text('उपलब्ध योजना', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                if (plans.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('सध्या कोणतेही प्रकाशित Subscription Plan उपलब्ध नाहीत.', textAlign: TextAlign.center),
                  ),
                for (final record in plans)
                  _planCard(
                    Map<String, dynamic>.from(record['payload'] as Map),
                    record['id']?.toString() ?? '',
                    current != null,
                  ),
                const SizedBox(height: 12),
                const Text('पेमेंट इतिहास', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                if (history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text('अद्याप Subscription पेमेंट व्यवहार उपलब्ध नाहीत.'),
                  ),
                for (final payment in history)
                  Card(child: ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text('₹${((payment['amountMinor'] as num?) ?? 0) / 100} • ${payment['status'] ?? '-'}'),
                    subtitle: Text('${payment['createdAt'] ?? '-'} • ${payment['paymentReference'] ?? ''}'),
                  )),
              ],
            );
          },
        );
      },
    ),
  );

  Widget _planCard(Map<String, dynamic> payload, String planId, bool hasActiveSubscription) {
    final title = _localized(payload, 'title').isNotEmpty
        ? _localized(payload, 'title')
        : _localized(payload, 'name').isNotEmpty
            ? _localized(payload, 'name')
            : 'Subscription Plan';
    final description = _localized(payload, 'description');
    final benefits = payload['benefits'];
    final validity = payload['validityDays'] ?? payload['validity'] ?? payload['durationDays'];
    final price = payload['price'] ?? payload['amount'];
    final benefitItems = benefits is List
        ? benefits.map((item) => item.toString()).where((item) => item.isNotEmpty).toList()
        : benefits is String && benefits.trim().isNotEmpty
            ? [benefits.trim()]
            : <String>[];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (description.isNotEmpty) ...[const SizedBox(height: 6), Text(description)],
          const SizedBox(height: 8),
          if (price != null) Text('किंमत: ₹$price', style: const TextStyle(fontWeight: FontWeight.w600)),
          if (validity != null) Text('वैधता: $validity दिवस'),
          for (final benefit in benefitItems) Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check_circle_outline, size: 17, color: Color(0xFFE91E63)),
              const SizedBox(width: 7),
              Expanded(child: Text(benefit)),
            ]),
          ),
          const SizedBox(height: 12),
          if ((num.tryParse(price?.toString() ?? '') ?? -1) == 0)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _activating || hasActiveSubscription || planId.isEmpty
                    ? null : () => _activateFree(planId),
                child: Text(_activating ? 'कृपया थांबा...' : hasActiveSubscription ? 'सक्रिय योजना आधीपासून आहे' : 'मोफत योजना सक्रिय करा'),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _activating || planId.isEmpty ? null : () => _payPlan(planId),
                icon: const Icon(Icons.lock_outline),
                label: Text(_activating ? 'कृपया थांबा...' : hasActiveSubscription ? 'Renew / Upgrade करा' : 'Razorpay द्वारे योजना घ्या'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
              ),
            ),
        ]),
      ),
    );
  }
}

class OfficialWebsiteDirectoryScreen extends StatefulWidget {
  const OfficialWebsiteDirectoryScreen({required this.api, required this.language, super.key});
  final NimoStagingApi api;
  final String language;

  @override
  State<OfficialWebsiteDirectoryScreen> createState() => _OfficialWebsiteDirectoryScreenState();
}

class _OfficialWebsiteDirectoryScreenState extends State<OfficialWebsiteDirectoryScreen> {
  late Future<List<Map<String, dynamic>>> _managed;
  final TextEditingController _search = TextEditingController();
  String _category = 'सर्व';

  static const List<Map<String, String>> _defaults = [
    {'id':'aaple-sarkar','titleMr':'आपले सरकार – प्रमाणपत्र व सेवा','titleHi':'आपले सरकार – प्रमाणपत्र व सेवाएँ','titleEn':'Aaple Sarkar – Certificates & Services','department':'महाराष्ट्र शासन','category':'महाराष्ट्र सेवा','url':'https://aaplesarkar.mahaonline.gov.in/','helpMr':'उत्पन्न, जात, अधिवास आणि इतर सेवा. अर्ज सादर केल्यानंतर मिळालेला अर्ज क्रमांक / Application ID जतन करा आणि पोर्टलमधील Track Application पर्याय वापरा.','helpHi':'आय, जाति, अधिवास और अन्य सेवाएँ। आवेदन के बाद Application ID सुरक्षित रखें और Track Application विकल्प से स्थिति देखें।','helpEn':'Income, caste, domicile and other services. Save the Application ID and use Track Application on the portal.'},
    {'id':'mahadbt','titleMr':'MahaDBT – शिष्यवृत्ती व योजना','titleHi':'MahaDBT – छात्रवृत्ति और योजनाएँ','titleEn':'MahaDBT – Scholarships & Schemes','department':'महाराष्ट्र शासन – DBT','category':'शिक्षण व योजना','url':'https://mahadbt.maharashtra.gov.in/','helpMr':'विद्यार्थी / शेतकरी योजना, पात्रता व अर्ज. अर्ज केल्यानंतर My Applied Schemes / Track Your Application मधून स्थिती तपासा.','helpHi':'छात्र / किसान योजनाएँ और आवेदन। My Applied Schemes / Track Your Application में स्थिति देखें।','helpEn':'Student and farmer schemes. Check My Applied Schemes / Track Your Application after submission.'},
    {'id':'maha-bhulekh','titleMr':'महाभूलेख – 7/12 व 8A','titleHi':'महाभूलेख – 7/12 और 8A','titleEn':'Mahabhulekh – 7/12 & 8A','department':'भूमि अभिलेख विभाग, महाराष्ट्र','category':'शेतकरी व जमीन','url':'https://bhulekh.mahabhumi.gov.in/','helpMr':'जिल्हा, तालुका आणि गाव निवडून 7/12 / 8A पाहा. डिजिटल स्वाक्षरीत प्रत किंवा कायदेशीर वापरासाठी पोर्टलवरील योग्य सेवा निवडा.','helpHi':'जिला, तालुका और गाँव चुनकर 7/12 / 8A देखें। प्रमाणित प्रति के लिए पोर्टल की उचित सेवा चुनें।','helpEn':'Select district, taluka and village to view 7/12 / 8A. Use the relevant service for digitally signed copies.'},
    {'id':'maha-food','titleMr':'महा फूड – रेशन कार्ड माहिती','titleHi':'महा फूड – राशन कार्ड जानकारी','titleEn':'MahaFood – Ration Card Services','department':'अन्न, नागरी पुरवठा व ग्राहक संरक्षण विभाग, महाराष्ट्र','category':'महाराष्ट्र सेवा','url':'https://mahafood.gov.in/','helpMr':'रेशन कार्ड व सार्वजनिक वितरण प्रणालीविषयी अधिकृत माहिती आणि संबंधित सेवा येथे मिळवा. अर्ज क्रमांक असल्यास संबंधित सेवा / RCMS विभागात स्थिती तपासा.','helpHi':'राशन कार्ड और सार्वजनिक वितरण प्रणाली की जानकारी और सेवाएँ यहाँ देखें। आवेदन संख्या से संबंधित सेवा में स्थिति जाँचें।','helpEn':'Official ration-card and public-distribution information. Use the relevant service section and your application reference to check status.'},
    {'id':'aadhaar','titleMr':'आधार – UIDAI','titleHi':'आधार – UIDAI','titleEn':'Aadhaar – UIDAI','department':'Unique Identification Authority of India','category':'ओळखपत्र','url':'https://myaadhaar.uidai.gov.in/','helpMr':'आधार डाउनलोड, अपडेट सेवा आणि नोंदणी / अपडेट स्थिती. Update Request Number (URN) किंवा EID पावतीवरील तपशील वापरा.','helpHi':'आधार डाउनलोड, अपडेट और स्थिति। URN या EID रसीद के विवरण से स्थिति देखें।','helpEn':'Aadhaar download, updates and status. Use the URN or details printed on your EID acknowledgement.'},
    {'id':'pan-protean','titleMr':'PAN कार्ड – Protean','titleHi':'PAN कार्ड – Protean','titleEn':'PAN Card – Protean','department':'अधिकृत PAN सेवा प्रदाता','category':'ओळखपत्र','url':'https://tinpan.proteantech.in/services/pan/pan-index','helpMr':'PAN नवीन अर्ज / दुरुस्ती सेवा. अर्जानंतर मिळालेला Acknowledgement Number वापरून पोर्टलवरील स्थिती तपासा.','helpHi':'PAN नया आवेदन / सुधार। Acknowledgement Number से आवेदन की स्थिति देखें।','helpEn':'New PAN and correction services. Use the acknowledgement number to track your application.'},
    {'id':'pan-uti','titleMr':'PAN कार्ड – UTIITSL','titleHi':'PAN कार्ड – UTIITSL','titleEn':'PAN Card – UTIITSL','department':'अधिकृत PAN सेवा प्रदाता','category':'ओळखपत्र','url':'https://www.pan.utiitsl.com/','helpMr':'PAN अर्ज, दुरुस्ती आणि उपलब्ध स्थिती सेवा. अर्ज पावतीवरील Coupon Number / Application Number जतन करा.','helpHi':'PAN आवेदन, सुधार और उपलब्ध स्थिति सेवाएँ। Coupon / Application Number सुरक्षित रखें।','helpEn':'PAN application and correction services. Keep the Coupon Number / Application Number from your acknowledgement.'},
    {'id':'voter','titleMr':'मतदार सेवा – Voter ID','titleHi':'मतदाता सेवा – Voter ID','titleEn':'Voter Services – Voter ID','department':'भारत निवडणूक आयोग','category':'ओळखपत्र','url':'https://voters.eci.gov.in/','helpMr':'नवीन मतदार नोंदणी, दुरुस्ती, e-EPIC आणि अर्ज स्थिती. Reference ID वापरून Track Application करा.','helpHi':'नया मतदाता पंजीकरण, सुधार, e-EPIC और आवेदन स्थिति। Reference ID से Track Application करें।','helpEn':'New voter registration, corrections, e-EPIC and application tracking. Use your Reference ID.'},
    {'id':'driving-licence','titleMr':'ड्रायव्हिंग लायसन्स – Sarathi','titleHi':'ड्राइविंग लाइसेंस – Sarathi','titleEn':'Driving Licence – Sarathi','department':'Ministry of Road Transport & Highways','category':'वाहतूक','url':'https://sarathi.parivahan.gov.in/','helpMr':'Learner Licence, Driving Licence, नूतनीकरण आणि अर्ज स्थिती. Application Number वापरून संबंधित राज्य निवडा व स्थिती तपासा.','helpHi':'Learner Licence, Driving Licence, नवीनीकरण और स्थिति। Application Number से राज्य चुनकर स्थिति देखें।','helpEn':'Learner and driving licence services, renewals and tracking. Select your state and use the Application Number.'},
    {'id':'vehicle','titleMr':'वाहन नोंदणी व ई-चलान – Parivahan','titleHi':'वाहन पंजीकरण और ई-चालान – Parivahan','titleEn':'Vehicle Registration & e-Challan – Parivahan','department':'Ministry of Road Transport & Highways','category':'वाहतूक','url':'https://parivahan.gov.in/','helpMr':'वाहन RC, परिवहन सेवा आणि ई-चलान. वाहन क्रमांक / Challan Number वापरून संबंधित अधिकृत सेवा उघडा.','helpHi':'वाहन RC, परिवहन सेवाएँ और ई-चालान। वाहन / Challan Number से संबंधित सेवा खोलें।','helpEn':'Vehicle RC, transport services and e-challan. Use your vehicle or challan number in the relevant service.'},
    {'id':'passport','titleMr':'पासपोर्ट सेवा','titleHi':'पासपोर्ट सेवा','titleEn':'Passport Seva','department':'Ministry of External Affairs, Government of India','category':'ओळखपत्र','url':'https://www.passportindia.gov.in/','helpMr':'नवीन पासपोर्ट, नूतनीकरण, अपॉइंटमेंट आणि अर्ज स्थिती. File Number वापरून Track Application Status करा.','helpHi':'नया पासपोर्ट, नवीनीकरण, अपॉइंटमेंट और स्थिति। File Number से Track Application Status करें।','helpEn':'New passport, renewal, appointments and tracking. Use your File Number to check status.'},
    {'id':'digilocker','titleMr':'DigiLocker – डिजिटल कागदपत्रे','titleHi':'DigiLocker – डिजिटल दस्तावेज़','titleEn':'DigiLocker – Digital Documents','department':'Digital India / NeGD','category':'कागदपत्रे','url':'https://www.digilocker.gov.in/','helpMr':'जारी केलेली डिजिटल कागदपत्रे मिळवा व पडताळणीसाठी शेअर करा. कागदपत्रे फक्त स्वतःच्या खात्यातून मिळवा.','helpHi':'जारी डिजिटल दस्तावेज़ प्राप्त करें और सत्यापन के लिए साझा करें।','helpEn':'Fetch issued digital documents and share them for verification. Access documents only through your own account.'},
    {'id':'pm-kisan','titleMr':'PM-KISAN – शेतकरी योजना','titleHi':'PM-KISAN – किसान योजना','titleEn':'PM-KISAN – Farmer Scheme','department':'Ministry of Agriculture & Farmers Welfare','category':'शेतकरी व जमीन','url':'https://pmkisan.gov.in/','helpMr':'लाभार्थी स्थिती, हप्ते आणि e-KYC संबंधी सेवा. Registration Number / Aadhaar तपशील अधिकृत पोर्टलवर वापरा.','helpHi':'लाभार्थी स्थिति, किस्त और e-KYC सेवाएँ। Registration Number / Aadhaar विवरण पोर्टल पर उपयोग करें।','helpEn':'Beneficiary status, instalments and e-KYC. Use your Registration Number or required details on the official portal.'},
    {'id':'scholarship','titleMr':'राष्ट्रीय शिष्यवृत्ती पोर्टल','titleHi':'राष्ट्रीय छात्रवृत्ति पोर्टल','titleEn':'National Scholarship Portal','department':'Government of India','category':'शिक्षण व योजना','url':'https://scholarships.gov.in/','helpMr':'शिष्यवृत्ती अर्ज आणि अर्ज स्थिती. Application ID / OTR आणि शैक्षणिक वर्ष निवडून तपासा.','helpHi':'छात्रवृत्ति आवेदन और स्थिति। Application ID / OTR और शैक्षणिक वर्ष चुनें।','helpEn':'Scholarship applications and tracking. Use your Application ID / OTR and academic year.'},
    {'id':'eshram','titleMr':'ई-श्रम कार्ड','titleHi':'ई-श्रम कार्ड','titleEn':'e-Shram Card','department':'Ministry of Labour & Employment','category':'शिक्षण व योजना','url':'https://eshram.gov.in/','helpMr':'असंघटित कामगार नोंदणी व कार्ड संबंधित सेवा. नोंदणी क्रमांक जतन करा.','helpHi':'असंगठित श्रमिक पंजीकरण और कार्ड सेवाएँ। पंजीकरण संख्या सुरक्षित रखें।','helpEn':'Unorganised worker registration and card services. Keep your registration number.'},
    {'id':'umang','titleMr':'UMANG – एकत्रित सरकारी सेवा','titleHi':'UMANG – एकीकृत सरकारी सेवाएँ','titleEn':'UMANG – Unified Government Services','department':'Digital India / NeGD','category':'इतर सरकारी सेवा','url':'https://web.umang.gov.in/','helpMr':'केंद्र आणि सहभागी राज्यांच्या विविध डिजिटल सेवा एका ठिकाणी. संबंधित विभाग निवडून सेवा आणि अर्ज स्थिती तपासा.','helpHi':'केंद्र और सहभागी राज्य सेवाएँ एक जगह। संबंधित विभाग चुनकर सेवा और आवेदन स्थिति देखें।','helpEn':'Access services from central and participating state departments in one place. Choose the relevant department to check service and application status.'},
    {'id':'epfo','titleMr':'EPFO – भविष्य निर्वाह निधी','titleHi':'EPFO – भविष्य निधि','titleEn':'EPFO – Provident Fund Services','department':'Employees’ Provident Fund Organisation','category':'नोकरी व कामगार','url':'https://www.epfindia.gov.in/','helpMr':'UAN, PF खाते, दावे आणि पेन्शनविषयी अधिकृत माहिती. सदस्य सेवा / Unified Member Portal मधून दावा स्थिती तपासा.','helpHi':'UAN, PF खाता, दावे और पेंशन की जानकारी। Member Services / Unified Member Portal में दावा स्थिति देखें।','helpEn':'Official UAN, PF account, claims and pension information. Use Member Services / Unified Member Portal to track claims.'},
    {'id':'gst','titleMr':'GST पोर्टल','titleHi':'GST पोर्टल','titleEn':'GST Portal','department':'Goods and Services Tax Network','category':'व्यवसाय व कर','url':'https://www.gst.gov.in/','helpMr':'GST नोंदणी, कर विवरण आणि अर्ज सेवा. ARN / Reference Number वापरून संबंधित Track Application पर्याय तपासा.','helpHi':'GST पंजीकरण, रिटर्न और आवेदन सेवाएँ। ARN / Reference Number से स्थिति देखें।','helpEn':'GST registration, returns and application services. Use the ARN / Reference Number in the relevant tracking option.'},
    {'id':'ncs','titleMr':'राष्ट्रीय करिअर सेवा – नोकरी','titleHi':'राष्ट्रीय करियर सेवा – नौकरी','titleEn':'National Career Service – Jobs','department':'Ministry of Labour & Employment','category':'नोकरी व कामगार','url':'https://www.ncs.gov.in/','helpMr':'नोकरी शोध, नियोक्ता आणि करिअर सेवा. अर्ज केलेल्या नोकरीची स्थिती संबंधित उमेदवार खात्यात तपासा.','helpHi':'नौकरी खोज, नियोक्ता और करियर सेवाएँ। आवेदन की स्थिति अपने उम्मीदवार खाते में देखें।','helpEn':'Job search, employers and career services. Track job applications in your candidate account.'},
    {'id':'india-services','titleMr':'राष्ट्रीय सरकारी सेवा निर्देशिका','titleHi':'राष्ट्रीय सरकारी सेवा निर्देशिका','titleEn':'National Government Services Portal','department':'Government of India','category':'इतर सरकारी सेवा','url':'https://services.india.gov.in/','helpMr':'सेवा, विभाग, राज्य आणि जिल्ह्यानुसार अधिकृत सरकारी सेवा शोधा. प्रत्येक सेवेच्या तपशीलात दिलेला अधिकृत दुवा वापरा.','helpHi':'सेवा, विभाग, राज्य और जिले के अनुसार सरकारी सेवाएँ खोजें। सेवा विवरण में दिया आधिकारिक लिंक खोलें।','helpEn':'Find government services by department, state and district. Follow the official link listed for each service.'},
  ];

  @override
  void initState() {
    super.initState();
    _managed = widget.api.getCustomerContent('officialWebsites');
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _text(Map<String, dynamic> payload, String key) =>
      customerContentText(payload, key, widget.language);

  Future<void> _open(String value) async {
    final uri = customerDocumentUri(value);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ही अधिकृत HTTPS लिंक वैध नाही.')));
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('वेबसाइट उघडता आली नाही.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.language == 'English' ? 'Official Government Websites' : widget.language == 'हिंदी' ? 'आधिकारिक सरकारी वेबसाइट' : 'अधिकृत सरकारी वेबसाइट'),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _managed,
        builder: (context, snapshot) {
          final managed = snapshot.data ?? <Map<String, dynamic>>[];
          final byId = <String, Map<String, dynamic>>{};
          for (var index = 0; index < _defaults.length; index++) {
            final item = _defaults[index];
            byId[item['id']!] = {'id': item['id'], 'payload': {...item, 'order': index + 1}};
          }
          for (final item in managed) {
            final id = item['id']?.toString() ?? '';
            final payload = item['payload'];
            if (id.isNotEmpty && payload is Map) {
              byId[id] = {'id': id, 'payload': Map<String, dynamic>.from(payload)};
            }
          }
          var items = byId.values.where((item) {
            final payload = Map<String, dynamic>.from(item['payload'] as Map);
            if (payload['isPublished'] == false || payload['hideBuiltIn'] == true) return false;
            final q = _search.text.trim().toLowerCase();
            final searchable = [
              _text(payload, 'title'), payload['department'], payload['category'],
              _text(payload, 'help'), payload['url']
            ].join(' ').toLowerCase();
            final categoryOk = _category == 'सर्व' || payload['category'] == _category;
            return categoryOk && (q.isEmpty || searchable.contains(q));
          }).toList();
          items.sort((a, b) {
            final pa = Map<String, dynamic>.from(a['payload'] as Map);
            final pb = Map<String, dynamic>.from(b['payload'] as Map);
            return (pa['order'] is num ? pa['order'] as num : 9999).compareTo(pb['order'] is num ? pb['order'] as num : 9999);
          });
          final categories = <String>{'सर्व', ...items.map((e) => (e['payload'] as Map)['category']?.toString() ?? 'इतर')}.toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: widget.language == 'English' ? 'Search service or department' : widget.language == 'हिंदी' ? 'सेवा या विभाग खोजें' : 'सेवा किंवा विभाग शोधा',
                    filled: true,
                    fillColor: const Color(0xFFFCE4EC),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => ChoiceChip(
                    label: Text(categories[index]),
                    selected: _category == categories[index],
                    onSelected: (_) => setState(() => _category = categories[index]),
                    selectedColor: const Color(0xFFF8BBD0),
                  ),
                ),
              ),
              Expanded(
                child: snapshot.connectionState != ConnectionState.done && managed.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                        ? const Center(child: Text('शोधाशी जुळणारी सेवा आढळली नाही.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final payload = Map<String, dynamic>.from(items[index]['payload'] as Map);
                              final title = _text(payload, 'title');
                              final help = _text(payload, 'help');
                              final url = payload['url']?.toString() ?? '';
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        const Icon(Icons.verified_outlined, color: Color(0xFFE91E63)),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                                      ]),
                                      const SizedBox(height: 5),
                                      Text(payload['department']?.toString() ?? '', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                      if (help.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(help),
                                      ],
                                      if ((payload['statusInstructions'] ?? '').toString().isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text('स्टेटस तपासणी: ${payload['statusInstructions']}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                      ],
                                      const SizedBox(height: 8),
                                      Text(url, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: FilledButton.icon(
                                          onPressed: () => _open(url),
                                          icon: const Icon(Icons.open_in_new),
                                          label: Text(widget.language == 'English' ? 'Open official website' : widget.language == 'हिंदी' ? 'आधिकारिक वेबसाइट खोलें' : 'अधिकृत वेबसाइट उघडा'),
                                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  widget.language == 'English'
                      ? 'Security: Never share OTPs or passwords with NiMo. Enter them only on the official government portal.'
                      : widget.language == 'हिंदी'
                          ? 'सुरक्षा: OTP या पासवर्ड NiMo में साझा न करें। इन्हें केवल आधिकारिक पोर्टल पर दर्ज करें।'
                          : 'सुरक्षा सूचना: NiMo मध्ये OTP / पासवर्ड देऊ नका. ते फक्त अधिकृत सरकारी पोर्टलवरच भरा.',
                  style: const TextStyle(color: Colors.black54, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeBanner {
  const _HomeBanner({required this.title, required this.subtitle, required this.icon, required this.colors});
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
}

class CustomerApplyScreen extends StatefulWidget {
  const CustomerApplyScreen({required this.api, required this.service, super.key});
  final NimoStagingApi api;
  final Map<String, dynamic> service;

  @override
  State<CustomerApplyScreen> createState() => _CustomerApplyScreenState();
}

class _CustomerApplyScreenState extends State<CustomerApplyScreen> {
  final Map<String, TextEditingController> _controllers = {};
  bool _saving = false;

  List<Map<String, dynamic>> get _fields {
    final raw = widget.service['fromInputs'];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _fields.length; i++) {
      _controllers['$i'] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    for (var i = 0; i < _fields.length; i++) {
      final field = _fields[i];
      final required = field['required'] == true || field['isRequired'] == true;
      if (required && (_controllers['$i']?.text.trim().isEmpty ?? true)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${field['label'] ?? field['name'] ?? 'आवश्यक माहिती'} भरा.')),
        );
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final formData = <Map<String, dynamic>>[];
      for (var i = 0; i < _fields.length; i++) {
        final field = _fields[i];
        formData.add({
          'label': field['label']?.toString() ?? field['name']?.toString() ?? 'माहिती ${i + 1}',
          'value': _controllers['$i']?.text.trim() ?? '',
        });
      }
      final result = await widget.api.createCustomerApplication(
        serviceId: widget.service['id'].toString(),
        formData: formData,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('अर्ज नोंदवला. अर्ज क्रमांक: ${result['id']}')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error is NimoApiException ? error.message : 'अर्ज नोंदवता आला नाही.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    return Scaffold(
      appBar: AppBar(
        title: const Text('सेवेचा अर्ज'),
        backgroundColor: const Color(0xFFE91E63),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(service['name']?.toString() ?? 'सेवा', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (service['details'] != null) Text(service['details'].toString()),
          if (service['price'] != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('शुल्क: ₹${service['price']}', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 18),
          if (_fields.isEmpty)
            const Text('या सेवेसाठी अर्ज फॉर्म अजून उपलब्ध नाही. कृपया सेवा केंद्राशी संपर्क साधा.'),
          for (var i = 0; i < _fields.length; i++) ...[
            TextFormField(
              controller: _controllers['$i'],
              decoration: InputDecoration(
                labelText: '${_fields[i]['label'] ?? _fields[i]['name'] ?? 'माहिती ${i + 1}'}',
                border: const OutlineInputBorder(),
              ),
              keyboardType: _fields[i]['type'] == 'number' ? TextInputType.number : TextInputType.text,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _saving || _fields.isEmpty ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
              child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('अर्ज सबमिट करा'),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerPdfPreviewScreen extends StatelessWidget {
  const CustomerPdfPreviewScreen({required this.filePath, required this.title, super.key});
  final String filePath;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      backgroundColor: const Color(0xFFE91E63),
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          tooltip: 'PDF डाउनलोड करा',
          icon: const Icon(Icons.download_outlined),
          onPressed: () async {
            try {
              final savedPath = await FilePicker.platform.saveFile(
                dialogTitle: 'PDF जतन करा',
                fileName: '${title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.pdf',
                type: FileType.custom,
                allowedExtensions: ['pdf'],
              );
              if (savedPath != null) {
                await File(savedPath).writeAsBytes(await File(filePath).readAsBytes(), flush: true);
              }
            } catch (error) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF जतन करता आली नाही: $error')));
            }
          },
        ),
        IconButton(
          tooltip: 'PDF शेअर करा / प्रिंट',
          icon: const Icon(Icons.share_outlined),
          onPressed: () => Share.shareXFiles([XFile(filePath)], text: title),
        ),
      ],
    ),
    body: PDFView(
      filePath: filePath,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
    ),
  );
}


class ShortVideoReel extends StatefulWidget {
  const ShortVideoReel({
    required this.api,
    required this.record,
    required this.language,
    required this.active,
    super.key,
  });

  final NimoStagingApi api;
  final Map<String, dynamic> record;
  final String language;
  final bool active;

  @override
  State<ShortVideoReel> createState() => _ShortVideoReelState();
}

class _ShortVideoReelState extends State<ShortVideoReel> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;

  Map<String, dynamic> get _payload {
    final raw = widget.record['payload'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  String _localized(String key) => customerContentText(_payload, key, widget.language);

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (_payload['hasVideo'] != true) {
      if (mounted) setState(() { _loading = false; });
      return;
    }
    try {
      final headers = await widget.api.customerVideoHeaders();
      final controller = VideoPlayerController.networkUrl(
        widget.api.customerShortVideoUri(widget.record['id']?.toString() ?? ''),
        httpHeaders: headers,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) return;
      setState(() { _loading = false; });
      if (widget.active) await controller.play();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'व्हिडिओ प्ले करता आला नाही.';
      });
    }
  }

  @override
  void didUpdateWidget(covariant ShortVideoReel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _controller;
    if (controller != null && controller.value.isInitialized && oldWidget.active != widget.active) {
      if (widget.active) {
        controller.play();
      } else {
        controller.pause();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final value = _payload['applyUrl']?.toString() ??
        _payload['applicationUrl']?.toString() ??
        _payload['url']?.toString();
    final uri = customerPlayVideoUri(value);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('या योजनेसाठी अर्ज लिंक उपलब्ध नाही.')));
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अर्ज लिंक उघडता आली नाही.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _localized('title').isNotEmpty
        ? _localized('title')
        : _localized('schemeName').isNotEmpty ? _localized('schemeName') : 'योजनेची माहिती';
    final description = _localized('description');
    final eligibility = _localized('eligibility');
    final documents = _payload['requiredDocuments'] ?? _payload['documents'];
    final documentText = documents is List
        ? documents.where((item) => item != null).join(' • ')
        : documents?.toString() ?? '';
    final controller = _controller;

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (controller != null && controller.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            )
          else
            const Center(child: Icon(Icons.play_circle_outline, color: Colors.white70, size: 76)),
          if (_loading)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else if (_error != null)
            Center(child: Text(_error!, style: const TextStyle(color: Colors.white))),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.12), Colors.transparent, Colors.black.withOpacity(0.82)],
                    stops: const [0, 0.35, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFFE91E63), borderRadius: BorderRadius.circular(20)),
                    child: const Text('NiMo योजना माहिती', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                  const SizedBox(height: 10),
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ],
                  if (eligibility.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('पात्रता: $eligibility', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                  if (documentText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('आवश्यक कागदपत्रे: $documentText', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _apply,
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('अर्ज करा'),
                  ),
                ],
              ),
            ),
          ),
          if (controller != null && controller.value.isInitialized)
            Positioned(
              right: 14,
              top: 14,
              child: IconButton.filledTonal(
                onPressed: () => setState(() {
                  controller.value.isPlaying ? controller.pause() : controller.play();
                }),
                icon: Icon(controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ),
        ],
      ),
    );
  }
}
