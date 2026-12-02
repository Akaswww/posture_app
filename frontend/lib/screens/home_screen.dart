import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_card.dart';
import 'camera_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Exercise> _exercises = [];
  List<String> _bodyParts = ['All'];
  String _selectedPart = 'All';
  bool _loading = true;
  bool _serverOnline = false;
  String _error = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _init() async {
    setState(() => _loading = true);
    _serverOnline = await ApiService.checkHealth();
    if (!_serverOnline) {
      setState(() { _loading = false; _error = 'Cannot connect to backend.\nStart the server on port 8000.'; });
      return;
    }
    await _loadBodyParts();
    await _loadExercises();
  }

  Future<void> _loadBodyParts() async {
    try {
      final parts = await ApiService.getBodyParts();
      setState(() => _bodyParts = ['All', ...parts.map((p) => p['part_name'] as String)]);
    } catch (_) {}
  }

  Future<void> _loadExercises({String? query, String? bodyPart}) async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getExercises(
        query: query,
        bodyPart: (bodyPart != null && bodyPart != 'All') ? bodyPart : null,
      );
      setState(() { _exercises = data; _loading = false; _error = ''; });
    } catch (e) {
      setState(() { _loading = false; _error = '$e'; });
    }
  }

  void _onSearch() => _loadExercises(query: _searchCtrl.text.trim(), bodyPart: _selectedPart);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildStatusRow(),
            _buildBodyPartTabs(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.35)),
          ),
          child: const Icon(Icons.sports_gymnastics, color: AppTheme.primaryBlue, size: 26),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PostureAI',
              style: TextStyle(color: AppTheme.textWhite, fontSize: 24, fontWeight: FontWeight.w800)),
            Text('Real-time posture correction',
              style: TextStyle(color: AppTheme.textGrey, fontSize: 12)),
          ],
        ),
      ],
    ),
  );

  Widget _buildSearchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: TextField(
      controller: _searchCtrl,
      style: const TextStyle(color: AppTheme.textWhite),
      decoration: InputDecoration(
        hintText: 'Search exercises...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchCtrl.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18, color: AppTheme.textGrey),
                onPressed: () { _searchCtrl.clear(); _loadExercises(bodyPart: _selectedPart); })
            : null,
      ),
    ),
  );

  Widget _buildStatusRow() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    child: Row(
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _serverOnline ? AppTheme.successGreen : AppTheme.errorRed,
          boxShadow: _serverOnline
              ? [BoxShadow(color: AppTheme.successGreen.withValues(alpha: 0.5), blurRadius: 6)]
              : [],
        )),
        const SizedBox(width: 6),
        Text(_serverOnline ? 'Server connected' : 'Server offline',
          style: TextStyle(
            color: _serverOnline ? AppTheme.successGreen : AppTheme.errorRed,
            fontSize: 12, fontWeight: FontWeight.w500)),
        const Spacer(),
        GestureDetector(
          onTap: _init,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Row(children: [
              Icon(Icons.refresh, color: AppTheme.textGrey, size: 14),
              SizedBox(width: 4),
              Text('Refresh', style: TextStyle(color: AppTheme.textGrey, fontSize: 12)),
            ]),
          ),
        ),
      ],
    ),
  );

  Widget _buildBodyPartTabs() {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(top: 6, bottom: 2),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _bodyParts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final part = _bodyParts[i];
          final selected = part == _selectedPart;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedPart = part);
              _loadExercises(query: _searchCtrl.text.trim(), bodyPart: part);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? AppTheme.primaryBlue : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? AppTheme.primaryBlue : AppTheme.borderColor,
                ),
              ),
              child: Text(part,
                style: TextStyle(
                  color: selected ? Colors.black : AppTheme.textGrey,
                  fontSize: 12, fontWeight: FontWeight.w600,
                )),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue));
    if (_error.isNotEmpty) return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, color: AppTheme.errorRed, size: 48),
            const SizedBox(height: 16),
            Text(_error, style: const TextStyle(color: AppTheme.textGrey, fontSize: 14), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _init,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue, foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
    if (_exercises.isEmpty) return const Center(
      child: Text('No exercises found', style: TextStyle(color: AppTheme.textGrey)));

    return RefreshIndicator(
      color: AppTheme.primaryBlue,
      backgroundColor: AppTheme.cardColor,
      onRefresh: () => _loadExercises(query: _searchCtrl.text.trim(), bodyPart: _selectedPart),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24, top: 4),
        itemCount: _exercises.length,
        itemBuilder: (ctx, i) {
          final ex = _exercises[i];
          return ExerciseCard(
            exercise: ex,
            onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => CameraScreen(exercise: ex))),
          );
        },
      ),
    );
  }
}