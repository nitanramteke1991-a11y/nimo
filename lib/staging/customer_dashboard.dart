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
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('नवीन सूचना उपलब्ध झाल्यावर येथे दिसतील.')),
            ),
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'सूचना',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'प्रोफाइल',
            onSelected: (value) {
              if (value == 'applications') _openApplications();
              if (value == 'logout') _logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'applications', child: ListTile(leading: Icon(Icons.description_outlined), title: Text('माझे अर्ज'), contentPadding: EdgeInsets.zero)),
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
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OfficialWebsiteDirectoryScreen()));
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
    Expanded(child: Card(child: ListTile(leading: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFFE91E63)), title: const Text('My Wallet'), subtitle: const Text('वॉलेट'), onTap: () => _showComingSoon('My Wallet')))),
    Expanded(child: Card(child: ListTile(leading: const Icon(Icons.workspace_premium_outlined, color: Color(0xFFE91E63)), title: const Text('My Subscription'), subtitle: const Text('सदस्यत्व योजना'), onTap: () => _showComingSoon('My Subscription')))),
  ]);

  void _showComingSoon(String feature) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature सुविधा पुढील टप्प्यात जोडली जाईल.')));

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

class OfficialWebsiteDirectoryScreen extends StatelessWidget {
  const OfficialWebsiteDirectoryScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अधिकृत लिंक उपलब्ध नाही.')));
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('वेबसाइट उघडता आली नाही.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <Map<String, String>>[
      {'title': 'PAN Card – UTIITSL', 'department': 'अधिकृत PAN सेवा प्रदाता', 'url': 'https://www.pan.utiitsl.com/', 'help': 'PAN अर्ज आणि उपलब्ध अर्ज-स्थिती सेवा पाहण्यासाठी अधिकृत पोर्टल उघडा.'},
      {'title': 'PAN Card – Protean', 'department': 'अधिकृत PAN सेवा प्रदाता', 'url': 'https://tinpan.proteantech.in/services/pan/pan-index', 'help': 'Acknowledgement / अर्ज क्रमांक वापरून अर्जाची स्थिती तपासा.'},
      {'title': 'Voter ID', 'department': 'भारत निवडणूक आयोग', 'url': 'https://voters.eci.gov.in/', 'help': 'मतदार नोंदणी, दुरुस्ती आणि Track Application Status सुविधा.'},
      {'title': 'Aadhaar – UIDAI', 'department': 'Unique Identification Authority of India', 'url': 'https://myaadhaar.uidai.gov.in/CheckAadhaarStatus', 'help': 'UIDAI च्या अधिकृत पोर्टलवर Aadhaar नोंदणी/अपडेट स्थिती तपासा.'},
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('अधिकृत वेबसाइट व अर्ज स्टेटस'), backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFFCE4EC), borderRadius: BorderRadius.circular(16)),
            child: const Row(children: [
              Icon(Icons.verified_user_outlined, color: Color(0xFFE91E63), size: 30),
              SizedBox(width: 12),
              Expanded(child: Text('अर्ज आणि स्टेटस तपासण्यासाठी संबंधित अधिकृत पोर्टल वापरा.', style: TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
          const SizedBox(height: 14),
          for (final item in items)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item['title']!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(item['department']!, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(item['help']!),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _open(context, item['url']!),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('अधिकृत वेबसाइट उघडा'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                    ),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          const Text('सुरक्षा सूचना: NiMo मध्ये OTP, पासवर्ड किंवा सरकारी पोर्टलचे लॉगिन तपशील देऊ नका. अशी माहिती फक्त अधिकृत वेबसाइटवरच भरा.', style: TextStyle(color: Colors.black54, fontSize: 12)),
        ],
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
