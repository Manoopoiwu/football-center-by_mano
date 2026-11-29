import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FootballCenterApp());
}

class FootballCenterApp extends StatelessWidget {
  const FootballCenterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Football Center',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E141B),
        primaryColor: const Color(0xFF00E676),
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF00E676),
          secondary: const Color(0xFF1E88E5),
          surface: const Color(0xFF17202A),
        ),
        useMaterial3: true,
        home: const HomeShellScreen(),
      ),
    );
  }
}

class MatchItem {
  final String id;
  final String league;
  final String homeTeam;
  final String awayTeam;
  final String score;
  final String status;

  MatchItem({
    required this.id,
    required this.league,
    required this.homeTeam,
    required this.awayTeam,
    required this.score,
    required this.status,
  });

  factory MatchItem.fromJson(Map<String, dynamic> json) {
    return MatchItem(
      id: json['id']?.toString() ?? '',
      league: json['league']?.toString() ?? 'بطولة',
      homeTeam: json['homeTeam']?.toString() ?? 'الفريق الأول',
      awayTeam: json['awayTeam']?.toString() ?? 'الفريق الثاني',
      score: json['score']?.toString() ?? '0 - 0',
      status: json['status']?.toString() ?? 'لم تبدأ',
    );
  }
}

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _currentIndex = 0;
  Timer? _refreshTimer;
  bool _isLoading = false;
  List<MatchItem> _matches = [];
  List<String> _favoriteTeams = [];

  final List<String> _coveredCompetitions = const [
    'الدوري الإنجليزي الممتاز',
    'الدوري الإسباني',
    'الدوري الإيطالي',
    'الدوري الألماني',
    'الدوري الفرنسي',
    'دوري أبطال أوروبا',
    'الدوري الأوروبي',
    'الدوري المصري الممتاز',
    'كأس مصر وكأس الرابطة المصرية',
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadInitialMatches();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchLiveMatches();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _favoriteTeams = prefs.getStringList('favorite_teams') ??
          ['الأهلي', 'الزمالك', 'ليفربول', 'ريال مدريد'];
    });
  }

  Future<void> _toggleFavorite(String teamName) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_favoriteTeams.contains(teamName)) {
        _favoriteTeams.remove(teamName);
      } else {
        _favoriteTeams.add(teamName);
      }
    });
    await prefs.setStringList('favorite_teams', _favoriteTeams);
  }

  void _loadInitialMatches() {
    _matches = [
      MatchItem(
        id: '1',
        league: 'الدوري المصري الممتاز',
        homeTeam: 'الأهلي',
        awayTeam: 'الزمالك',
        score: '1 - 1',
        status: 'مباشر · 68\'',
      ),
      MatchItem(
        id: '2',
        league: 'الدوري الإنجليزي الممتاز',
        homeTeam: 'ليفربول',
        awayTeam: 'أرسنال',
        score: '2 - 1',
        status: 'مباشر · 79\'',
      ),
      MatchItem(
        id: '3',
        league: 'دوري أبطال أوروبا',
        homeTeam: 'ريال مدريد',
        awayTeam: 'بايرن ميونخ',
        score: '0 - 0',
        status: '22:00',
      ),
    ];
  }

  Future<void> _fetchLiveMatches() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse('https://example.com/api/football/matches');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          setState(() {
            _matches = decoded
                .whereType>()
                .map(MatchItem.fromJson)
                .toList();
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildMatchesTab(),
      _buildLeaguesTab(),
      _buildNewsTab(),
      _buildFavoritesTab(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Football Center',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              onPressed: _fetchLiveMatches,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons
