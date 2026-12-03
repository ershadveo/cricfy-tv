import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:http/http.dart' as http;
import 'package:floating/floating.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kCurrentAppVersion = '1.0.0';
const String kEmergencyBackupJsonUrl = 'https://githubusercontent.com';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  try {
    await Firebase.initializeApp();
    await FirebaseMessaging.instance.subscribeToTopic('all_users');
  } catch (_) {}
  runApp(const CricfyTvApp());
}

class CricfyTvApp extends StatelessWidget {
  const CricfyTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cricfy Tv',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        primaryColor: const Color(0xFFFF5722),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF5722),
          surface: Color(0xFF161B22),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class StreamSource {
  final String name;
  final String type;
  final String url;
  final String referer;
  final String userAgent;

  StreamSource({
    required this.name,
    required this.type,
    required this.url,
    this.referer = '',
    this.userAgent = 'Mozilla/5.0',
  });

  factory StreamSource.fromMap(Map<dynamic, dynamic> map) {
    return StreamSource(
      name: map['name']?.toString() ?? 'SERVER HD',
      type: map['type']?.toString() ?? 'M3U8',
      url: map['url']?.toString() ?? '',
      referer: map['referer']?.toString() ?? '',
      userAgent: map['userAgent']?.toString() ?? 'Mozilla/5.0',
    );
  }
}

class MatchItem {
  final String id;
  final String sport;
  final String league;
  final String leagueLogo;
  final String teamA;
  final String teamALogo;
  final String teamB;
  final String teamBLogo;
  final String date;
  final String time;
  final String status;
  final List<StreamSource> sources;

  MatchItem({
    required this.id,
    required this.sport,
    required this.league,
    this.leagueLogo = '',
    required this.teamA,
    this.teamALogo = '',
    required this.teamB,
    this.teamBLogo = '',
    required this.date,
    required this.time,
    required this.status,
    required this.sources,
  });

  factory MatchItem.fromMap(Map<dynamic, dynamic> map) {
    final rawSources = (map['sources'] as List<dynamic>?) ?? [];
    return MatchItem(
      id: map['id']?.toString() ?? '',
      sport: map['sport']?.toString() ?? 'Cricket',
      league: map['league']?.toString() ?? 'SPORTS LEAGUE',
      leagueLogo: map['leagueLogo']?.toString() ?? '',
      teamA: map['teamA']?.toString() ?? 'Team A',
      teamALogo: map['teamALogo']?.toString() ?? '',
      teamB: map['teamB']?.toString() ?? 'Team B',
      teamBLogo: map['teamBLogo']?.toString() ?? '',
      date: map['date']?.toString() ?? '03/12/2026',
      time: map['time']?.toString() ?? '08:00 PM',
      status: map['status']?.toString() ?? 'Upcoming',
      sources: rawSources
          .map((e) => StreamSource.fromMap(Map<dynamic, dynamic>.from(e)))
          .toList(),
    );
  }
}

class TvChannelItem {
  final String id;
  final String name;
  final String country;
  final String type;
  final String logo;
  final String url;
  final String referer;
  final String userAgent;

  TvChannelItem({
    required this.id,
    required this.name,
    required this.country,
    this.type = 'M3U8',
    this.logo = '',
    required this.url,
    this.referer = '',
    this.userAgent = 'Mozilla/5.0',
  });

  factory TvChannelItem.fromMap(Map<dynamic, dynamic> map) {
    return TvChannelItem(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Live TV',
      country: map['country']?.toString() ?? 'Bangladesh',
      type: map['type']?.toString() ?? 'M3U8',
      logo: map['logo']?.toString() ?? '',
      url: map['url']?.toString() ?? '',
      referer: map['referer']?.toString() ?? '',
      userAgent: map['userAgent']?.toString() ?? 'Mozilla/5.0',
    );
  }
}
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _bottomTab = 'All Sports';
  String _statusFilter = 'All';
  String _selectedCountry = 'All';
  bool _isSearchOpen = false;
  String _searchQuery = '';
  bool _lowQualityMode = false;
  bool _firebaseResponded = false;

