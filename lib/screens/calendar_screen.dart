import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart'; 
import '../core/constants/app_theme.dart';
import '../models.dart';
import '../data/mock_repository.dart';
import '../data/persistence_service.dart'; 
import '../core/constants/status_colors.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/shimmer_skeleton.dart'; // NEW
import 'platform_detail_screen.dart'; 

class CalendarScreen extends StatefulWidget {
  final Account? account;
  const CalendarScreen({super.key, this.account});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  Account? _account; // Will be loaded from persistence or parameter
  
  // Filters
  final Map<PlatformType, bool> _platformFilters = {
    PlatformType.youtube: true,
    PlatformType.instagram: true,
    PlatformType.x: true,
    PlatformType.linkedin: true,
  };

  @override
  void initState() {
    super.initState();
    _account = widget.account;
    if (_account == null) {
      _loadAccountFromPersistence();
    }
  }
  
  Future<void> _loadAccountFromPersistence() async {
    final savedId = await PersistenceService.loadSelectedAccount();
    if (savedId != null && mounted) {
      // Get the account from the stream once it has data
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
  Widget build(BuildContext context) {
    // Guard: Check for null account first
    if (_account == null) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Calendar'), backgroundColor: Colors.transparent, elevation: 0),
        body: Container(
          decoration: AppTheme.backgroundGradient,
          child: const Center(child: CircularProgressIndicator()), // Loading while account loads
        ),
      );
    }
    
    final account = _account!; // Safe to use now
    
    return Scaffold(
      extendBodyBehindAppBar: true, 
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('${account.name} Calendar'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
         decoration: AppTheme.backgroundGradient,
         child: SafeArea(
           child: StreamBuilder<List<ContentItem>>(
             stream: MockRepository.contentStream,
             builder: (context, snapshot) {
               if (!snapshot.hasData) {
                 return Column(
                   children: [
                      // Filter Skeleton
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(children: List.generate(4, (i) => const Padding(padding: EdgeInsets.only(right: 8), child: ShimmerSkeleton(width: 80, height: 32, borderRadius: 16))))
                      ),
                      const SizedBox(height: 8),
                      // Calendar Skeleton
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: ShimmerSkeleton(height: 380, width: double.infinity, borderRadius: 24)),
                      const SizedBox(height: 16),
                      // List Skeleton
                      Expanded(child: ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: 3, itemBuilder: (_,__) => const Padding(padding: EdgeInsets.only(bottom: 8), child: ListItemSkeleton()))),
                   ],
                 );
               }
               
               // Filter content for this account that has a date
               final allContent = snapshot.data!
                   .where((c) => c.accountId == account.id && c.scheduledDate != null)
                   .toList();
               
               return Column(
                 children: [
                   _buildFilters(),
                   const SizedBox(height: 8),
                   _buildCalendar(allContent),
                   const SizedBox(height: 16),
                   Expanded(child: _buildEventList(allContent)),
                 ],
               );
             }
           ),
         ),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: PlatformType.values.map((type) {
           final isSelected = _platformFilters[type] ?? true;
           final color = StatusColors.getPlatformColor(type);
           return Padding(
             padding: const EdgeInsets.only(right: 8.0),
             child: FilterChip(
               label: Text(type.name.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
               selected: isSelected,
               onSelected: (bool value) {
                 setState(() {
                   _platformFilters[type] = value;
                 });
               },
               backgroundColor: Colors.white.withOpacity(0.05),
               selectedColor: color.withOpacity(0.2),
               checkmarkColor: color,
               labelStyle: TextStyle(color: isSelected ? color : Colors.white54),
               shape: RoundedRectangleBorder(
                 borderRadius: BorderRadius.circular(20),
                 side: BorderSide(color: isSelected ? color.withOpacity(0.5) : Colors.transparent),
               ),
             ),
           );
        }).toList(),
      ),
    );
  }

  Widget _buildCalendar(List<ContentItem> allContent) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: AppTheme.glassDecoration,
      padding: const EdgeInsets.only(bottom: 8),
      child: TableCalendar<ContentItem>(
        firstDay: DateTime.utc(2023, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        
        // --- EVENT LOADING ---
        eventLoader: (day) {
          return allContent.where((item) {
             // Check correct day
             final isSameDate = isSameDay(item.scheduledDate, day);
             // Check filter
             final isPlatformEnabled = _platformFilters[item.platform] ?? true;
             return isSameDate && isPlatformEnabled;
          }).toList();
        },

        // --- STYLES ---
        calendarStyle: const CalendarStyle(
           outsideDaysVisible: false,
           defaultTextStyle: TextStyle(color: Colors.white),
           weekendTextStyle: TextStyle(color: Colors.white70),
           todayDecoration: BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
           selectedDecoration: BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle), // Primary
           markerSize: 6,
        ),
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
          rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
        ),

        // --- BUILDERS ---
        calendarBuilders: CalendarBuilders(
           markerBuilder: (context, day, events) {
             if (events.isEmpty) return null;
             return Row(
               mainAxisAlignment: MainAxisAlignment.center,
               children: events.take(4).map((event) {
                 return Container(
                   width: 5,
                   height: 5,
                   margin: const EdgeInsets.symmetric(horizontal: 1.0),
                   decoration: BoxDecoration(
                     color: StatusColors.getPlatformColor(event.platform),
                     shape: BoxShape.circle,
                   ),
                 );
               }).toList(),
             );
           },
        ),
        
        // --- HANDLERS ---
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
        },
        onFormatChanged: (format) {
          setState(() {
            _calendarFormat = format;
          });
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
      ),
    );
  }

  Widget _buildEventList(List<ContentItem> allContent) {
     if (_selectedDay == null) {
       return Center(child: Text("Select a day to view content", style: GoogleFonts.inter(color: Colors.white30)));
     }
     
     final events = allContent.where((item) {
         final isSameDate = isSameDay(item.scheduledDate, _selectedDay);
         final isPlatformEnabled = _platformFilters[item.platform] ?? true;
         return isSameDate && isPlatformEnabled;
     }).toList();
     
     if (events.isEmpty) {
       return EmptyStateWidget(
         icon: Icons.calendar_today_outlined,
         message: "Nothing scheduled",
         subMessage: "Content with due dates will appear here.\nTap a day to see events.",
       );
     }
     
     return ListView.builder(
       padding: const EdgeInsets.symmetric(horizontal: 16),
       itemCount: events.length,
       itemBuilder: (context, index) {
         final item = events[index];
         final statusColor = StatusColors.getTextColor(item.status);
         
         return Container(
           margin: const EdgeInsets.only(bottom: 8),
           decoration: BoxDecoration(
             color: Colors.white.withOpacity(0.05),
             borderRadius: BorderRadius.circular(10),
             border: Border(left: BorderSide(color: StatusColors.getPlatformColor(item.platform), width: 3)),
           ),
           child: ListTile(
             contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
             title: Text(item.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
             subtitle: Row(
               children: [
                 Icon(StatusColors.getIcon(item.status), size: 12, color: statusColor),
                 const SizedBox(width: 4),
                 Text(item.status.name.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                 const SizedBox(width: 8),
                 Text(DateFormat('h:mm a').format(item.scheduledDate!), style: const TextStyle(color: Colors.white38, fontSize: 10)),
               ],
             ),
             trailing: const Icon(Icons.chevron_right, color: Colors.white24, size: 16),
             onTap: () {
                // Navigate to detail
                // We need a dummy platform object to pass to the detail screen?
                // Or better, just open a generic edit dialog.
                // For now, let's use PlatformDetailScreen which filters by this one item?
                // Actually, PlatformDetailScreen takes a Platform object.
                // We can construct a temporary one.
                final tempPlatform = Platform(
                  id: "${widget.account!.id}_${item.platform.name}", 
                  accountId: widget.account!.id, 
                  type: item.platform, 
                  statusCounts: {}
                );
                
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => PlatformDetailScreen(
                    account: widget.account, 
                    platform: tempPlatform,
                  )
                ));
             },
           ),
         );
       },
     );
  }
}
