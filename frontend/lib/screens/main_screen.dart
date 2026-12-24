import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:animate_do/animate_do.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../models/report_model.dart';
import '../utils/formatters.dart';
import '../utils/date_utils.dart';
import '../utils/unit_converter.dart';
import 'capture_screen.dart';
import 'report_history_screen.dart';
import 'ai_chat_screen.dart';
import '../widgets/glass_card.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/user_guide_dialog.dart';
import 'auth_screen.dart';
import 'settings_screen.dart';
import '../utils/biomarker_dictionary.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Main screen with bottom navigation: Dashboard, Scan, My Reports.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final GlobalKey<AiChatScreenState> _chatKey = GlobalKey<AiChatScreenState>();

  // Onboarding tour state
  bool _showTour = false;
  int _tourStep = 0;
  final List<GlobalKey> _navKeys = List.generate(5, (_) => GlobalKey());
  final GlobalKey _dateFilterKey = GlobalKey();
  final GlobalKey _refreshKey = GlobalKey();

  // Dashboard state
  List<MedicalReport> _reports = [];
  bool _isLoadingDashboard = true;
  String? _dashboardError;
  String? _healthSummary;
  bool _isLoadingSummary = false;
  String? _summaryError;
  
  // Multi-Attribute Chart state
  final Set<String> _selectedMultiAttributes = {};

  DateTimeRange? _selectedDateRange;
  final List<Color> _lineColors = [
    AppTheme.primary,          // QIU Passion Red
    const Color(0xFF137B64),   // Clinical Emerald
    const Color(0xFF0D6F83),   // Clinical Teal-Blue
    const Color(0xFFD98A1A),   // Amber
    const Color(0xFF231F20),   // QIU Black
    const Color(0xFFB3352F),   // Deep Crimson
    const Color(0xFF52525B),   // Neutral Slate
    const Color(0xFF8A5A12),   // Ochre
  ];

  bool _isMultiAttributeExpanded = false;

  // Categories moved to BiomarkerDictionary.medicalCategories

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstTimeUser();
    });
  }

  Future<void> _checkFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final bool hasSeenGuide = prefs.getBool('has_seen_user_guide_v1') ?? false;
    if (!hasSeenGuide) {
      if (mounted) {
        setState(() {
          _showTour = true;
          _tourStep = 0;
          _currentIndex = 1; // Start at Scan tab (first step of tour)
        });
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _fetchDashboardData() async {
    setState(() {
      _isLoadingDashboard = true;
      _dashboardError = null;
      _isLoadingSummary = true;
      _summaryError = null;
    });

    final fetchReportsFuture = ApiService.fetchMyReports();
    final fetchSummaryFuture = ApiService.fetchHealthSummary();

    try {
      final reports = await fetchReportsFuture;
      if (mounted) {
        setState(() {
          _reports = reports;
          _isLoadingDashboard = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingDashboard = false;
          _dashboardError = e.toString();
        });
      }
    }

    try {
      final summary = await fetchSummaryFuture;
      if (mounted) {
        setState(() {
          _healthSummary = summary;
          _isLoadingSummary = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSummary = false;
          _summaryError = e.toString();
        });
      }
    }
  }


  double? _parseValue(String val) {
    final regex = RegExp(r'[+-]?([0-9]*[.])?[0-9]+');
    final match = regex.firstMatch(val);
    if (match != null) {
      return double.tryParse(match.group(0)!);
    }
    return null;
  }

  DateTime _parseDate(String? dateStr, String uploadTime) {
    if (dateStr == null || dateStr.trim().isEmpty) {
      try {
        return DateTime.parse(uploadTime);
      } catch (_) {
        return DateTime.now();
      }
    }
    
    final parsed = DateParser.parse(dateStr);
    if (parsed != null) return parsed;
    
    try {
      return DateTime.parse(uploadTime);
    } catch (_) {
      return DateTime.now();
    }
  }



  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 900;
    final Widget tabStack = IndexedStack(
      index: _currentIndex,
      children: [
        _buildDashboardTab(),
        const CaptureScreen(),
        AiChatScreen(key: _chatKey, dateRange: _selectedDateRange),
        const ReportHistoryScreen(),
        SettingsScreen(onTriggerGuide: _startTour),
      ],
    );

    Widget mainContent = Scaffold(
      body: isDesktop
          ? LiquidAmbientBackdrop(
              child: Row(
                children: [
                  _buildDesktopSidebar(),
                  Expanded(child: tabStack),
                ],
              ),
            )
          : tabStack,
      bottomNavigationBar: isDesktop ? null : _buildBottomNavBar(),
    );

    if (_showTour) {
      mainContent = Stack(
        children: [
          mainContent,
          _buildTourOverlay(),
        ],
      );
    }

    return mainContent;
  }

  Widget _buildDesktopSidebar() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final String userName = (AuthService.currentUser?['name'] ?? 'User').toString();

    final items = <({int index, IconData icon, IconData activeIcon, String label})>[
      (index: 0, icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
      (index: 1, icon: Icons.document_scanner_outlined, activeIcon: Icons.document_scanner_rounded, label: 'Scan Report'),
      (index: 2, icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome_rounded, label: 'AI Assistant'),
      (index: 3, icon: Icons.history_outlined, activeIcon: Icons.history_rounded, label: 'My Reports'),
      (index: 4, icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
    ];

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 248,
          decoration: BoxDecoration(
            color: (isDark ? AppTheme.navSurfaceDark : AppTheme.navSurfaceLight)
                .withValues(alpha: 0.78),
            border: Border(
              right: BorderSide(color: cs.outline, width: 1),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient(context),
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            boxShadow: AppTheme.primaryShadow(context),
                          ),
                          child: const Icon(
                            Icons.document_scanner_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MedScan',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: cs.onSurface,
                                ),
                              ),
                              Text(
                                'QIU Clinical OCR',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.brandOnSoft(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'WORKSPACE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 4),
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        final bool isActive = _currentIndex == item.index;
                        return LiquidSquish(
                          onTap: () => setState(() => _currentIndex = item.index),
                          child: AnimatedContainer(
                            key: _navKeys[item.index],
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            height: AppTheme.compactControlHeight,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              gradient: isActive ? AppTheme.accentGlassGradient(context) : null,
                              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                              border: isActive
                                  ? Border.all(
                                      color: AppTheme.primary.withValues(alpha: isDark ? 0.42 : 0.36),
                                      width: 1,
                                    )
                                  : null,
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isActive ? item.activeIcon : item.icon,
                                  size: 20,
                                  color: isActive
                                      ? AppTheme.brandOnSoft(context)
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                      color: isActive
                                          ? AppTheme.brandOnSoft(context)
                                          : cs.onSurface,
                                    ),
                                  ),
                                ),
                                if (isActive)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Theme',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const LiquidThemeToggle(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: AppTheme.primary,
                          child: Text(
                            userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        Tooltip(
                          message: 'Page guide',
                          child: InkWell(
                            onTap: _startTour,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.help_outline_rounded,
                                size: 18,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildDashboardTab() {
    return LiquidAmbientBackdrop(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildDashboardHeader(),
            Expanded(
              child: _isLoadingDashboard
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    )
                  : _dashboardError != null
                      ? _buildDashboardError()
                      : _buildDashboardContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHeader() {
    final bool isDesktop = MediaQuery.of(context).size.width >= 900;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: LiquidMarqueeHero(
        title: _getGreeting(),
        marqueeText: 'MEDSCAN CLINICAL DASHBOARD',
        subtitle: 'Quest International University · Health Intelligence',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: 'Filter date range',
              child: LiquidSquish(
                onTap: _showSimplifiedDatePicker,
                child: Container(
                  key: _dateFilterKey,
                  width: AppTheme.compactControlHeight,
                  height: AppTheme.compactControlHeight,
                  decoration: BoxDecoration(
                    color: _selectedDateRange != null
                        ? AppTheme.brandSoft(context)
                        : cs.surfaceContainerHighest.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: _selectedDateRange != null ? AppTheme.primary : cs.outline,
                      width: _selectedDateRange != null ? 1.5 : 1,
                    ),
                  ),
                  child: Icon(
                    _selectedDateRange != null
                        ? Icons.date_range_rounded
                        : Icons.calendar_today_rounded,
                    size: 19,
                    color: _selectedDateRange != null
                        ? AppTheme.brandOnSoft(context)
                        : cs.onSurface,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Refresh dashboard',
              child: LiquidSquish(
                onTap: _fetchDashboardData,
                child: Container(
                  key: _refreshKey,
                  width: AppTheme.compactControlHeight,
                  height: AppTheme.compactControlHeight,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(color: cs.outline),
                  ),
                  child: Icon(Icons.refresh_rounded, size: 20, color: cs.onSurface),
                ),
              ),
            ),
            if (!isDesktop) ...[
              const SizedBox(width: 8),
              const LiquidThemeToggle(),
            ],
          ],
        ),
      ),
    );
  }

  void _showSimplifiedDatePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return _FilterBottomSheetContent(
          initialRange: _selectedDateRange,
          onApply: (range) {
            setState(() => _selectedDateRange = range);
            _chatKey.currentState?.updateDateRange(range);
          },
          onOpenCalendar: () {
            Navigator.pop(context);
            _showCalendarPicker();
          },
        );
      },
    );
  }

  Future<void> _showCalendarPicker() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      initialDateRange: _selectedDateRange,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      _chatKey.currentState?.updateDateRange(picked);
    }
  }

  Widget _buildDashboardError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(Icons.cloud_off_rounded, size: 48, color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 24),
            Text('Unable to Load Dashboard',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 8),
            Text(_dashboardError ?? 'An unknown error occurred.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.5)),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _fetchDashboardData,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient(context),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppTheme.primaryShadow(context),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text('Retry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    final name = AuthService.currentUser?['name'] ?? 'User';
    
    String greeting;
    if (hour >= 5 && hour < 12) {
      greeting = 'Good Morning';
    } else if (hour >= 12 && hour < 17) {
      greeting = 'Good Afternoon';
    } else if (hour >= 17 && hour < 21) {
      greeting = 'Good Evening';
    } else {
      greeting = 'Good Night';
    }
    
    return '$greeting, $name';
  }

  Widget _buildAiAnalysis() {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      showBorder: false,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient(context),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: const Icon(Icons.trending_up_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getGreeting(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface, letterSpacing: -0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget? _buildMiniChart(String testKey, List<MedicalReport> validReports, String displayName) {
    List<FlSpot> spots = [];
    bool isDiscrete = false;
    double minX = 0;
    double maxX = (validReports.length - 1).toDouble();
    if (maxX < 1) maxX = 1;

    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    final entry = BiomarkerDictionary.getEntryByKey(testKey);
    final targetUnit = entry?.unit ?? '';

    // Parse ref range for numeric abnormal detection
    double? refLow, refHigh;
    if (entry != null) {
      final gender = _determineGender(validReports);
      final rangeText = BiomarkerDictionary.getGenderSpecificRange(entry.referenceRange, gender);
      if (rangeText != null && rangeText != 'N/A') {
        final nums = RegExp(r'[\d]+\.?[\d]*').allMatches(rangeText).map((m) => double.tryParse(m.group(0)!)).whereType<double>().toList();
        if (nums.length >= 2) {
          refLow = nums[0]; refHigh = nums[1];
        } else if (nums.length == 1) {
          if (rangeText.contains('<')) refHigh = nums[0];
          if (rangeText.contains('>')) refLow = nums[0];
        }
      }
    }

    // Pass 1: check if discrete
    for (int i = 0; i < validReports.length; i++) {
      final report = validReports[i];
      final result = report.structuredData!.results.firstWhere(
        (res) => (res.key ?? res.testItem) == testKey,
        orElse: () => TestResult(testItem: '', value: '-'),
      );
      if (result.value != '-' && _parseValue(result.value) == null && DiscreteValueFormatter.parse(result.value) != null) {
        isDiscrete = true;
        break;
      }
    }

    for (int i = 0; i < validReports.length; i++) {
      final report = validReports[i];
      final result = report.structuredData!.results.firstWhere(
        (res) => (res.key ?? res.testItem) == testKey,
        orElse: () => TestResult(testItem: '', value: '-'),
      );
      if (result.value != '-') {
        if (isDiscrete) {
          int? dVal = DiscreteValueFormatter.parse(result.value);
          if (dVal != null) {
            double val = dVal.toDouble();
            spots.add(FlSpot(i.toDouble(), val));
            if (val < minY) minY = val;
            if (val > maxY) maxY = val;
          }
        } else {
          double? val = _parseValue(result.value);
          if (val != null) {
            final srcUnit = (result.unit == null || result.unit!.isEmpty) ? targetUnit : result.unit!;
            if (srcUnit.isNotEmpty && targetUnit.isNotEmpty && srcUnit != targetUnit) {
              final conv = UnitConverter.convert(testKey, val.toString(), srcUnit, targetUnit);
              if (conv.wasConverted) {
                val = double.tryParse(conv.convertedValue) ?? val;
              }
            }

            spots.add(FlSpot(i.toDouble(), val));
            if (val < minY) minY = val;
            if (val > maxY) maxY = val;
          }
        }
      }
    }

    if (spots.isEmpty) return null;

    if (minY == double.infinity) minY = 0;
    if (maxY == double.negativeInfinity) maxY = isDiscrete ? 5 : 10;
    double padding = isDiscrete ? 0.5 : (maxY - minY) * 0.2;
    if (padding == 0) padding = 1.0;
    
    double yInterval = isDiscrete ? 1 : ((maxY + padding) - (minY - padding)) / 4;
    if (yInterval <= 0) yInterval = 1;

    return GestureDetector(
      onTap: () => _showFullScreenChart(testKey, displayName, validReports),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$displayName${targetUnit.isNotEmpty ? ' ($targetUnit)' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Icon(Icons.fullscreen_rounded, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 140,
                child: LineChart(
                  LineChartData(
                    minX: minX - 0.5, maxX: maxX + 0.5,
                    minY: isDiscrete ? -1.5 : minY - padding,
                    maxY: isDiscrete ? 5.5 : maxY + padding,
                    gridData: FlGridData(
                      show: true, drawVerticalLine: false,
                      horizontalInterval: isDiscrete ? 1 : (padding > 0 ? padding : null),
                      getDrawingHorizontalLine: (value) {
                        if (isDiscrete && value == 0) {
                          return FlLine(color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6), strokeWidth: 1.5, dashArray: [4, 4]);
                        }
                        return FlLine(color: Theme.of(context).colorScheme.outline, strokeWidth: 1);
                      },
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true, reservedSize: 32, 
                          interval: (validReports.length > 5) ? (validReports.length / 4).ceilToDouble() : 1,
                          getTitlesWidget: (value, meta) {
                            if (value % 1 != 0) return const SizedBox();
                            int index = value.toInt();
                            if (index >= 0 && index < validReports.length) {
                              final report = validReports[index];
                              final date = _parseDate(report.structuredData?.date, report.uploadTime);
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(DateFormat('MMM d, yy').format(date), style: const TextStyle(fontSize: 10)),
                              );
                            }
                            return const SizedBox();
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true, reservedSize: 40, interval: isDiscrete ? 1 : yInterval,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.max || value == meta.min) return const SizedBox();
                            if (isDiscrete) {
                              int v = value.toInt();
                              if (v < -1 || v > 5) return const SizedBox();
                              String t = '';
                              if (v == -1) t = 'Neg';
                              else if (v == 1) t = 'Tr';
                              else if (v == 5) t = 'Pos';
                              else if (v > 0) t = '${v-1}+';
                              return SideTitleWidget(
                                meta: meta,
                                space: 8,
                                child: Text(t, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 9)),
                              );
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 8,
                              child: Text(value.toStringAsFixed(1), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10)),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (touchedSpot) => AppTheme.qiuBlack,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final index = spot.x.toInt();
                            String dateLabel = '';
                            if (index >= 0 && index < validReports.length) {
                              final report = validReports[index];
                              final date = _parseDate(report.structuredData?.date, report.uploadTime);
                              dateLabel = DateFormat('MMM d, yyyy').format(date);
                            }
                            String valStr;
                            if (isDiscrete) {
                              valStr = DiscreteValueFormatter.format(spot.y.toInt());
                            } else {
                              valStr = spot.y.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
                            }
                            return LineTooltipItem(
                              '$valStr\n$dateLabel',
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: false,
                        isStepLineChart: isDiscrete,
                        color: Theme.of(context).colorScheme.primary,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            bool isAbnormal = false;
                            if (isDiscrete) {
                              isAbnormal = spot.y > 0;
                            } else {
                              isAbnormal = (refLow != null && spot.y < refLow) || (refHigh != null && spot.y > refHigh);
                            }
                            return FlDotCirclePainter(
                              radius: 4, 
                              color: isAbnormal ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary, 
                              strokeWidth: 2, 
                              strokeColor: Theme.of(context).colorScheme.surface,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: !isDiscrete,
                          gradient: LinearGradient(
                            colors: [Theme.of(context).colorScheme.primary.withValues(alpha: 0.3), Theme.of(context).colorScheme.primary.withValues(alpha: 0.0)],
                            begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenChart(String testKey, String displayName, List<MedicalReport> validReports) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreenChartPage(
          testKey: testKey,
          displayName: displayName,
          validReports: validReports,
          parseDate: _parseDate,
          parseValue: _parseValue,
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }

  void _showProfileDescription(String category) {
    final descriptions = {
      'Urine': 'Urine profile analyzes urine color, clarity, chemistry, and microscopic findings to detect urinary tract infections, kidney issues, or diabetes.',
      'CBC': 'Complete Blood Count (CBC) evaluates overall health and detects a wide range of disorders, including anemia, infection, and leukemia, by measuring red blood cells, white blood cells, and platelets.',
      'Platelet Profile': 'Platelet profile measures platelet count and size characteristics to assess blood clotting capability and monitor bone marrow function.',
      'Lipid Profile': 'Lipid profile measures cholesterol and triglyceride levels in the blood to assess risk of cardiovascular disease, heart attacks, or strokes.',
      'Liver Function': 'Liver function tests measure enzyme, protein, and bilirubin levels to assess the health of the liver, gallbladder, and bile ducts.',
      'Kidney Function': 'Kidney function tests check levels of creatinine, urea, and electrolytes in the blood to evaluate how well the kidneys are filtering waste.',
      'Iron Profile': 'Iron profile evaluates iron levels, total iron-binding capacity, and transferrin saturation to diagnose iron deficiency, anemia, or iron overload.',
      'HbA1c': 'HbA1c (Glycated Hemoglobin) measures average blood glucose levels over the past 2-3 months to screen for and monitor diabetes.',
      'Urine ACR': 'Urine Albumin-to-Creatinine Ratio (ACR) screens for kidney damage (early kidney disease) by measuring albumin protein leaking into urine relative to creatinine.',
      'Calcium & Phos': 'Calcium & Phosphorus profile measures essential minerals to assess bone health, parathyroid gland function, and kidney health.',
      'Thyroid Profile': 'Thyroid profile measures hormones (T3, T4, TSH) to evaluate thyroid gland function, helping diagnose hypothyroidism or hyperthyroidism.',
      'Glucose - Fasting': 'Fasting Glucose measures blood sugar levels after an overnight fast to screen for prediabetes or diabetes.',
      'Glucose - PP': 'Postprandial (PP) Glucose measures blood sugar levels 2 hours after a meal to evaluate how your body processes sugar after eating.',
      'Glucose (Diagnopath)': 'Fasting and postprandial blood sugar measurements to monitor glucose control and screen for diabetes.',
      'Other Biomarkers': 'Additional laboratory biomarkers and clinical indicators not classified under standard profiles.',
    };

    final description = descriptions[category] ?? 'No description available for this profile.';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(24, 16, 24, 32 + MediaQuery.of(context).padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      category,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                description,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategorizedGraphs(List<MedicalReport> validReports, Set<String> uniqueTestKeys, Map<String, String> testKeyToName) {
    if (uniqueTestKeys.isEmpty) return const SizedBox();

    List<Widget> categoryWidgets = [];
    Set<String> processedKeys = {};

    for (var category in BiomarkerDictionary.medicalCategories.keys) {
      final categoryKeys = BiomarkerDictionary.medicalCategories[category]!;
      final presentKeys = uniqueTestKeys.where((k) => categoryKeys.contains(k)).toList();
      
      if (presentKeys.isNotEmpty) {
        List<Widget> chartWidgets = [];
        for (var testKey in presentKeys) {
          final chartWidget = _buildMiniChart(testKey, validReports, testKeyToName[testKey] ?? testKey);
          if (chartWidget != null) {
            chartWidgets.add(chartWidget);
            processedKeys.add(testKey);
          }
        }

        if (chartWidgets.isNotEmpty) {
          categoryWidgets.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                  child: Row(
                    children: [
                      Text('🩸 $category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _showProfileDescription(category),
                        child: Icon(
                          Icons.help_outline_rounded,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.none,
                  child: Row(
                    children: chartWidgets.map((w) => Padding(padding: const EdgeInsets.only(right: 16), child: w)).toList(),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        }
      }
    }

    // Other Biomarkers
    final otherKeys = uniqueTestKeys.where((k) => !processedKeys.contains(k)).toList();
    if (otherKeys.isNotEmpty) {
      List<Widget> chartWidgets = [];
      for (var testKey in otherKeys) {
        final chartWidget = _buildMiniChart(testKey, validReports, testKeyToName[testKey] ?? testKey);
        if (chartWidget != null) {
          chartWidgets.add(chartWidget);
        }
      }

      if (chartWidgets.isNotEmpty) {
        categoryWidgets.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                child: Row(
                  children: [
                    Text('🔬 Other Biomarkers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showProfileDescription('Other Biomarkers'),
                      child: Icon(
                        Icons.help_outline_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                child: Row(
                  children: chartWidgets.map((w) => Padding(padding: const EdgeInsets.only(right: 16), child: w)).toList(),
                ),
              ),
            ],
          ),
        );
      }
    }

    if (categoryWidgets.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text('Biomarker Trends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
        ),
        ...categoryWidgets,
      ],
    );
  }

  Widget _buildMultiAttributeHeader() {
    return GestureDetector(
      onTap: () => setState(() => _isMultiAttributeExpanded = !_isMultiAttributeExpanded),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        backgroundColor: _isMultiAttributeExpanded 
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05)
            : Theme.of(context).colorScheme.surface,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.stacked_line_chart_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Comparative Trends', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                  Text(
                    _isMultiAttributeExpanded 
                        ? 'Select profiles below to drill across attributes' 
                        : 'Tap to expand and compare multiple attributes', 
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(
              _isMultiAttributeExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthSummarySection() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShaderMask(
                shaderCallback: (bounds) => AppTheme.primaryGradient(context).createShader(bounds),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'AI Health Summary',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  gradient: AppTheme.accentGradient(context),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'AI ASSISTED',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (_healthSummary != null && !_isLoadingSummary) ...[
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _healthSummary!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            const Text(
                              'Summary copied to clipboard!',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        backgroundColor: AppTheme.successLight,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_all_rounded,
                          size: 14,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isLoadingSummary) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accent),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Analyzing biomarkers & generating summary...',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else if (_summaryError != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppTheme.error),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Failed to generate health summary.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: () async {
                          setState(() {
                            _isLoadingSummary = true;
                            _summaryError = null;
                          });
                          try {
                            final summary = await ApiService.fetchHealthSummary();
                            if (mounted) {
                              setState(() {
                                _healthSummary = summary;
                                _isLoadingSummary = false;
                              });
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() {
                                _summaryError = e.toString();
                                _isLoadingSummary = false;
                              });
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ] else if (_healthSummary != null) ...[
                  MarkdownBody(
                    data: _healthSummary!,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.85),
                      ),
                      strong: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                      listBullet: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _currentIndex = 2;
                        });
                      },
                      borderRadius: BorderRadius.circular(100),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient(context),
                          borderRadius: BorderRadius.circular(100),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 15),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'wanted to know more? Chat with ai',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    'No summary available. Pull to refresh or upload a report.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    if (_reports.isEmpty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics_outlined, size: 64, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          const Text('No Data Available', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Scan a medical report to see your analytics.', style: TextStyle(fontSize: 14)),
        ],
      );
    }

    // Filter reports based on the selected date range
    final filteredReports = _reports.where((r) {
      if (_selectedDateRange == null) return true;
      final date = _parseDate(r.structuredData?.date, r.uploadTime);
      return (date.isAfter(_selectedDateRange!.start) || date.isAtSameMomentAs(_selectedDateRange!.start)) && 
             (date.isBefore(_selectedDateRange!.end) || date.isAtSameMomentAs(_selectedDateRange!.end));
    }).toList();

    // Only use reports that are 'completed' or 'sent' and have structured data results
    final validReports = filteredReports.where((r) => 
        (r.status == 'completed' || r.status == 'sent') && 
        r.structuredData != null && 
        r.structuredData!.results.isNotEmpty
    ).toList()..sort((a, b) => _parseDate(a.structuredData?.date, a.uploadTime).compareTo(_parseDate(b.structuredData?.date, b.uploadTime)));

    // Map of test keys to display names
    final Map<String, String> testKeyToName = {};
    final Set<String> numericTestKeys = {};
    
    for (var report in validReports) {
      for (var result in report.structuredData!.results) {
        final key = result.key ?? result.testItem;
        if (key != null) {
          if (!testKeyToName.containsKey(key)) {
            final entry = BiomarkerDictionary.getEntryByKey(key);
            testKeyToName[key] = entry?.standardName ?? result.testItem;
          }
          if (_parseValue(result.value) != null) {
            numericTestKeys.add(key);
          }
        }
      }
    }

    final Set<String> uniqueTestKeys = testKeyToName.keys.toSet();

    final Set<String> nonNumericKeys = {
      'urine_colour', 'appearance', 'proteins', 'glucose', 'bilirubin',
      'ketones', 'blood', 'urobilinogen', 'nitrites', 'casts', 'crystals', 'others'
    };

    final Set<String> multiAttributeKeys = uniqueTestKeys.where((k) => !nonNumericKeys.contains(k)).toSet();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Health Summary Section at the top
          _buildHealthSummarySection(),
          
          if (_selectedDateRange != null) _buildFilterActiveIndicator(),
          
          if (validReports.isEmpty) ...[
            const SizedBox(height: 40),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.date_range_rounded, size: 48, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2)),
                  const SizedBox(height: 16),
                  const Text('No Data in this Range', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  const Text('Try selecting a wider date range.', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => setState(() => _selectedDateRange = null),
                    icon: const Icon(Icons.filter_list_off_rounded),
                    label: const Text('Clear Date Filter'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ] else ...[
            // Multi-Attribute Comparison Section
            _buildMultiAttributeHeader(),
            if (_isMultiAttributeExpanded) ...[
              _buildAttributeSelector(multiAttributeKeys, testKeyToName),
              const SizedBox(height: 12),
              _buildMultiAttributeChart(validReports, testKeyToName),
            ],
            const SizedBox(height: 40),
            
            _buildCategorizedGraphs(validReports, uniqueTestKeys, testKeyToName),
            const SizedBox(height: 32),
            _buildRecentResultsTable(validReports, uniqueTestKeys, testKeyToName),
            const SizedBox(height: 100), // padding for bottom nav
          ],
        ],
      ),
    );
  }

  Widget _buildMultiAttributeChart(List<MedicalReport> validReports, Map<String, String> testKeyToName) {
    if (_selectedMultiAttributes.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(48),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.add_chart_rounded, size: 48, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)),
              const SizedBox(height: 16),
              Text('Select multiple metrics above to compare their trends in one view.', 
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    List<LineChartBarData> lines = [];
    double minX = 0;
    double maxX = (validReports.length - 1).toDouble();
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    int colorIndex = 0;
    for (final testKey in _selectedMultiAttributes) {
      final List<FlSpot> spots = [];
      for (int i = 0; i < validReports.length; i++) {
        final report = validReports[i];
        final result = report.structuredData!.results.firstWhere(
          (res) => (res.key ?? res.testItem) == testKey,
          orElse: () => TestResult(testItem: testKey, value: '-'),
        );
        if (result.value != '-') {
          final val = _parseValue(result.value);
          if (val != null) {
            spots.add(FlSpot(i.toDouble(), val));
            if (val < minY) minY = val;
            if (val > maxY) maxY = val;
          }
        }
      }

      if (spots.isNotEmpty) {
        final color = _lineColors[colorIndex % _lineColors.length];
        lines.add(LineChartBarData(
          spots: spots,
          isCurved: false,
          color: color,
          barWidth: 3.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
              radius: 4, color: color, strokeWidth: 2, strokeColor: Theme.of(context).colorScheme.surface,
            ),
          ),
          belowBarData: BarAreaData(show: false),
        ));
        colorIndex++;
      }
    }

    if (lines.isEmpty) return const SizedBox();

    double padding = (maxY - minY) * 0.2;
    if (padding <= 0) padding = 1.0;

    return GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.stacked_line_chart_rounded, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text('Comparative Trends', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                const Spacer(),
                GestureDetector(
                  onTap: () => _showMultiFullScreenChart(validReports, testKeyToName, lines, minX, maxX, minY, maxY, padding),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                    child: Icon(Icons.fullscreen_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 280,
              child: LineChart(
                LineChartData(
                  minX: minX, maxX: maxX,
                  minY: minY - padding, maxY: maxY + padding,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(color: Theme.of(context).colorScheme.outline, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 32,
                        interval: (validReports.length > 5) ? (validReports.length / 4).ceilToDouble() : 1,
                        getTitlesWidget: (value, meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < validReports.length) {
                            final report = validReports[index];
                            final date = _parseDate(report.structuredData?.date, report.uploadTime);
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(DateFormat('MMM d').format(date), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 48,
                        getTitlesWidget: (value, meta) {
                          return SideTitleWidget(
                            meta: meta,
                            space: 8,
                            child: Text(value.toStringAsFixed(1), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.w500)),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: lines,
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (touchedSpot) => AppTheme.qiuBlack,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final testKey = _selectedMultiAttributes.elementAt(spot.barIndex);
                          final report = validReports[spot.x.toInt()];
                          final date = _parseDate(report.structuredData?.date, report.uploadTime);
                          final dateStr = DateFormat('MMM d, yyyy').format(date);
                          final valStr = spot.y.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');

                          final result = report.structuredData?.results.firstWhere(
                            (res) => (res.key ?? res.testItem) == testKey,
                            orElse: () => TestResult(testItem: testKey, value: '-'),
                          );
                          final String unitStr = (result != null && result.unit != null && result.unit!.isNotEmpty)
                              ? result.unit!
                              : (BiomarkerDictionary.getEntryByKey(testKey)?.unit ?? '');
                          final displayUnit = unitStr.isNotEmpty ? ' $unitStr' : '';

                          // Add date to the first line of the tooltip
                          String text = (spot.barIndex == 0)
                              ? '$dateStr\n${testKeyToName[testKey]}: $valStr$displayUnit'
                              : '${testKeyToName[testKey]}: $valStr$displayUnit';

                          return LineTooltipItem(
                            text,
                            TextStyle(color: _lineColors[spot.barIndex % _lineColors.length], fontWeight: FontWeight.w800, fontSize: 12),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Legend
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: List.generate(_selectedMultiAttributes.length, (index) {
                final testKey = _selectedMultiAttributes.elementAt(index);
                final color = _lineColors[index % _lineColors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(testKeyToName[testKey] ?? testKey, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8))),
                  ],
                );
              }),
            ),
          ],
        ),
      );
  }

  void _showMultiFullScreenChart(List<MedicalReport> validReports, Map<String, String> testKeyToName, List<LineChartBarData> lines, double minX, double maxX, double minY, double maxY, double padding) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) {
          // Dynamically adapt label counts based on the actual screen width to prevent overlap
          final screenWidth = MediaQuery.of(context).size.width;
          final maxLabels = (screenWidth / 95).floor().clamp(2, 8);
          final bottomInterval = (validReports.length / maxLabels).ceilToDouble();

          return FadeTransition(
            opacity: animation,
            child: Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.98),
              body: SafeArea(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                              child: Icon(Icons.close_rounded, size: 20, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Comparative Trends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                                Text('${_selectedMultiAttributes.length} Attributes Overlay', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Large Chart
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 36, 16),
                        child: LineChart(
                          LineChartData(
                            minX: minX, maxX: maxX,
                            minY: minY - padding, maxY: maxY + padding,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: true,
                              getDrawingHorizontalLine: (value) => FlLine(color: Theme.of(context).colorScheme.outline, strokeWidth: 0.8),
                              getDrawingVerticalLine: (value) => FlLine(color: Theme.of(context).colorScheme.outline, strokeWidth: 0.5),
                            ),
                            titlesData: FlTitlesData(
                              show: true,
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true, reservedSize: 40,
                                  interval: bottomInterval > 0 ? bottomInterval : 1,
                                  getTitlesWidget: (value, meta) {
                                    int index = value.toInt();
                                    if (index >= 0 && index < validReports.length) {
                                      final report = validReports[index];
                                      final date = _parseDate(report.structuredData?.date, report.uploadTime);
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 10.0),
                                        child: Text(DateFormat('MMM d, yy').format(date), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                                      );
                                    }
                                    return const SizedBox();
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true, reservedSize: 52,
                                  getTitlesWidget: (value, meta) {
                                    return SideTitleWidget(
                                      meta: meta,
                                      space: 8,
                                      child: Text(value.toStringAsFixed(1), style: const TextStyle(fontSize: 11)),
                                    );
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: lines,
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipColor: (touchedSpot) => AppTheme.qiuBlack,
                                fitInsideHorizontally: true,
                                fitInsideVertically: true,
                                getTooltipItems: (touchedSpots) {
                                  return touchedSpots.map((spot) {
                                    final testKey = _selectedMultiAttributes.elementAt(spot.barIndex);
                                    final report = validReports[spot.x.toInt()];
                                    final date = _parseDate(report.structuredData?.date, report.uploadTime);
                                    final dateStr = DateFormat('MMM d, yyyy').format(date);
                                    final valStr = spot.y.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');

                                    final result = report.structuredData?.results.firstWhere(
                                      (res) => (res.key ?? res.testItem) == testKey,
                                      orElse: () => TestResult(testItem: testKey, value: '-'),
                                    );
                                    final String unitStr = (result != null && result.unit != null && result.unit!.isNotEmpty)
                                        ? result.unit!
                                        : (BiomarkerDictionary.getEntryByKey(testKey)?.unit ?? '');
                                    final displayUnit = unitStr.isNotEmpty ? ' $unitStr' : '';

                                    // Add date to the first line of the tooltip
                                    String text = (spot.barIndex == 0)
                                        ? '$dateStr\n${testKeyToName[testKey]}: $valStr$displayUnit'
                                        : '${testKeyToName[testKey]}: $valStr$displayUnit';

                                    return LineTooltipItem(
                                      text,
                                      TextStyle(color: _lineColors[spot.barIndex % _lineColors.length], fontWeight: FontWeight.w700, fontSize: 13),
                                    );
                                  }).toList();
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Legend
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 20,
                          runSpacing: 12,
                          children: List.generate(_selectedMultiAttributes.length, (index) {
                            final testKey = _selectedMultiAttributes.elementAt(index);
                            final color = _lineColors[index % _lineColors.length];
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Text(testKeyToName[testKey] ?? testKey, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAttributeSelector(Set<String> uniqueTestKeys, Map<String, String> testKeyToName) {
    List<Widget> profileWidgets = [];

    for (var entry in BiomarkerDictionary.medicalCategories.entries) {
      final category = entry.key;
      final categoryKeys = entry.value;
      final availableKeys = uniqueTestKeys.where((k) => categoryKeys.contains(k)).toList();

      if (availableKeys.isNotEmpty) {
        int selectedInCategory = availableKeys.where((k) => _selectedMultiAttributes.contains(k)).length;
        
        profileWidgets.add(
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: MenuAnchor(
              builder: (context, controller, child) {
                return OutlinedButton(
                  onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    side: BorderSide(
                      color: selectedInCategory > 0 
                          ? Theme.of(context).colorScheme.primary 
                          : Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
                      width: selectedInCategory > 0 ? 1.5 : 1,
                    ),
                    backgroundColor: selectedInCategory > 0 
                        ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05) 
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(category, 
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13, 
                            fontWeight: selectedInCategory > 0 ? FontWeight.w700 : FontWeight.w500,
                            color: selectedInCategory > 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (selectedInCategory > 0) ...[
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                          child: Text(selectedInCategory.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Icon(Icons.arrow_drop_down, size: 18, color: selectedInCategory > 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
                    ],
                  ),
                );
              },
              menuChildren: availableKeys.map((testKey) {
                final isSelected = _selectedMultiAttributes.contains(testKey);
                final displayName = testKeyToName[testKey] ?? testKey;
                return MenuItemButton(
                  onPressed: () {
                    setState(() {
                      if (isSelected) {
                        _selectedMultiAttributes.remove(testKey);
                      } else {
                        _selectedMultiAttributes.add(testKey);
                      }
                    });
                  },
                  leadingIcon: Icon(
                    isSelected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                    color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  child: Text(displayName, style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                  )),
                );
              }).toList(),
            ),
          ),
        );
      }
    }

    // "Other" category for keys not in predefined categories
    final categorizedKeys = BiomarkerDictionary.medicalCategories.values.expand((e) => e).toSet();
    final otherKeys = uniqueTestKeys.where((k) => !categorizedKeys.contains(k)).toList();
    if (otherKeys.isNotEmpty) {
      int selectedInOther = otherKeys.where((k) => _selectedMultiAttributes.contains(k)).length;
      profileWidgets.add(
        Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: MenuAnchor(
            builder: (context, controller, child) {
              return OutlinedButton(
                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  side: BorderSide(
                    color: selectedInOther > 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
                    width: selectedInOther > 0 ? 1.5 : 1,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(child: Text('Other Metrics', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                    const SizedBox(width: 6),
                    if (selectedInOther > 0) ...[
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                        child: Text(selectedInOther.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 4),
                    ],
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
              );
            },
            menuChildren: otherKeys.map((testKey) {
              final isSelected = _selectedMultiAttributes.contains(testKey);
              final displayName = testKeyToName[testKey] ?? testKey;
              return MenuItemButton(
                onPressed: () {
                  setState(() {
                    if (isSelected) {
                      _selectedMultiAttributes.remove(testKey);
                    } else {
                      _selectedMultiAttributes.add(testKey);
                    }
                  });
                },
                leadingIcon: Icon(isSelected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: isSelected ? Theme.of(context).colorScheme.primary : null, size: 20),
                child: Text(displayName, style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400)),
              );
            }).toList(),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Wrap(
          children: profileWidgets,
        ),
        if (_selectedMultiAttributes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton.icon(
              onPressed: () => setState(() => _selectedMultiAttributes.clear()),
              icon: const Icon(Icons.clear_all_rounded, size: 16),
              label: const Text('Clear All', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error, padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
            ),
          ),
      ],
      );
  }

  Widget _buildFilterActiveIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
        child: Row(
          children: [
            Icon(Icons.filter_list_alt, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Filtering: ${DateFormat('MMM d, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM d, yyyy').format(_selectedDateRange!.end)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _selectedDateRange = null),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2), shape: BoxShape.circle),
                child: Icon(Icons.close_rounded, size: 14, color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentResultsTable(List<MedicalReport> validReports, Set<String> uniqueTestKeys, Map<String, String> testKeyToName) {
    final List<DataColumn> columns = [
      DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface))),
    ];

    final List<String> orderedKeys = [];

    // Group keys by category for ordering
    for (var entry in BiomarkerDictionary.medicalCategories.entries) {
      final categoryKeys = entry.value;
      final availableKeys = uniqueTestKeys.where((k) => categoryKeys.contains(k)).toList()..sort((a, b) => (testKeyToName[a] ?? a).compareTo(testKeyToName[b] ?? b));
      orderedKeys.addAll(availableKeys);
    }

    // Other metrics
    final categorizedKeys = BiomarkerDictionary.medicalCategories.values.expand((e) => e).toSet();
    final otherKeys = uniqueTestKeys.where((k) => !categorizedKeys.contains(k)).toList()..sort((a, b) => (testKeyToName[a] ?? a).compareTo(testKeyToName[b] ?? b));
    orderedKeys.addAll(otherKeys);

    // Build columns
    for (var k in orderedKeys) {
      columns.add(DataColumn(
        label: Text(testKeyToName[k] ?? k, style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
      ));
    }

    final List<DataRow> rows = [];
    
    // Sort reports newest first for the table view
    final sortedReports = List<MedicalReport>.from(validReports)..sort((a, b) => 
      _parseDate(b.structuredData?.date, b.uploadTime).compareTo(_parseDate(a.structuredData?.date, a.uploadTime))
    );

    for (var report in sortedReports) {
      final date = _parseDate(report.structuredData?.date, report.uploadTime);
      final dateStr = DateFormat('MMM d, yyyy').format(date);
      
      final List<DataCell> cells = [
        DataCell(Text(dateStr, style: const TextStyle(fontWeight: FontWeight.w600))),
      ];

      for (var k in orderedKeys) {
        final result = report.structuredData!.results.firstWhere(
          (res) => (res.key ?? res.testItem) == k,
          orElse: () => TestResult(testItem: k, value: '-'),
        );
        final valueText = result.value == '-' ? '-' : '${result.value} ${result.unit ?? ''}'.trim();
        cells.add(
          DataCell(
            Text(valueText, style: TextStyle(
              color: result.value == '-' ? Theme.of(context).colorScheme.onSurfaceVariant : Theme.of(context).colorScheme.onSurface,
              fontWeight: result.value == '-' ? FontWeight.w400 : FontWeight.w500,
            )),
          )
        );
      }
      
      rows.add(DataRow(cells: cells));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text('Biomarker Analytics Table', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
        ),
        const SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Theme.of(context).colorScheme.outline),
              child: DataTable(
                showCheckboxColumn: false,
                headingRowColor: WidgetStateProperty.all(Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)),
                columnSpacing: 24,
                horizontalMargin: 16,
                dividerThickness: 1,
                dataRowMinHeight: 48,
                dataRowMaxHeight: 48,
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavBar() {
    return LiquidBottomNavBar(
      currentIndex: _currentIndex,
      onSelect: (index) => setState(() => _currentIndex = index),
      items: [
        LiquidNavItem(
          key: _navKeys[0],
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard_rounded,
          label: 'Dashboard',
        ),
        LiquidNavItem(
          key: _navKeys[1],
          icon: Icons.document_scanner_outlined,
          activeIcon: Icons.document_scanner_rounded,
          label: 'Scan',
        ),
        LiquidNavItem(
          key: _navKeys[2],
          icon: Icons.auto_awesome_outlined,
          activeIcon: Icons.auto_awesome_rounded,
          label: 'AI Chat',
          isAccentAction: true,
        ),
        LiquidNavItem(
          key: _navKeys[3],
          icon: Icons.history_outlined,
          activeIcon: Icons.history_rounded,
          label: 'Reports',
        ),
        LiquidNavItem(
          key: _navKeys[4],
          icon: Icons.settings_outlined,
          activeIcon: Icons.settings_rounded,
          label: 'Settings',
        ),
      ],
    );
  }

  // ─── TOUR METHODS ──────────────────────────────────────────────────────────

  void _startTour() {
    setState(() {
      _showTour = true;
      _tourStep = 0;
      _currentIndex = 1; // Start at Scan tab (first step of tour)
    });
  }

  List<_TourStepConfig> _getTourStepConfig() {
    return [
      _TourStepConfig(
        tabIndex: 1,
        title: '1. Scan & Clean Up',
        description: 'Take a picture of your health report or upload it from your phone. Our app automatically cleans up the image to make it easy to read:',
        bullets: [
          'Photo Tips: Keep the paper flat, straight, and under bright light.',
          'Remove Shadows: Dark patches or uneven lighting are automatically cleared.',
          'Smart Trim: Cut out blank spaces between rows to focus on the numbers.',
          'Combine Pages: Multi-page reports are saved together as one record.',
        ],
        visualWidget: const ScanVisualWidget(),
        iconColor: Colors.blue,
        icon: Icons.document_scanner_rounded,
      ),
      _TourStepConfig(
        tabIndex: 3,
        title: '2. Check, Fix & Deduplicate',
        description: 'Keep your report history neat, clean, and fully accurate by correcting data and blocking repeats:',
        bullets: [
          'Verify Results: Double-check clinical values and standard 24-hour time before saving.',
          'Quick Correction: Simply tap any recognized field to type the correct name or value.',
          'Block Duplicates: Automatically ignores duplicates based on identical lab numbers or test dates.',
        ],
        visualWidget: const VerifyVisualWidget(),
        iconColor: Colors.teal,
        icon: Icons.fact_check_rounded,
      ),
      _TourStepConfig(
        tabIndex: 0,
        title: '3. AI Health Summary',
        description: 'Get a simple, easy-to-read summary of your test results at the top of your screen:',
        bullets: [
          'Simple Insights: Tells you if any of your health numbers look high or low.',
          'Connecting the Dots: Shows how different test results might relate to one another.',
          'Ask Questions: Tap the chat link next to the summary to ask the AI assistant about your results.',
        ],
        visualWidget: const SummaryVisualWidget(),
        iconColor: Colors.amber.shade600,
        icon: Icons.auto_awesome_rounded,
      ),
      _TourStepConfig(
        tabIndex: 0,
        title: '4. Track Your Progress',
        description: 'Watch how your health changes over time using interactive graphs:',
        bullets: [
          'Compare Numbers: Show different markers (like good and bad cholesterol) on the same chart.',
          'Filter Dates: Choose specific dates to see how you were doing then.',
          'Easy Categories: Your health markers are sorted into simple groups (like Heart, Liver, Kidney, and blood tests).',
        ],
        visualWidget: const TrendsVisualWidget(),
        iconColor: Colors.purple,
        icon: Icons.trending_up_rounded,
      ),
      _TourStepConfig(
        tabIndex: 0,
        title: '5. Filter Date Ranges',
        description: 'Narrow down the medical reports shown on your dashboard using date filters:',
        bullets: [
          'Choose Ranges: Tap the calendar icon to select quick date spans (e.g. Last 6 Months) or a custom duration.',
          'Dynamic Charts: All summaries, biomarker grids, and trend charts instantly adjust to show data for the selected range.',
        ],
        visualWidget: const FilterRefreshVisualWidget(),
        iconColor: Colors.blueGrey,
        icon: Icons.date_range_rounded,
        targetKey: _dateFilterKey,
      ),
      _TourStepConfig(
        tabIndex: 0,
        title: '6. Synchronize & Refresh',
        description: 'Pull the latest processed medical reports into your dashboard view:',
        bullets: [
          'Refresh Data: Tap the refresh icon at the top to instantly reload all records from the server.',
          'Pull-to-Refresh: You can also drag down on any empty space on the dashboard to trigger a quick refresh.',
        ],
        visualWidget: const FilterRefreshVisualWidget(),
        iconColor: Colors.blueGrey,
        icon: Icons.refresh_rounded,
        targetKey: _refreshKey,
      ),
      _TourStepConfig(
        tabIndex: 2,
        title: '7. Chat with AI Assistant',
        description: 'Talk to a private helper that explains complicated medical terms in plain language:',
        bullets: [
          'Personal Health Context: The AI looks at all your uploaded reports to understand your history.',
          'Practical Tips: Ask for wellness ideas, food suggestions, or help understanding your trends.',
          'Start Chatting: Ask things like "What is good cholesterol?" or "Explain my kidney test results."',
        ],
        visualWidget: const ChatVisualWidget(),
        iconColor: Colors.pink,
        icon: Icons.psychology_rounded,
      ),
      _TourStepConfig(
        tabIndex: 4,
        title: '8. Settings & Customization',
        description: 'Personalize your clinical units, manage your account, and access helpful guides:',
        bullets: [
          'Metric or Imperial: Easily swap between standard measurement systems (e.g. mmol/L vs mg/dL).',
          'App User Guide: Run this visual dashboard walk-through tour again at any time.',
          'Security: Safely manage your profile details or log out of your session.',
        ],
        visualWidget: const SettingsVisualWidget(),
        iconColor: Colors.blueGrey,
        icon: Icons.settings_rounded,
      ),
    ];
  }

  Widget _buildTourOverlay() {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;
    final bottomPadding = mediaQuery.padding.bottom;

    final configs = _getTourStepConfig();
    if (_tourStep < 0 || _tourStep >= configs.length) {
      return const SizedBox.shrink();
    }

    final currentConfig = configs[_tourStep];
    final highlightedTab = currentConfig.tabIndex;

    // Mathematical horizontal column midpoint coordinates as reliable fallback
    final colWidth = (width - 24.0) / 5;
    double centerX = 12.0 + (highlightedTab + 0.5) * colWidth;
    double centerY = height - bottomPadding - 32.0;
    double radius = highlightedTab == 2 ? 42.0 : 38.0;

    // Retrieve live coordinates from the widget's render box for absolute pixel perfection
    final key = currentConfig.targetKey ?? _navKeys[highlightedTab];
    final keyContext = key.currentContext;
    if (keyContext != null) {
      final renderBox = keyContext.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.hasSize) {
        final position = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        centerX = position.dx + size.width / 2;
        centerY = position.dy + size.height / 2;
        
        // Custom radius calculation if targeting a specific smaller widget
        if (currentConfig.targetKey != null) {
          radius = (size.width > size.height ? size.width : size.height) / 2 + 8.0;
        } else if (highlightedTab == 2) {
          radius = 42.0;
        } else {
          radius = 38.0;
        }
      }
    }

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () {},
              behavior: HitTestBehavior.opaque,
              child: CustomPaint(
                painter: TourSpotlightPainter(
                  center: Offset(centerX, centerY),
                  radius: radius,
                ),
              ),
            ),
          ),
          _buildTourCard(currentConfig, configs, centerY),
        ],
      ),
    );
  }

  Widget _buildTourCard(_TourStepConfig config, List<_TourStepConfig> configs, double spotlightCenterY) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;

    // Position card dynamically depending on if spotlight is at top or bottom half of screen
    final double cardBottom = spotlightCenterY < screenHeight / 2
        ? 80.0 // Position at bottom if spotlight is at top
        : screenHeight - spotlightCenterY + 45.0; // Position above spotlight if spotlight is at bottom

    return Positioned(
      bottom: cardBottom,
      left: 16,
      right: 16,
      child: FadeInUp(
        duration: const Duration(milliseconds: 350),
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.colorScheme.outline.withOpacity(0.25)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        theme.colorScheme.surface.withOpacity(0.92),
                        theme.colorScheme.surfaceContainerHighest.withOpacity(0.96),
                      ]
                    : [
                        theme.colorScheme.surface.withOpacity(0.96),
                        theme.colorScheme.surfaceContainerHighest.withOpacity(0.98),
                      ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'MedScan Guide',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_tourStep + 1} / ${configs.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          height: 130,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: config.iconColor.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: config.iconColor.withOpacity(0.12),
                              width: 1,
                            ),
                          ),
                          child: Center(child: config.visualWidget),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: config.iconColor.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              config.icon,
                              size: 18,
                              color: config.iconColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              config.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        config.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.85),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...config.bullets.map((bullet) {
                        final parts = bullet.split(':');
                        final hasTitle = parts.length > 1;
                        final bulletTitle = hasTitle ? parts[0] : '';
                        final bulletBody = hasTitle ? parts.sublist(1).join(':') : bullet;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 5.0, right: 6.0),
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: config.iconColor.withOpacity(0.7),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurfaceVariant.withOpacity(0.85),
                                      height: 1.35,
                                      fontFamily: 'Helvetica Neue',
                                    ),
                                    children: [
                                      if (hasTitle)
                                        TextSpan(
                                          text: '$bulletTitle: ',
                                          style: const TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                      TextSpan(text: bulletBody),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_tourStep > 0)
                        TextButton(
                          onPressed: () => _prevTourStep(configs),
                          child: Text(
                            'Back',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        )
                      else
                        TextButton(
                          onPressed: _completeTour,
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      Row(
                        children: List.generate(
                          configs.length,
                          (index) => _buildTourDot(index),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _nextTourStep(configs),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          _tourStep == configs.length - 1 ? 'Got it!' : 'Next',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTourDot(int index) {
    final theme = Theme.of(context);
    final isActive = _tourStep == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      height: 5,
      width: isActive ? 12 : 5,
      decoration: BoxDecoration(
        color: isActive
            ? theme.colorScheme.primary
            : theme.colorScheme.primary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  void _nextTourStep(List<_TourStepConfig> configs) {
    if (_tourStep < configs.length - 1) {
      setState(() {
        _tourStep++;
        _currentIndex = configs[_tourStep].tabIndex;
      });
    } else {
      _completeTour();
    }
  }

  void _prevTourStep(List<_TourStepConfig> configs) {
    if (_tourStep > 0) {
      setState(() {
        _tourStep--;
        _currentIndex = configs[_tourStep].tabIndex;
      });
    }
  }

  Future<void> _completeTour() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_user_guide_v1', true);
    setState(() {
      _showTour = false;
      _tourStep = 0;
      _currentIndex = 0; // Go back to Dashboard after finishing the tour
    });
  }
}

class _FilterBottomSheetContent extends StatefulWidget {
  final DateTimeRange? initialRange;
  final Function(DateTimeRange?) onApply;
  final VoidCallback onOpenCalendar;

  const _FilterBottomSheetContent({
    required this.initialRange,
    required this.onApply,
    required this.onOpenCalendar,
  });

  @override
  State<_FilterBottomSheetContent> createState() => _FilterBottomSheetContentState();
}

class _FilterBottomSheetContentState extends State<_FilterBottomSheetContent> {
  late TextEditingController _startCtrl;
  late TextEditingController _endCtrl;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _startFocus = FocusNode();
  final FocusNode _endFocus = FocusNode();
  final GlobalKey _applyButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _startCtrl = TextEditingController(text: widget.initialRange != null ? DateFormat('dd / MM / yyyy').format(widget.initialRange!.start) : '');
    _endCtrl = TextEditingController(text: widget.initialRange != null ? DateFormat('dd / MM / yyyy').format(widget.initialRange!.end) : '');
    
    _startFocus.addListener(_onFocusChange);
    _endFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_startFocus.hasFocus || _endFocus.hasFocus) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted && _applyButtonKey.currentContext != null) {
          Scrollable.ensureVisible(
            _applyButtonKey.currentContext!,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            alignment: 1.0, // Scroll until the bottom of the button is visible
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    _scrollController.dispose();
    _startFocus.dispose();
    _endFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    // Push the entire sheet above the keyboard, and cap at 90% screen height
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -5)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle (fixed, not scrollable)
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Text('Filter Reports', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                    const Spacer(),
                    if (widget.initialRange != null)
                      TextButton.icon(
                        onPressed: () {
                          widget.onApply(null);
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Clear'),
                        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Scrollable content
              Flexible(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).padding.bottom +
                        (MediaQuery.of(context).viewInsets.bottom > 0 ? 90 : 16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRangeOption(Icons.today_rounded, 'Last 7 Days', () {
                        final end = DateTime.now();
                        final start = end.subtract(const Duration(days: 7));
                        widget.onApply(DateTimeRange(start: start, end: end));
                        Navigator.pop(context);
                      }),
                      _buildRangeOption(Icons.calendar_view_month_rounded, 'Last 30 Days', () {
                        final end = DateTime.now();
                        final start = end.subtract(const Duration(days: 30));
                        widget.onApply(DateTimeRange(start: start, end: end));
                        Navigator.pop(context);
                      }),
                      _buildRangeOption(Icons.history_rounded, 'Last 6 Months', () {
                        final end = DateTime.now();
                        final start = DateTime(end.year, end.month - 6, end.day);
                        widget.onApply(DateTimeRange(start: start, end: end));
                        Navigator.pop(context);
                      }),
                      _buildRangeOption(Icons.event_note_rounded, 'This Year', () {
                        final now = DateTime.now();
                        final start = DateTime(now.year, 1, 1);
                        widget.onApply(DateTimeRange(start: start, end: now));
                        Navigator.pop(context);
                      }),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: Divider(),
                      ),
                      _buildRangeOption(Icons.date_range_rounded, 'Custom Calendar...', widget.onOpenCalendar, isCustom: true),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: Divider(),
                      ),
                      // Manual Entry Section
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Manual Entry', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary, letterSpacing: 0.5)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(child: _buildManualDateField(_startCtrl, 'Start Date', _startFocus)),
                                const SizedBox(width: 16),
                                Expanded(child: _buildManualDateField(_endCtrl, 'End Date', _endFocus)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                key: _applyButtonKey,
                                onPressed: () {
                                  final start = DateParser.parse(_startCtrl.text);
                                  final end = DateParser.parse(_endCtrl.text);
                                  if (start != null && end != null) {
                                    widget.onApply(DateTimeRange(start: start, end: end));
                                    Navigator.pop(context);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Invalid date format. Use DD / MM / YYYY')),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 0,
                                ),
                                child: const Text('Apply Manual Range', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManualDateField(TextEditingController controller, String label, FocusNode focusNode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          scrollPadding: const EdgeInsets.only(bottom: 90.0),
          keyboardType: TextInputType.number,
          inputFormatters: [DateInputFormatter()],
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'DD / MM / YYYY',
            hintStyle: TextStyle(color: Theme.of(context).colorScheme.outline, fontWeight: FontWeight.w400),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            isDense: true,
          ),
        ),
      ],
    );
  }

  Widget _buildRangeOption(IconData icon, String title, VoidCallback onTap, {bool isCustom = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isCustom ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1) : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: isCustom ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      title: Text(title, style: TextStyle(fontWeight: isCustom ? FontWeight.w700 : FontWeight.w600, fontSize: 15, color: isCustom ? Theme.of(context).colorScheme.primary : null)),
      trailing: Icon(Icons.chevron_right_rounded, size: 20, color: Theme.of(context).colorScheme.outline),
      onTap: onTap,
    );
  }
}

// ─── Full Screen Chart with Unit Switching ──────────────────────────────────

class _FullScreenChartPage extends StatefulWidget {
  final String testKey;
  final String displayName;
  final List<MedicalReport> validReports;
  final DateTime Function(String?, String) parseDate;
  final double? Function(String) parseValue;

  const _FullScreenChartPage({
    required this.testKey,
    required this.displayName,
    required this.validReports,
    required this.parseDate,
    required this.parseValue,
  });

  @override
  State<_FullScreenChartPage> createState() => _FullScreenChartPageState();
}

class _FullScreenChartPageState extends State<_FullScreenChartPage> {
  late BiomarkerEntry? _entry;
  late List<String> _availableUnits;
  late String _selectedUnit;
  late String _defaultUnit;
  bool _sortNewestFirst = true;

  @override
  void initState() {
    super.initState();
    _entry = BiomarkerDictionary.getEntryByKey(widget.testKey);
    _defaultUnit = _entry?.unit ?? '';
    _availableUnits = _entry != null && _entry!.allowedUnits.isNotEmpty
        ? List<String>.from(_entry!.allowedUnits)
        : [_defaultUnit];
    if (_availableUnits.isEmpty || (_availableUnits.length == 1 && _availableUnits.first.isEmpty)) {
      _availableUnits = [''];
    }
    _selectedUnit = _defaultUnit;
  }

  double? _convertValue(double original, String? sourceUnit) {
    final src = (sourceUnit == null || sourceUnit.isEmpty) ? _defaultUnit : sourceUnit;
    if (src.isEmpty || src == _selectedUnit) return original;
    
    final result = UnitConverter.convert(
      widget.testKey,
      original.toString(),
      src,
      _selectedUnit,
    );
    if (result.wasConverted) {
      return double.tryParse(result.convertedValue);
    }
    return original;
  }

  /// Parse reference range numbers from the dictionary entry
  (double?, double?) _parseRefRange() {
    if (_entry == null) return (null, null);
    final gender = _determineGender(widget.validReports);
    final range = _selectedUnit == _defaultUnit
        ? BiomarkerDictionary.getGenderSpecificRange(_entry!.referenceRange, gender)
        : BiomarkerDictionary.getGenderSpecificRange(_entry!.referenceRangeSI, gender);
    if (range == null || range.isEmpty || range == 'N/A') return (null, null);

    final nums = RegExp(r'[\d]+\.?[\d]*').allMatches(range).map((m) => double.tryParse(m.group(0)!)).whereType<double>().toList();
    if (nums.length >= 2) {
      return (nums[0], nums[1]);
    }
    // Single value with < or >
    if (nums.length == 1) {
      if (range.contains('<')) return (null, nums[0]);
      if (range.contains('>')) return (nums[0], null);
    }
    return (null, null);
  }

  String _getRefRangeText() {
    if (_entry == null) return '';
    final gender = _determineGender(widget.validReports);
    if (_selectedUnit == _defaultUnit) {
      return BiomarkerDictionary.getGenderSpecificRange(_entry!.referenceRange, gender) ?? '';
    }
    return BiomarkerDictionary.getGenderSpecificRange(_entry!.referenceRangeSI, gender) ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Build spots with current unit
    List<_ChartDataPoint> dataPoints = [];
    bool isDiscrete = false;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    // Check if discrete
    for (int i = 0; i < widget.validReports.length; i++) {
      final report = widget.validReports[i];
      final result = report.structuredData!.results.firstWhere(
        (res) => (res.key ?? res.testItem) == widget.testKey,
        orElse: () => TestResult(testItem: '', value: '-'),
      );
      if (result.value != '-' && widget.parseValue(result.value) == null && DiscreteValueFormatter.parse(result.value) != null) {
        isDiscrete = true;
        break;
      }
    }

    for (int i = 0; i < widget.validReports.length; i++) {
      final report = widget.validReports[i];
      final result = report.structuredData!.results.firstWhere(
        (res) => (res.key ?? res.testItem) == widget.testKey,
        orElse: () => TestResult(testItem: '', value: '-'),
      );
      if (result.value != '-') {
        if (isDiscrete) {
          int? dVal = DiscreteValueFormatter.parse(result.value);
          if (dVal != null) {
            double val = dVal.toDouble();
            final date = widget.parseDate(report.structuredData?.date, report.uploadTime);
            dataPoints.add(_ChartDataPoint(date, val, i.toDouble(), isDiscrete: true));
            if (val < minY) minY = val;
            if (val > maxY) maxY = val;
          }
        } else {
          final rawVal = widget.parseValue(result.value);
          if (rawVal != null) {
            final val = _convertValue(rawVal, result.unit) ?? rawVal;
            final date = widget.parseDate(report.structuredData?.date, report.uploadTime);
            dataPoints.add(_ChartDataPoint(date, val, i.toDouble(), isDiscrete: false));
            
            if (val < minY) minY = val;
            if (val > maxY) maxY = val;
          }
        }
      }
    }

    final spots = dataPoints.map((dp) => FlSpot(dp.index, dp.value)).toList();

    if (minY == double.infinity) minY = 0;
    if (maxY == double.negativeInfinity) maxY = isDiscrete ? 5 : 10;
    double padding = isDiscrete ? 0.5 : (maxY - minY) * 0.25;
    if (padding == 0) padding = 1.0;
    
    double yInterval = isDiscrete ? 1 : ((maxY + padding) - (minY - padding)) / 5;
    if (yInterval <= 0) yInterval = 1;

    final (refLow, refHigh) = _parseRefRange();

    // Adjust chart bounds to include reference range
    double chartMinY = isDiscrete ? -1.5 : minY - padding;
    double chartMaxY = isDiscrete ? 5.5 : maxY + padding;
    if (!isDiscrete) {
      if (refLow != null && refLow < chartMinY) chartMinY = refLow - padding * 0.5;
      if (refHigh != null && refHigh > chartMaxY) chartMaxY = refHigh + padding * 0.5;
    }
    final screenWidth = MediaQuery.of(context).size.width;
    final maxLabels = (screenWidth / 95).floor().clamp(2, 8);
    final bottomInterval = (widget.validReports.length / maxLabels).ceilToDouble();
    final refText = _getRefRangeText();
    final unitLabel = _selectedUnit.isNotEmpty ? ' ($_selectedUnit)' : '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.close_rounded, size: 20, color: cs.onSurface.withValues(alpha: 0.7)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.displayName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cs.onSurface)),
                              Text('Trend Analysis$unitLabel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: cs.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        if (_availableUnits.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedUnit,
                                isDense: true,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.primary),
                                icon: Icon(Icons.swap_horiz_rounded, size: 16, color: cs.primary),
                                items: _availableUnits.map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u.isEmpty ? 'Default' : u),
                                )).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _selectedUnit = v);
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Reference range info
                  if (refText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 16, color: cs.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Ref: $refText',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.primary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Chart
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 36, 16),
                    child: SizedBox(
                      height: 320,
                      child: spots.isEmpty
                          ? Center(child: Text('No numeric data available', style: TextStyle(color: cs.onSurfaceVariant)))
                          : LineChart(
                              LineChartData(
                                minX: -0.5,
                                maxX: (widget.validReports.length - 1).toDouble().clamp(1, double.infinity) + 0.5,
                                minY: chartMinY,
                                maxY: chartMaxY,
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: true,
                                  horizontalInterval: isDiscrete ? 1 : (padding > 0 ? padding : null),
                                  getDrawingHorizontalLine: (value) {
                                    if (isDiscrete && value == 0) {
                                      return FlLine(color: cs.onSurfaceVariant.withValues(alpha: 0.6), strokeWidth: 1.5, dashArray: [4, 4]);
                                    }
                                    return FlLine(color: cs.outline, strokeWidth: 0.8);
                                  },
                                  getDrawingVerticalLine: (value) => FlLine(color: cs.outline, strokeWidth: 0.5),
                                ),
                                titlesData: FlTitlesData(
                                  show: true,
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true, reservedSize: 40,
                                      interval: bottomInterval > 0 ? bottomInterval : 1,
                                      getTitlesWidget: (value, meta) {
                                        if (value % 1 != 0) return const SizedBox();
                                        int index = value.toInt();
                                        if (index >= 0 && index < widget.validReports.length) {
                                          final report = widget.validReports[index];
                                          final date = widget.parseDate(report.structuredData?.date, report.uploadTime);
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 10.0),
                                            child: Text(DateFormat('MMM d, yy').format(date), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                                          );
                                        }
                                        return const SizedBox();
                                      },
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true, reservedSize: 52, interval: isDiscrete ? 1 : yInterval,
                                      getTitlesWidget: (value, meta) {
                                        if (value == meta.max || value == meta.min) return const SizedBox();
                                        if (isDiscrete) {
                                          int v = value.toInt();
                                          if (v < -1 || v > 5) return const SizedBox();
                                          String t = '';
                                          if (v == -1) t = 'Neg';
                                          else if (v == 1) t = 'Tr';
                                          else if (v == 5) t = 'Pos';
                                          else if (v > 0) t = '${v-1}+';
                                          return SideTitleWidget(
                                            meta: meta,
                                            space: 8,
                                            child: Text(t, style: const TextStyle(fontSize: 11)),
                                          );
                                        }
                                        return SideTitleWidget(
                                          meta: meta,
                                          space: 8,
                                          child: Text(value.toStringAsFixed(1), style: const TextStyle(fontSize: 11)),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                // Reference range band
                                rangeAnnotations: (refLow != null || refHigh != null)
                                    ? RangeAnnotations(
                                        horizontalRangeAnnotations: [
                                          if (refLow != null && refHigh != null)
                                            HorizontalRangeAnnotation(
                                              y1: refLow,
                                              y2: refHigh,
                                              color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                                            ),
                                        ],
                                      )
                                    : RangeAnnotations(),
                                extraLinesData: ExtraLinesData(
                                  horizontalLines: [
                                    if (refLow != null)
                                      HorizontalLine(
                                        y: refLow,
                                        color: const Color(0xFF4CAF50).withValues(alpha: 0.5),
                                        strokeWidth: 1.5,
                                        dashArray: [6, 4],
                                        label: HorizontalLineLabel(
                                          show: true,
                                          alignment: Alignment.topLeft,
                                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: const Color(0xFF4CAF50).withValues(alpha: 0.8)),
                                          labelResolver: (_) => 'Low: ${refLow.toStringAsFixed(1)}',
                                        ),
                                      ),
                                    if (refHigh != null)
                                      HorizontalLine(
                                        y: refHigh,
                                        color: const Color(0xFF4CAF50).withValues(alpha: 0.5),
                                        strokeWidth: 1.5,
                                        dashArray: [6, 4],
                                        label: HorizontalLineLabel(
                                          show: true,
                                          alignment: Alignment.bottomLeft,
                                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: const Color(0xFF4CAF50).withValues(alpha: 0.8)),
                                          labelResolver: (_) => 'High: ${refHigh.toStringAsFixed(1)}',
                                        ),
                                      ),
                                  ],
                                ),
                                lineTouchData: LineTouchData(
                                  touchTooltipData: LineTouchTooltipData(
                                    getTooltipColor: (touchedSpot) => AppTheme.qiuBlack,
                                    fitInsideHorizontally: true,
                                    fitInsideVertically: true,
                                    getTooltipItems: (touchedSpots) {
                                      return touchedSpots.map((spot) {
                                        final index = spot.x.toInt();
                                        String dateLabel = '';
                                        if (index >= 0 && index < widget.validReports.length) {
                                          final report = widget.validReports[index];
                                          final date = widget.parseDate(report.structuredData?.date, report.uploadTime);
                                          dateLabel = DateFormat('MMM d, yyyy').format(date);
                                        }
                                        String valStr;
                                        if (isDiscrete) {
                                          valStr = DiscreteValueFormatter.format(spot.y.toInt());
                                        } else {
                                          valStr = spot.y.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
                                        }
                                        final unitSuffix = _selectedUnit.isNotEmpty && !isDiscrete ? ' $_selectedUnit' : '';
                                        return LineTooltipItem(
                                          '$valStr$unitSuffix\n$dateLabel',
                                          const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                        );
                                      }).toList();
                                    },
                                  ),
                                ),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: spots,
                                    isCurved: false,
                                    isStepLineChart: isDiscrete,
                                    color: cs.primary,
                                    barWidth: 3.5,
                                    isStrokeCapRound: true,
                                    dotData: FlDotData(
                                      show: true,
                                      getDotPainter: (spot, percent, barData, index) {
                                        bool isAbnormal = false;
                                        if (isDiscrete) {
                                          isAbnormal = spot.y > 0;
                                        } else {
                                          isAbnormal = (refLow != null && spot.y < refLow) || (refHigh != null && spot.y > refHigh);
                                        }
                                        return FlDotCirclePainter(
                                          radius: 6, 
                                          color: isAbnormal ? cs.error : cs.primary, 
                                          strokeWidth: 3, 
                                          strokeColor: cs.surface,
                                        );
                                      },
                                    ),
                                    belowBarData: BarAreaData(
                                      show: !isDiscrete,
                                      gradient: LinearGradient(
                                        colors: [cs.primary.withValues(alpha: 0.25), cs.primary.withValues(alpha: 0.0)],
                                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),

                  // Stats bar
                  if (dataPoints.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            if (!isDiscrete) ...[
                              _stat('Min', minY.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), ''), cs),
                              Container(width: 1, height: 30, color: cs.outline),
                              _stat('Max', maxY.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), ''), cs),
                              Container(width: 1, height: 30, color: cs.outline),
                            ],
                            _stat('Points', dataPoints.length.toString(), cs),
                          ],
                        ),
                      ),
                    ),
                  
                  if (dataPoints.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Data Points', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.onSurface)),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _sortNewestFirst = !_sortNewestFirst;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _sortNewestFirst ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                    size: 14,
                                    color: cs.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _sortNewestFirst ? 'Newest First' : 'Oldest First',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.primary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Data Points List
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final dp = _sortNewestFirst 
                        ? dataPoints[dataPoints.length - 1 - index]
                        : dataPoints[index];
                    
                    String valStr = '';
                    bool isAbnormal = false;
                    
                    if (dp.isDiscrete) {
                      valStr = DiscreteValueFormatter.format(dp.value.toInt());
                      isAbnormal = dp.value > 0; // Trace, 1+, Positive etc are typically abnormal
                    } else {
                      valStr = dp.value.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
                      isAbnormal = (refLow != null && dp.value < refLow) || (refHigh != null && dp.value > refHigh);
                    }
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isAbnormal ? cs.error.withValues(alpha: 0.3) : cs.outline.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isAbnormal ? cs.error.withValues(alpha: 0.1) : cs.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isAbnormal ? Icons.warning_amber_rounded : Icons.calendar_today_rounded, 
                              size: 16, 
                              color: isAbnormal ? cs.error : cs.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(DateFormat('MMM d, yyyy').format(dp.date), style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                                if (isAbnormal)
                                  Text(dp.isDiscrete ? 'Abnormal result detected' : 'Out of reference range', style: TextStyle(fontSize: 11, color: cs.error))
                              ],
                            ),
                          ),
                          Text(
                            valStr,
                            style: TextStyle(
                              fontSize: 16, 
                              fontWeight: FontWeight.w800, 
                              color: isAbnormal ? cs.error : cs.onSurface,
                            ),
                          ),
                          if (_selectedUnit.isNotEmpty && !dp.isDiscrete) ...[
                            const SizedBox(width: 4),
                            Text(_selectedUnit, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          ],
                        ],
                      ),
                    );
                  },
                  childCount: dataPoints.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, ColorScheme cs) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cs.primary)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ChartDataPoint {
  final DateTime date;
  final double value;
  final double index;
  final bool isDiscrete;
  _ChartDataPoint(this.date, this.value, this.index, {this.isDiscrete = false});
}

String? _determineGender(List<MedicalReport> reports) {
  for (final r in reports) {
    final g = r.structuredData?.gender;
    if (g != null && g.trim().isNotEmpty) {
      return g.trim();
    }
  }
  return null;
}

// ─── TOUR OVERLAY HELPER AND WIDGETS ────────────────────────────────────────

class _TourStepConfig {
  final int tabIndex;
  final String title;
  final String description;
  final List<String> bullets;
  final Widget visualWidget;
  final Color iconColor;
  final IconData icon;
  final GlobalKey? targetKey;

  _TourStepConfig({
    required this.tabIndex,
    required this.title,
    required this.description,
    required this.bullets,
    required this.visualWidget,
    required this.iconColor,
    required this.icon,
    this.targetKey,
  });
}

class TourSpotlightPainter extends CustomPainter {
  final Offset center;
  final double radius;

  TourSpotlightPainter({required this.center, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    final backgroundPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final holePath = Path()..addOval(Rect.fromCircle(center: center, radius: radius));

    final finalPath = Path.combine(PathOperation.difference, backgroundPath, holePath);
    canvas.drawPath(finalPath, paint);

    final borderPaint = Paint()
      ..color = Colors.amber.shade400
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant TourSpotlightPainter oldDelegate) {
    return oldDelegate.center != center || oldDelegate.radius != radius;
  }
}
