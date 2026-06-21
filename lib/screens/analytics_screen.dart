import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/mock_repository.dart';
import '../data/persistence_service.dart'; // NEW
import '../models.dart';
import '../services/analytics_service.dart';
import '../core/constants/app_theme.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/shimmer_skeleton.dart';

class AnalyticsScreen extends StatefulWidget {
  final Account? account;

  const AnalyticsScreen({super.key, this.account});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Account? _account; // Will be loaded from persistence or parameter

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _account = widget.account;
    if (_account == null) {
      _loadAccountFromPersistence();
    }
  }
  
  Future<void> _loadAccountFromPersistence() async {
    final savedId = await PersistenceService.loadSelectedAccount();
    if (savedId != null && mounted) {
      MockRepository.accountsStream.first.then((accounts) {
        if (mounted) {
          final found = accounts.firstWhere((a) => a.id == savedId, orElse: () => accounts.first);
          setState(() {
            _account = found;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Guard: Check for null account first
    if (_account == null) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text("Analytics"), backgroundColor: Colors.transparent, elevation: 0),
        body: Container(
          decoration: AppTheme.backgroundGradient,
          child: const Center(child: CircularProgressIndicator()), // Loading while account loads
        ),
      );
    }
    
    final account = _account!; // Safe to use now
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Analytics"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: "System (Funnel)", icon: Icon(LucideIcons.filter)),
            Tab(text: "Habits (Consistency)", icon: Icon(LucideIcons.calendarCheck)),
          ],
        ),
      ),
      body: Container(
        decoration: AppTheme.backgroundGradient,
        child: SafeArea(
          child: StreamBuilder<List<ContentItem>>(
            stream: MockRepository.contentStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                 return Padding(
                   padding: const EdgeInsets.all(16.0),
                   child: Column(
                     children: [
                       Row(children: const [
                         Expanded(child: ShimmerSkeleton(height: 100)),
                         SizedBox(width: 12),
                         Expanded(child: ShimmerSkeleton(height: 100)), 
                       ]),
                       const SizedBox(height: 32),
                       const Align(alignment: Alignment.centerLeft, child: ShimmerSkeleton(width: 150, height: 24)),
                       const SizedBox(height: 24),
                       const Expanded(child: ShimmerSkeleton(width: double.infinity)),
                     ],
                   ),
                 );
              }
              
              final allItems = snapshot.data!.where((i) => i.accountId == account.id).toList();
              
              if (allItems.isEmpty) {
                return EmptyStateWidget(
                  svgAsset: 'assets/icons/empty_analytics.svg', 
                  message: "No data to analyze yet",
                  subMessage: "Start creating content to see your metrics!",
                );
              }

              return TabBarView(
                controller: _tabController,
                children: [
                   _buildSystemTab(allItems),
                   _buildHabitsTab(allItems),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // --- SYSTEM TAB ---

  Widget _buildSystemTab(List<ContentItem> items) {
    final funnelData = AnalyticsService.getFunnelData(items);
    final conversionRate = AnalyticsService.getConversionRate(items);
    
    // Calculate max for normalization
    final maxValue = funnelData.values.fold(0, (prev, element) => element > prev ? element : prev).toDouble();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // KPI Cards
          Row(
            children: [
               Expanded(child: _buildKpiCard("Total Ideas", "${items.length}", LucideIcons.lightbulb, Colors.orangeAccent)),
               const SizedBox(width: 12),
               Expanded(child: _buildKpiCard("Conversion", "${conversionRate.toStringAsFixed(1)}%", LucideIcons.trendingUp, Colors.greenAccent)),
            ],
          ),
          const SizedBox(height: 32),
          
          const Text("Content Funnel", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const Text("Where is your content getting stuck?", style: TextStyle(fontSize: 14, color: Colors.white54)),
          const SizedBox(height: 24),
          
          Expanded(
            child: BarChart(
               BarChartData(
                 alignment: BarChartAlignment.spaceAround,
                 maxY: maxValue * 1.2, // Add some headroom
                 barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          rod.toY.toInt().toString(),
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                 ),
                 titlesData: FlTitlesData(
                   show: true,
                   bottomTitles: AxisTitles(
                     sideTitles: SideTitles(
                       showTitles: true,
                       getTitlesWidget: (value, meta) {
                          const titles = ['Planning', 'Production', 'Live'];
                          if (value.toInt() >= 0 && value.toInt() < titles.length) {
                             return Padding(
                               padding: const EdgeInsets.only(top: 8),
                               child: Text(titles[value.toInt()], style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                             );
                          }
                          return const Text("");
                       },
                       reservedSize: 30,
                     ),
                   ),
                   leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                   topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                   rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                 ),
                 gridData: const FlGridData(show: false),
                 borderData: FlBorderData(show: false),
                 barGroups: [
                   _buildFunnelBar(0, funnelData['Planning']!, Colors.blueGrey),
                   _buildFunnelBar(1, funnelData['Production']!, Colors.amber),
                   _buildFunnelBar(2, funnelData['Live']!, Colors.green),
                 ],
               ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildFunnelBar(int x, int y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y.toDouble(),
          color: color,
          width: 40,
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)),
          backDrawRodData: BackgroundBarChartRodData(
             show: true,
             toY: y.toDouble() == 0 ? 10 : null, // Show distinct empty state if needed, mostly redundant with maxValue logic
             color: Colors.white10,
          ), 
        ),
      ],
    );
  }

  Widget _buildKpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(icon, color: color, size: 20),
           const SizedBox(height: 8),
           Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
           Text(label, style: const TextStyle(fontSize: 12, color: Colors.white54)),
        ],
      ),
    );
  }

  // --- HABITS TAB ---

  Widget _buildHabitsTab(List<ContentItem> items) {
    final weeklyData = AnalyticsService.getConsistencyData(items);
    final maxCount = weeklyData.fold(0, (prev, e) => e.count > prev ? e.count : prev);
    final streak = AnalyticsService.getStreak(items);
    
    // Target Line
    const double target = 3.0;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
               Expanded(child: _buildKpiCard("This Week", "${weeklyData.last.count}", LucideIcons.calendar, Colors.purpleAccent)),
               const SizedBox(width: 12),
               Expanded(child: _buildKpiCard("Streak", "${streak}w 🔥", LucideIcons.flame, Colors.orangeAccent)),
               const SizedBox(width: 12),
               Expanded(child: _buildKpiCard("Goal", "3/wk", LucideIcons.target, Colors.redAccent)),
            ],
          ),
          const SizedBox(height: 32),
          
          const Text("Consistency Score", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const Text("Are you hitting your weekly targets?", style: TextStyle(fontSize: 14, color: Colors.white54)),
          const SizedBox(height: 24),
          
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceEvenly,
                maxY: (maxCount > target ? maxCount : target) + 2,
                barTouchData: BarTouchData(
                   touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          rod.toY.toInt().toString(),
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      }
                   ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < weeklyData.length) {
                           // Show only every 2nd or 3rd label if too crowded?
                           // For last 12 weeks, maybe show every 2nd
                           if (value.toInt() % 2 == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(weeklyData[value.toInt()].weekLabel, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                              );
                           }
                        }
                        return const Text("");
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                   horizontalLines: [
                     HorizontalLine(
                       y: target,
                       color: Colors.redAccent.withOpacity(0.5),
                       strokeWidth: 2,
                       dashArray: [5, 5],
                       label: HorizontalLineLabel(show: true, labelResolver: (line) => "GOAL", style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold), alignment: Alignment.topRight),
                     ),
                   ],
                ),
                barGroups: weeklyData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  final isTargetMet = data.count >= target;
                  
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: data.count.toDouble(),
                        color: isTargetMet ? Colors.greenAccent : Colors.white24,
                        width: 12,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