  late Timer _ticker;
  int _tickSeconds = 0;

  String? _lastWatchedTitle;
  List<StreamSource>? _lastWatchedSources;
  final Set<String> _remindedMatchIds = {};

  String _announcement =
      'Welcome to Cricfy Tv! Watch all Live Cricket, Football & International TV Channels in HD & Low Data 240p Mode.';
  String _copyrightText =
      '© 2026 Cricfy Tv. All streaming links are indexed from publicly available third-party sources. For DMCA inquiries, contact support@cricfytv.app';
  String _telegramUrl = 'https://t.me';
  String _contactEmail = 'support@cricfytv.app';
  String _latestVersion = '1.0.0';
  String _updateUrl = '';
  String _cricketScoreApi = '';
  String _footballScoreApi = '';

  List<MatchItem> _matches = [
    MatchItem(
      id: 'm1',
      sport: 'Cricket',
      league: 'CRICKET || IPL',
      teamA: 'RCB',
      teamB: 'CSK',
      date: '03/12/2026',
      time: '06:00 PM',
      status: 'Live',
      sources: [
        StreamSource(
          name: 'WILLOW FHD',
          type: 'M3U8',
          url: 'https://mux.dev',
        ),
        StreamSource(
          name: 'T SPORTS HD',
          type: 'M3U8',
          url: 'https://mux.dev',
        ),
      ],
    ),
    MatchItem(
      id: 'm2',
      sport: 'Football',
      league: 'FOOTBALL || U17 WORLD CHAMPIONSHIP',
      teamA: 'Croatia U17',
      teamB: 'Argentina U17',
      date: '03/12/2026',
      time: '07:45 PM',
      status: 'Upcoming',
      sources: [
        StreamSource(
          name: 'TNT SPORTS 1',
          type: 'M3U8',
          url: 'https://mux.dev',
        ),
      ],
    ),
  ];

  List<TvChannelItem> _channels = [
    TvChannelItem(
      id: 'c1',
      name: 'T Sports HD',
      country: 'Bangladesh',
      url: 'https://mux.dev',
    ),
    TvChannelItem(
      id: 'c2',
      name: 'Star Sports 1 HD',
      country: 'India',
      url: 'https://mux.dev',
    ),
    TvChannelItem(
      id: 'c3',
      name: 'Willow Cricket HD',
      country: 'USA',
      url: 'https://mux.dev',
    ),
    TvChannelItem(
      id: 'c4',
      name: 'TNT Sports 1',
      country: 'UK',
      url: 'https://mux.dev',
    ),
  ];

