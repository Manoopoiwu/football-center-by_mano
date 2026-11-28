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
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E676),
          secondary: Color(0xFF1E88E5),
          surface: Color(0xFF17202A),
        ),
        useMaterial3: true,
      ),
      home: const HomeShellScreen(),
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
        status: 'مباشر • 68\'',
      ),
      MatchItem(
        id: '2',
        league: 'الدوري الإنجليزي الممتاز',
        homeTeam: 'ليفربول',
        awayTeam: 'أرسنال',
        score: '2 - 1',
        status: 'مباشر • 79\'',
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
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
        body: screens[_currentIndex],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.sports_soccer), label: 'المباريات'),
            NavigationDestination(icon: Icon(Icons.emoji_events), label: 'البطولات'),
            NavigationDestination(icon: Icon(Icons.newspaper), label: 'الأخبار'),
            NavigationDestination(icon: Icon(Icons.star), label: 'المفضلة'),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _matches.length,
      itemBuilder: (context, index) {
        final match = _matches[index];
        final isFav = _favoriteTeams.contains(match.homeTeam) ||
            _favoriteTeams.contains(match.awayTeam);
        return Card(
          color: const Color(0xFF17202A),
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      match.league,
                      style: const TextStyle(
                        color: Color(0xFF00E676),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      match.status,
                      style: const TextStyle(color: Colors.amber, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        match.homeTeam,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E141B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        match.score,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        match.awayTeam,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _toggleFavorite(match.homeTeam),
                    icon: Icon(
                      isFav ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLeaguesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _coveredCompetitions.length,
      itemBuilder: (context, index) {
        final league = _coveredCompetitions[index];
        return Card(
          color: const Color(0xFF17202A),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.emoji_events, color: Color(0xFF00E676)),
            title: Text(league),
            trailing: const Icon(Icons.chevron_left),
          ),
        );
      },
    );
  }

  Widget _buildNewsTab() {
    final sampleNews = [
      'تغطية مباشرة لأبرز مواجهات الدوري المصري الممتاز وكأس مصر',
      'صراع القمة في الدوريات الخمس الكبرى ودوري أبطال أوروبا',
      'تحديثات فورية للنتائج والإحصائيات عبر Football Center',
    ];
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: sampleNews.length,
      itemBuilder: (context, index) {
        return Card(
          color: const Color(0xFF17202A),
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const Icon(Icons.article, color: Color(0xFF1E88E5)),
            title: Text(sampleNews[index]),
            subtitle: const Text('Football Center News'),
          ),
        );
      },
    );
  }

  Widget _buildFavoritesTab() {
    if (_favoriteTeams.isEmpty) {
      return const Center(child: Text('لا توجد فرق مفضلة بعد'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _favoriteTeams.length,
      itemBuilder: (context, index) {
        final team = _favoriteTeams[index];
        return Card(
          color: const Color(0xFF17202A),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.star, color: Colors.amber),
            title: Text(team),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _toggleFavorite(team),
            ),
          ),
        );
      },
    );
  }
}