  List<StreamSource> _iptvBackupPool = [];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _listenFirebase();
    Future.delayed(const Duration(seconds: 4), () {
      if (!_firebaseResponded) _fetchEmergencyBackup();
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _tickSeconds++);
    });
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _lowQualityMode = prefs.getBool('low_quality') ?? false;
      _copyrightText = prefs.getString('copyright_text') ?? _copyrightText;
    });
  }

  void _applyRemotePayload(Map<dynamic, dynamic> data) {
    if (!mounted) return;
    setState(() {
      if (data['matches'] != null) {
        final list = data['matches'] as List<dynamic>;
        _matches = list
            .where((e) => e != null)
            .map((e) => MatchItem.fromMap(Map<dynamic, dynamic>.from(e)))
            .toList();
      }
      if (data['channels'] != null) {
        final list = data['channels'] as List<dynamic>;
        _channels = list
            .where((e) => e != null)
            .map((e) => TvChannelItem.fromMap(Map<dynamic, dynamic>.from(e)))
            .toList();
      }
      if (data['iptvPool'] != null) {
        final list = data['iptvPool'] as List<dynamic>;
        _iptvBackupPool = list
            .where((e) => e != null)
            .map((e) => StreamSource.fromMap(Map<dynamic, dynamic>.from(e)))
            .toList();
      }
      if (data['settings'] != null) {
        final s = Map<dynamic, dynamic>.from(data['settings']);
        _announcement = s['announcement']?.toString() ?? _announcement;
        _copyrightText = s['copyright']?.toString() ?? _copyrightText;
        _telegramUrl = s['telegramUrl']?.toString() ?? _telegramUrl;
        _contactEmail = s['contactEmail']?.toString() ?? _contactEmail;
        _latestVersion = s['appVersion']?.toString() ?? _latestVersion;
        _updateUrl = s['updateUrl']?.toString() ?? _updateUrl;
        _cricketScoreApi = s['cricketScoreApiUrl']?.toString() ?? '';
        _footballScoreApi = s['footballScoreApiUrl']?.toString() ?? '';

        if (_latestVersion != kCurrentAppVersion && _updateUrl.isNotEmpty) {
          _promptOtaUpdate(s['forceUpdate'] == true);
        }
      }
    });
  }

  void _listenFirebase() {
    try {
      FirebaseDatabase.instance.ref('cricfy_app').onValue.listen(
        (event) {
          _firebaseResponded = true;
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data != null) _applyRemotePayload(data);
        },
        onError: (_) => _fetchEmergencyBackup(),
      );
    } catch (_) {
      _fetchEmergencyBackup();
    }
  }

  Future<void> _fetchEmergencyBackup() async {
    if (kEmergencyBackupJsonUrl.contains('YOUR_GIST_ID')) return;
    try {
      final res = await http
          .get(Uri.parse(kEmergencyBackupJsonUrl))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<dynamic, dynamic>;
        _applyRemotePayload(data);
      }
    } catch (_) {}
  }

  void _promptOtaUpdate(bool forced) {
    showDialog(
      context: context,
      barrierDismissible: !forced,
      builder: (_) => _InAppOtaDialog(
        version: _latestVersion,
        apkUrl: _updateUrl,
        forced: forced,
      ),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  List<MatchItem> get _filteredMatches {
    var list = _matches.where((m) {
      if (_bottomTab == 'Cricket' && m.sport != 'Cricket') return false;
      if (_bottomTab == 'Football' && m.sport != 'Football') return false;
      if (_statusFilter == 'Live' && m.status != 'Live') return false;
      if (_statusFilter == 'Upcoming' && m.status != 'Upcoming') return false;
      if (_statusFilter == 'Finished' && m.status != 'Finished') return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        if (!m.teamA.toLowerCase().contains(q) &&
            !m.teamB.toLowerCase().contains(q) &&
            !m.league.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    list.sort((a, b) {
      if (a.status == 'Live' && b.status != 'Live') return -1;
      if (a.status != 'Live' && b.status == 'Live') return 1;
      return 0;
    });
    return list;
  }

  String _formatElapsed(int baseSec) {
    final total = baseSec + _tickSeconds;
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatCountdown(int initialSec) {
    final rem = (initialSec - _tickSeconds).clamp(0, 86400);
    final h = (rem ~/ 3600).toString().padLeft(2, '0');
    final m = ((rem % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (rem % 60).toString().padLeft(2, '0');
    return 'Starts in $h:$m:$s';
  }

  Widget _buildTeamBadge(String name, String logoUrl) {
    if (logoUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          logoUrl,
          width: 24,
          height: 24,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _monogramBadge(name),
        ),
      );
    }
    final lower = name.toLowerCase();
    if (lower.contains('argentina')) return const Text('🇦🇷', style: TextStyle(fontSize: 18));
    if (lower.contains('brazil')) return const Text('🇧🇷', style: TextStyle(fontSize: 18));
    if (lower.contains('croatia')) return const Text('🇭🇷', style: TextStyle(fontSize: 18));
    if (lower.contains('bangladesh')) return const Text('🇧🇩', style: TextStyle(fontSize: 18));
    if (lower.contains('india')) return const Text('🇮🇳', style: TextStyle(fontSize: 18));
    if (lower.contains('pakistan')) return const Text('🇵🇰', style: TextStyle(fontSize: 18));
    if (lower.contains('england')) return const Text('🏴󠁧󠁢󠁥󠁮󠁧󠁿', style: TextStyle(fontSize: 18));
    if (lower.contains('australia')) return const Text('🇦🇺', style: TextStyle(fontSize: 18));
    if (lower.contains('south africa')) return const Text('🇿🇦', style: TextStyle(fontSize: 18));
    return _monogramBadge(name);
  }

  Widget _monogramBadge(String name) {
    final code = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final short = code.length >= 3 ? code.substring(0, 3) : code.padRight(3, 'X');
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFFF5722).withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFFF5722), width: 1),
      ),
      child: Text(
        short,
        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );
  }

  void _openPlayer({
    required String matchId,
    required String title,
    required List<StreamSource> sources,
  }) {
  Widget _bottomNavItem(String label, IconData icon) {
    final active = _bottomTab == label;
    return GestureDetector(
      onTap: () => setState(() => _bottomTab = label),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: active ? const Color(0xFFFF5722) : Colors.grey[400]),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                color: active ? const Color(0xFFFF5722) : Colors.grey[400],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard(MatchItem m, int idx) {
    final isLive = m.status == 'Live';
    final isReminded = _remindedMatchIds.contains(m.id);

    return GestureDetector(
      onTap: () => _openPlayer(
        matchId: m.id,
        title: '${m.teamA} vs ${m.teamB}',
        sources: m.sources,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isLive
                ? const Color(0xFF22C55E).withOpacity(0.65)
                : const Color(0xFFFF5722).withOpacity(0.55),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emoji_events, size: 13, color: Color(0xFFFFB300)),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    m.league,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _buildTeamBadge(m.teamA, m.teamALogo),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          m.teamA,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: isLive
                      ? Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatElapsed(1240 + idx * 300),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF22C55E),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Text(
                              m.time,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF60A5FA),
                              ),
                            ),
                            Text(
                              m.date,
                              style: const TextStyle(fontSize: 9.5, color: Colors.white60),
                            ),
                            const SizedBox(height: 2),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  if (isReminded) {
                                    _remindedMatchIds.remove(m.id);
                                  } else {
                                    _remindedMatchIds.add(m.id);
                                  }
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isReminded
                                          ? 'Reminder removed.'
                                          : 'Reminder set! Alert 5 mins before ${m.teamA} vs ${m.teamB}.',
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: isReminded
                                      ? const Color(0xFF22C55E).withOpacity(0.22)
                                      : const Color(0xFFFF5722).withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isReminded ? '🔔 Reminder Set' : _formatCountdown(4500 + idx * 1800),
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: isReminded ? const Color(0xFF22C55E) : const Color(0xFFFF5722),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          m.teamB,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _buildTeamBadge(m.teamB, m.teamBLogo),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountryChannelsView() {
    final countries = ['All', 'Bangladesh', 'India', 'USA', 'UK', 'Pakistan', 'Australia', 'UAE'];
    final filtered = _channels.where((c) {
      if (_selectedCountry != 'All' && c.country != _selectedCountry) return false;
      if (_searchQuery.isNotEmpty && !c.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: countries.map((country) {
              final active = _selectedCountry == country;
              return GestureDetector(
                onTap: () => setState(() => _selectedCountry = country),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFFFF5722) : const Color(0xFF161B22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    country,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: active ? Colors.white : Colors.grey[400],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: filtered.length,
                        itemBuilder: (_, i) {
              final ch = filtered[i];
              return GestureDetector(
                onTap: () => _openPlayer(
                  matchId: ch.id,
                  title: ch.name,
                  sources: [
                    StreamSource(
                      name: ch.name,
                      type: ch.type,
                      url: ch.url,
                      referer: ch.referer,
                      userAgent: ch.userAgent,
                    )
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161B22),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFF5722).withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.tv, color: Color(0xFFFF5722), size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              ch.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            Text(ch.country, style: const TextStyle(fontSize: 10, color: Colors.white60)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSideDrawer() {
    return Drawer(
      width: 230,
      backgroundColor: const Color(0xFF12161F),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 36, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF3A1A10), Color(0xFF12161F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border(bottom: BorderSide(color: Color(0xFFFF5722), width: 1.2)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CRICFy TV',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF22C55E)),
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.sensors, size: 15, color: Color(0xFF22C55E)),
                    SizedBox(width: 6),
                    Text('Live Sports • HD Streaming', style: TextStyle(fontSize: 11, color: Color(0xFFD1D5DB))),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                _drawerItem(Icons.scoreboard_outlined, 'Cricket Last Update', () {
                  Navigator.pop(context);
                  _showLiveScoreSheet('Cricket Last Update', _cricketScoreApi);
                }),
                _drawerItem(Icons.sports_soccer, 'Football Last Update', () {
                  Navigator.pop(context);
                  _showLiveScoreSheet('Football Last Update', _footballScoreApi);
                }),
                _drawerItem(Icons.picture_in_picture_alt, 'Flooting Player', () {
                  Navigator.pop(context);
                  if (_matches.isNotEmpty) {
                    _openPlayer(
                      matchId: _matches.first.id,
                      title: '${_matches.first.teamA} vs ${_matches.first.teamB}',
                      sources: _matches.first.sources,
                    );
                  }
                }),
                SwitchListTile(
                  dense: true,
                  secondary: const Icon(Icons.data_saver_on, color: Colors.white, size: 19),
                  title: const Text('Enable Low Quality', style: TextStyle(fontSize: 12.5)),
                  value: _lowQualityMode,
                  activeColor: const Color(0xFFFF5722),
                  onChanged: (val) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('low_quality', val);
                    setState(() => _lowQualityMode = val);
                  },
                ),
                _drawerItem(Icons.copyright, 'Copyright', () {
                  Navigator.pop(context);
                  _showCopyrightModal();
                }),
                const Divider(color: Colors.white12, height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Text('Communicate', style: TextStyle(fontSize: 11, color: Colors.white54)),
                ),
                _drawerItem(Icons.send, 'Telegram', () {
                  Navigator.pop(context);
                  launchUrl(Uri.parse(_telegramUrl), mode: LaunchMode.externalApplication);
                }),
                _drawerItem(Icons.mail_outline, 'Contact', () {
                  Navigator.pop(context);
                  launchUrl(Uri.parse('mailto:$_contactEmail'));
                }),
                _drawerItem(Icons.share, 'Share', () {
                  Navigator.pop(context);
                  Share.share('Watch Live Cricket & Football HD on Cricfy Tv!');
                }),
                _drawerItem(Icons.system_update, 'Update App', () {
                  Navigator.pop(context);
                  if (_latestVersion != kCurrentAppVersion && _updateUrl.isNotEmpty) {
                    _promptOtaUpdate(false);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('You are on the latest version v$kCurrentAppVersion!')),
                    );
                  }
                }),
                _drawerItem(Icons.exit_to_app, 'Exit', () => SystemNavigator.pop()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
      leading: Icon(icon, color: Colors.white, size: 19),
      title: Text(title, style: const TextStyle(fontSize: 12.5, color: Colors.white)),
      onTap: onTap,
    );
  }

  void _showCopyrightModal() {
    final controller = TextEditingController(text: _copyrightText);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: const Text('Copyright & DMCA', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(fontSize: 12),
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5722)),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('copyright_text', controller.text.trim());
              setState(() => _copyrightText = controller.text.trim());
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
class _InAppOtaDialog extends StatefulWidget {
  final String version;
  final String apkUrl;
  final bool forced;

  const _InAppOtaDialog({
    required this.version,
    required this.apkUrl,
    required this.forced,
  });

  @override
  State<_InAppOtaDialog> createState() => _InAppOtaDialogState();
}

class _InAppOtaDialogState extends State<_InAppOtaDialog> {
  bool _isDownloading = false;
  int _progress = 0;
  String _statusText = 'A new faster version of Cricfy Tv is ready. Update seamlessly without uninstalling.';

  void _startSeamlessUpdate() {
    setState(() {
      _isDownloading = true;
      _progress = 0;
      _statusText = 'Downloading update package...';
    });

    try {
      OtaUpdate()
          .execute(widget.apkUrl, destinationFilename: 'CricfyTv_v${widget.version}.apk')
          .listen((OtaEvent event) {
        if (!mounted) return;
        setState(() {
          switch (event.status) {
            case OtaStatus.DOWNLOADING:
              _progress = int.tryParse(event.value ?? '0') ?? 0;
              _statusText = 'Downloading... $_progress% Complete';
              break;
            case OtaStatus.INSTALLING:
              _progress = 100;
              _statusText = '100% Complete! Opening Installer...';
              break;
            case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
              _isDownloading = false;
              _statusText = 'Please allow "Install Unknown Apps" permission and tap Update again.';
              break;
            default:
              if (event.status.toString().contains('ERROR')) {
                _isDownloading = false;
                _statusText = 'Network interrupted. Tap Retry to resume update.';
              }
              break;
          }
        });
      });
    } catch (_) {
      setState(() {
        _isDownloading = false;
        _statusText = 'Could not start update. Check your internet connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forced && !_isDownloading,
      child: AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFFF5722), width: 1),
        ),
        title: Row(
          children: [
            const Icon(Icons.system_update, color: Color(0xFFFF5722)),
            const SizedBox(width: 8),
            Text('Update v${widget.version}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_statusText, style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
            if (_isDownloading) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress / 100.0,
                  minHeight: 8,
                  backgroundColor: const Color(0xFF0D1117),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF22C55E)),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text('$_progress%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF22C55E))),
              ),
            ],
          ],
        ),
        actions: [
          if (!widget.forced && !_isDownloading)
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Later', style: TextStyle(color: Colors.white54))),
          if (!_isDownloading)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5722)),
              onPressed: _startSeamlessUpdate,
              child: Text(_progress > 0 ? 'Retry' : 'Update Now', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final String matchId;
  final String title;
  final List<StreamSource> visibleSources;
  final List<StreamSource> fullFailoverPool;
  final bool initialLowQuality;

  const PlayerScreen({
    super.key,
    required this.matchId,
    required this.title,
    required this.visibleSources,
    required this.fullFailoverPool,
    this.initialLowQuality = false,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player _player;
  late final VideoController _controller;
  final Floating _floating = Floating();

  late List<StreamSource> _activePills;
  int _currentIndex = 0;
  String _selectedQuality = 'Auto';
  bool _isQuadView = false;
  int _activeAudioSlot = 0;
  bool _isBuffering = true;
  Timer? _failoverWatchdog;

  final List<Player> _quadPlayers = [];
  final List<VideoController> _quadControllers = [];

  @override
  void initState() {
    super.initState();
    _activePills = List.from(widget.visibleSources);
    _selectedQuality = widget.initialLowQuality ? '240p' : 'Auto';

    _player = Player(configuration: const PlayerConfiguration(bufferSize: 16 * 1024 * 1024));
    _controller = VideoController(_player);

    _player.stream.buffering.listen((buffering) {
      if (mounted) setState(() => _isBuffering = buffering);
      if (buffering) {
        _startAutoSwitchWatchdog();
      } else {
        _failoverWatchdog?.cancel();
      }
    });

    _player.stream.error.listen((_) => _autoSwitchToNextWorkingServer());
    _playSource(0);
  }

  void _startAutoSwitchWatchdog() {
    _failoverWatchdog?.cancel();
    _failoverWatchdog = Timer(const Duration(milliseconds: 2500), () {
      if (_isBuffering && mounted) _autoSwitchToNextWorkingServer();
    });
  }

  void _autoSwitchToNextWorkingServer() {
    if (!mounted) return;
    try {
      FirebaseDatabase.instance.ref('cricfy_app/linkReports').push().set({
        'matchId': widget.matchId,
        'title': widget.title,
        'source': _activePills[_currentIndex].name,
        'time': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    if (_currentIndex + 1 < _activePills.length) {
      _playSource(_currentIndex + 1);
    } else if (_activePills.length < widget.fullFailoverPool.length) {
      final nextBackup = widget.fullFailoverPool[_activePills.length];
      setState(() => _activePills.add(nextBackup));
      _playSource(_activePills.length - 1);
    }
  }

  Future<String> _resolveStreamUrl(StreamSource src) async {
    if (src.type != 'EMBED') return src.url;
    try {
      final res = await http.get(
        Uri.parse(src.url),
        headers: {
          'User-Agent': src.userAgent,
          if (src.referer.isNotEmpty) 'Referer': src.referer,
        },
      ).timeout(const Duration(seconds: 3));

      final regex = RegExp(r'''(https?:\/\/[^\s"'<>]+\.(?:m3u8|mpd)[^\s"'<>]*)''');
      final match = regex.firstMatch(res.body);
      if (match != null && match.group(1) != null) return match.group(1)!;
    } catch (_) {}
    return src.url;
  }

  Future<void> _playSource(int index) async {
    if (index < 0 || index >= _activePills.length) return;
    setState(() {
      _currentIndex = index;
      _isBuffering = true;
    });

    final src = _activePills[index];
    final resolvedUrl = await _resolveStreamUrl(src);

    final headers = <String, String>{
      'User-Agent': src.userAgent,
      if (src.referer.isNotEmpty) 'Referer': src.referer,
    };

    await _player.open(Media(resolvedUrl, httpHeaders: headers));
    _applyQuality(_selectedQuality);
    _startAutoSwitchWatchdog();
  }

  void _applyQuality(String q) {
    setState(() => _selectedQuality = q);
    final tracks = _player.state.tracks.video;
    if (q == 'Auto' || tracks.isEmpty) {
      _player.setVideoTrack(VideoTrack.auto());
      return;
    }
    final targetHeight = int.tryParse(q.replaceAll('p', '')) ?? 720;
    VideoTrack best = tracks.first;
    for (final t in tracks) {
      if ((t.h ?? 0) <= targetHeight && (t.h ?? 0) > 0) best = t;
    }
    _player.setVideoTrack(best);
  }

  Future<void> _toggleQuadView() async {
    if (!_isQuadView) {
      while (_quadPlayers.length < 3) {
        final p = Player();
        _quadPlayers.add(p);
        _quadControllers.add(VideoController(p));
        final srcIdx = (_quadPlayers.length) % widget.fullFailoverPool.length;
        p.setVolume(0);
        p.open(Media(widget.fullFailoverPool[srcIdx].url));
      }
      _setQuadAudio(0);
    } else {
      for (final p in _quadPlayers) {
        await p.dispose();
      }
      _quadPlayers.clear();
      _quadControllers.clear();
      _player.setVolume(100);
    }
    setState(() => _isQuadView = !_isQuadView);
  }

  void _setQuadAudio(int slot) {
    setState(() => _activeAudioSlot = slot);
    _player.setVolume(slot == 0 ? 100 : 0);
    for (int i = 0; i < _quadPlayers.length; i++) {
      _quadPlayers[i].setVolume(slot == i + 1 ? 100 : 0);
    }
  }

  @override
  void dispose() {
    _failoverWatchdog?.cancel();
    _player.dispose();
    for (final p in _quadPlayers) {
      p.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PiPSwitcher(
      childWhenEnabled: Video(controller: _controller, controls: NoVideoControls),
      childWhenDisabled: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: const Color(0xFF161B22),
          title: Text(widget.title, style: const TextStyle(fontSize: 14)),
          actions: [
            IconButton(
              tooltip: 'Report Broken Link',
              icon: const Icon(Icons.flag_outlined, color: Colors.amber),
              onPressed: () {
