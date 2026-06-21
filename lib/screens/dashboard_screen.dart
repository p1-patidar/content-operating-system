import 'package:flutter/material.dart'; // REQUIRED
import 'package:go_router/go_router.dart'; // NEW
import 'package:lucide_icons/lucide_icons.dart'; // NEW
import '../services/csv_export_service.dart';
import '../services/gemini_service.dart';
import '../core/constants/app_theme.dart';
import '../data/mock_repository.dart';
import '../data/persistence_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../widgets/platform_list_row.dart'; // UPDATED
import '../widgets/consistent_field.dart'; // NEW
import '../widgets/quick_add_sheet.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../widgets/glass_dialog.dart';
import '../widgets/gradient_snackbar.dart';
import '../widgets/shimmer_skeleton.dart'; // NEW
import '../core/constants/status_colors.dart'; // NEW
import '../core/utils/platform_utils.dart'; // Mobile containment
import 'platform_detail_screen.dart'; // For actionable status strip
import 'calendar_screen.dart'; // NEW
import 'analytics_screen.dart'; // NEW
import 'settings_screen.dart'; // NEW

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Account _selectedAccount = MockRepository.allAccounts.first;
  String? _pendingSavedAccountId;

  @override
  void initState() {
    super.initState();
    _loadSavedAccount();
  }

  Future<void> _loadSavedAccount() async {
    final savedId = await PersistenceService.loadSelectedAccount();
    if (savedId != null) {
      if (mounted) {
        setState(() {
          _pendingSavedAccountId = savedId;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Stream Accounts First
    return StreamBuilder<List<Account>>(
      stream: MockRepository.accountsStream,
      builder: (context, accountSnapshot) {


        if (!accountSnapshot.hasData) {
           print("DASHBOARD: No data yet.");
           return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        print("DASHBOARD: Got data! ${accountSnapshot.data!.length} accounts.");
        final accounts = accountSnapshot.data!;
        
        // Ensure selected account is valid
        if (accounts.isNotEmpty) {
           // A. If we have a pending ID waiting to be restored, try to find it
           if (_pendingSavedAccountId != null) {
              final restored = accounts.firstWhere(
                (a) => a.id == _pendingSavedAccountId, 
                orElse: () => accounts.first // Fallback if ID not found
              );
              
              if (restored.id == _pendingSavedAccountId) {
                // Found it! Apply immediately.
                _selectedAccount = restored; // Valid in build scope since we'll rebuild if needed, but better to just use this local reference?
                // Actually, we must clear _pending so we don't keep forcing it.
                // We shouldn't setState here. We just use 'restored' for this frame, 
                // but we also need to update the persistent state _selectedAccount for future frames.
                
                // Hack/Pattern: Update the state variable synchronously for this frame, but clear pending.
                // Since this is a build method, side effects are generally discouraged, but for state restoration it's acceptable if limited.
                
                // Let's use a cleaner approach:
                // If _selectedAccount.id != _pendingSavedAccountId, update it.
                if (_selectedAccount.id != _pendingSavedAccountId) {
                   _selectedAccount = restored;
                }
                
                // Clear pending only after we successfully used it. 
                // We'll use a post-frame callback to clear it to avoid build-cycle issues if we wanted to setState, 
                // but here we are just mutating the local state object used for rendering.
                
                // To be safe and clean:
                // We will nullify _pendingSavedAccountId via a microtask if we found it, 
                // but simpler: if _selectedAccount IS the pending one, we are good.
              }
              
              // Only clear pending if we've actually matched it or determined it's invalid
              // For now, simpler logic:
              WidgetsBinding.instance.addPostFrameCallback((_) {
                 if (_pendingSavedAccountId != null) {
                   setState(() {
                     _pendingSavedAccountId = null; // Clear it so user can switch accounts freely after load
                   });
                 }
              });
           }
           
           // B. Fallback validation: If current selected is invalid (not in list), reset to first
           if (!accounts.any((a) => a.id == _selectedAccount.id)) {
             _selectedAccount = accounts.first; 
           }
        }
        
        // 2. Stream Content Second
        return StreamBuilder<List<ContentItem>>(
          stream: MockRepository.contentStream,
          builder: (context, contentSnapshot) {
            // ... (Rest of logic is same, but using 'accounts' list instead of MockRepository.allAccounts)
            
            // Calculate Counts Dynamically
            // 1. Get base platforms for selected account
            final basePlatforms = accounts
                .expand((acc) => acc.enabledPlatforms.map((type) => Platform(
                   id: '${acc.id}_${type.name}',
                   accountId: acc.id,
                   type: type,
                   statusCounts: {},
                )))
                .where((p) => p.accountId == _selectedAccount.id && _selectedAccount.enabledPlatforms.contains(p.type))
                .toList();

            // 2. If we have data, populate counts
            final List<Platform> hydratedPlatforms = [];
            
            if (contentSnapshot.hasError) {
               print("DASHBOARD: Content stream error: ${contentSnapshot.error}");
               // Show error in UI instead of spinner
               hydratedPlatforms.addAll(basePlatforms);
            } else if (contentSnapshot.hasData) {
              final allContent = contentSnapshot.data!;
              print("DASHBOARD: Got content! ${allContent.length} items.");
              
              for (var p in basePlatforms) {

                // Filter content for this platform
                final platformContent = allContent.where((c) => c.accountId == _selectedAccount.id && c.platform == p.type);
                
                // Calculate counts
                final Map<ContentStatus, int> counts = {};
                for (var status in ContentStatus.values) {
                   counts[status] = platformContent.where((c) => c.status == status).length;
                }
                
                // Create new Platform object with data
                hydratedPlatforms.add(Platform(
                  id: p.id,
                  accountId: p.accountId,
                  type: p.type,
                  statusCounts: counts,
                ));
              }
            } else {
               hydratedPlatforms.addAll(basePlatforms);
            }

            return Scaffold(
              extendBodyBehindAppBar: true, 
              backgroundColor: Colors.transparent, // Allow gradient to show


// ... inside build ...

              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                title: const Text("Dashboard"),
                actions: [
                  IconButton(
                    tooltip: "Export Account Data (CSV)",
                    onPressed: () {
                         // Filter content for this account
                         final accountContent = contentSnapshot.data!
                            .where((c) => c.accountId == _selectedAccount.id)
                            .toList();
                         
                         // Generate & Download
                         final csvService = CsvExportService();
                         final csvData = csvService.generateCsv(accountContent);
                         csvService.downloadCsv(csvData, "${_selectedAccount.name}_export_${DateTime.now().toIso8601String()}.csv");
                         
                         ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Exported ${accountContent.length} items to CSV!", icon: LucideIcons.fileSpreadsheet));
                    },
                    icon: CircleAvatar(
                      backgroundColor: Colors.white.withOpacity(0.1),
                      radius: 16,
                      child: const Icon(Icons.download, size: 18, color: Colors.greenAccent),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: "Settings",
                    onPressed: () {
                      context.push('/settings');
                    },
                    icon: CircleAvatar(
                      backgroundColor: Colors.white.withOpacity(0.1),
                      radius: 16,
                      child: const Icon(LucideIcons.settings, size: 18, color: Colors.white),
                    ),
                  )
                ],
              ),

      body: Container(
                decoration: AppTheme.backgroundGradient,
                child: SafeArea(
                  child: Column(
                    children: [
                      _buildAccountSelector(accounts),
                      // Daily Focus Banner & Weekly Goal
                      _buildDailyFocusBanner(contentSnapshot.data ?? []),
                      _buildWeeklyGoal(contentSnapshot.data ?? []),

                      _buildStatusStrip(hydratedPlatforms), 
                      Expanded(
                        child: contentSnapshot.hasError 
                            ? Center(child: Text("Error loading content: ${contentSnapshot.error}", style: const TextStyle(color: Colors.red)))
                            : !contentSnapshot.hasData 
                                ? _buildLoadingSkeletons()
                                : AnimationLimiter(
                                child: ListView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  itemCount: hydratedPlatforms.length,
                                  itemBuilder: (context, index) {
                                    final platform = hydratedPlatforms[index];
                                    return AnimationConfiguration.staggeredList(
                                      position: index,
                                      duration: const Duration(milliseconds: 500),
                                      child: SlideAnimation(
                                        verticalOffset: 50.0,
                                        child: FadeInAnimation(
                                          child: PlatformListRow(
                                            platform: platform,
                                            onTap: () {
                                              final navKey = 'Platform→${platform.displayName}';
                                              PlatformUtils.logNavigationStart(navKey);
                                              context.push(
                                                '/platform',
                                                extra: {'account': _selectedAccount, 'platform': platform},
                                              );
                                              Future.microtask(() => PlatformUtils.logNavigationEnd(navKey));
                                            },
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              floatingActionButton: FloatingActionButton(
                backgroundColor: Theme.of(context).primaryColor,
                tooltip: 'Quick Add Content',
                onPressed: () async {
                  await showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: const Color(0xFF1E1E1E), // Will need to update this too later
                    builder: (context) => ScaffoldMessenger(
                      child: Scaffold(
                        backgroundColor: Colors.transparent,
                        body: QuickAddSheet(preSelectedAccount: _selectedAccount),
                      ),
                    ),
                  );
                },
                child: const Icon(Icons.add, color: Colors.white),
              ),
            );
          }
        );
      }
    );
  }

  Widget _buildAccountSelector(List<Account> accounts) {
    return InkWell(
      onTap: () => _showAccountSwitcher(accounts),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Text(
                    _selectedAccount.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_note, color: Colors.white54, size: 20),
              tooltip: "Edit Profile Context",
              onPressed: () {
                final descriptionController = TextEditingController(text: _selectedAccount.description);
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Profile Context"),
                    content: SizedBox(
                      width: 400,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "Add detailed context about this profile (Brand Voice, Audience, Niche). This helps AI generate better content.",
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                          const SizedBox(height: 16),
                          ConsistentField(
                            label: "Profile Context",
                            controller: descriptionController,
                            maxLines: 8,
                            style: const TextStyle(fontFamily: 'Courier', fontSize: 13, color: EditorColors.primaryText),
                            hintText: "e.g. 'We are a fitness brand for busy moms. Tone is encouraging and practical...'",
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text("Save Context"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                        onPressed: () async {
                          // Update Account
                          final updatedAccount = Account(
                            id: _selectedAccount.id,
                            name: _selectedAccount.name,
                            description: descriptionController.text,
                            enabledPlatforms: _selectedAccount.enabledPlatforms,
                          );
                          
                          await MockRepository.updateAccount(updatedAccount);
                          
                          if (context.mounted) {
                            setState(() {
                              _selectedAccount = updatedAccount;
                            });
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Profile Context Usage Updated!", icon: LucideIcons.brainCircuit));
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Weekly Goal Widget - Tracks Published items this week
  Widget _buildWeeklyGoal(List<ContentItem> allContent) {
     final now = DateTime.now();
     // Calculate start of week (Monday)
     final startOfWeek = now.subtract(Duration(days: now.weekday - 1)).copyWith(hour: 0, minute: 0, second: 0);
     final endOfWeek = startOfWeek.add(const Duration(days: 7));
     
     // Target Goal
     const int weeklyGoal = 3;
     
     // Count completed items this week
     final completedCount = allContent.where((c) {
       final isMyAccount = c.accountId == _selectedAccount.id;
       final isPublished = c.status == ContentStatus.published || c.status == ContentStatus.scheduled; 
       final dateToCheck = c.scheduledDate ?? c.updatedAt;
       final isThisWeek = dateToCheck.isAfter(startOfWeek) && dateToCheck.isBefore(endOfWeek);
       return isMyAccount && isPublished && isThisWeek;
     }).length;
     
     final progress = (completedCount / weeklyGoal).clamp(0.0, 1.0);
     final isMet = completedCount >= weeklyGoal;

     return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
       padding: const EdgeInsets.all(16),
       decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
       ),
       child: Row(
         children: [
            Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 4,
                  backgroundColor: Colors.white10,
                  color: isMet ? Colors.greenAccent : Colors.orangeAccent,
                ),
                Text("$completedCount/$weeklyGoal", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text("Weekly Consistency", style: TextStyle(fontSize: 10, color: Colors.white60, letterSpacing: 1)),
                   const SizedBox(height: 4),
                   if (isMet)
                      const Text("Goal Met! 🔥 Keep it up!", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent))
                   else
                      Text("${weeklyGoal - completedCount} more to hit your goal.", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
            if (isMet) const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
         ],
       ),
     );
  }

  /// Daily Focus Banner - Shows the oldest editing item as today's priority
  Widget _buildDailyFocusBanner(List<ContentItem> allContent) {
    // Find oldest item in editing status for current account
    final editingItems = allContent
        .where((c) => c.accountId == _selectedAccount.id && c.status == ContentStatus.editing)
        .toList();
    
    if (editingItems.isEmpty) return const SizedBox.shrink();
    
    // Sort by updatedAt to get oldest first
    editingItems.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    final focusItem = editingItems.first;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor.withOpacity(0.10), AppTheme.primaryColor.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag, color: Colors.white70, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Focus:",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white54,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Finish editing: ${focusItem.title}",
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 16, color: Colors.white.withOpacity(0.5)),
            onPressed: () {}, // Could add dismissal logic here
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  /// Shimmer loading skeletons for content list
  Widget _buildLoadingSkeletons() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: 4,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ListItemSkeleton(),
      ),
    );
  }

  // ... (Status Strip helper remains same) ...
  Widget _buildStatusStrip(List<Platform> platforms) {
    // Aggregation logic
    int idea = 0, scripted = 0, editing = 0, scheduled = 0;
    for (var p in platforms) {
      idea += p.statusCounts[ContentStatus.idea] ?? 0;
      scripted += p.statusCounts[ContentStatus.scripted] ?? 0;
      editing += p.statusCounts[ContentStatus.editing] ?? 0;
      scheduled += p.statusCounts[ContentStatus.scheduled] ?? 0;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statusItem(ContentStatus.idea, idea, platforms),
          _statusItem(ContentStatus.scripted, scripted, platforms),
          _statusItem(ContentStatus.editing, editing, platforms),
          _statusItem(ContentStatus.scheduled, scheduled, platforms),
        ],
      ),
    );
  }

  Widget _statusItem(ContentStatus status, int count, List<Platform> platforms) {
    return InkWell(
      onTap: count > 0 ? () {
        // Find first platform with this status count > 0
        final targetPlatform = platforms.firstWhere(
          (p) => (p.statusCounts[status] ?? 0) > 0,
          orElse: () => platforms.first,
        );
        // Navigate to platform detail with pre-filter
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PlatformDetailScreen(
            account: _selectedAccount,
            platform: targetPlatform,
            initialFilter: status,
          ),
        ));
      } : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Text(
              status.name.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 0.8,
                fontWeight: FontWeight.bold,
                color: StatusColors.getTextColor(status).withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: StatusColors.getTextColor(status),
              ),
            ),
          ],
        ),
      ),
    );
  }


  void _showAccountSwitcher(List<Account> accounts) {
    showDialog(
      context: context,
      builder: (context) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassDialog(
            title: "Switch Account",
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...accounts.map((account) => ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              visualDensity: VisualDensity.compact,
              title: Text(account.name, style: const TextStyle(color: Colors.white)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (account.id == _selectedAccount.id) const Icon(Icons.check, color: Color(0xFF6C63FF)),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.tealAccent, size: 20),
                    tooltip: "Edit Profile",
                    onPressed: () {
                      Navigator.pop(context); // Close switcher first
                      _showEditProfileDialog(account);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                    onPressed: () async {
                         final confirm = await showDialog<bool>(
                           context: context,
                           builder: (context) => GlassDialog(
                             title: "Delete '${account.name}'?",
                             content: const Text("This cannot be undone.", style: TextStyle(color: Colors.white70)),
                             actions: [
                               TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel", style: TextStyle(color: Colors.white70))),
                               TextButton(
                                 onPressed: () => Navigator.pop(context, true),
                                 child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                               ),
                             ],
                           ),
                         );
  
                         if (confirm == true) {
                           await MockRepository.deleteAccount(account.id);
                           if (context.mounted) {
                             Navigator.pop(context); // Close switcher
                             ScaffoldMessenger.of(context).showSnackBar(
                               GradientSnackbar.create("Deleted '${account.name}'", isError: true)
                             );
                           }
                         }
                    },
                  ),
                ],
              ),
              onTap: () {
                setState(() {
                  _selectedAccount = account;
                });
                PersistenceService.saveSelectedAccount(account.id);
                Navigator.pop(context);
              },
            )).toList(),
            const Divider(color: Colors.white10),
            ListTile(
              leading: const Icon(Icons.add, color: Colors.white70),
              title: const Text("Create New Account", style: TextStyle(color: Colors.white, fontSize: 14)),
              dense: true,
              visualDensity: VisualDensity.compact,
              onTap: () {
                Navigator.pop(context);
                _showAddAccountDialog(accounts.length);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Colors.white54)),
          ),
        ],
          ),
        ),
      ),
    );
  }

  void _showEditProfileDialog(Account account) {
    final descriptionController = TextEditingController(text: account.description);
    showDialog(
      context: context,
      builder: (context) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: AlertDialog(
            title: Text("Edit '${account.name}' Context"),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Add detailed context about this profile (Brand Voice, Audience, Niche). This helps AI generate better content.",
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ConsistentField(
                label: "Profile Context",
                controller: descriptionController,
                maxLines: 8,
                style: const TextStyle(fontFamily: 'Courier', fontSize: 13, color: EditorColors.primaryText),
                hintText: "e.g. 'We are a fitness brand for busy moms. Tone is encouraging and practical...'",
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton.icon(
            icon: const Icon(Icons.save),
            label: const Text("Update Context"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () async {
              // Update Account
              final updatedAccount = Account(
                id: account.id,
                name: account.name,
                description: descriptionController.text, // Update description
                enabledPlatforms: account.enabledPlatforms,
              );
              
              await MockRepository.updateAccount(updatedAccount);
              
              if (context.mounted) {
                // If we edited the currently selected account, update local state
                if (_selectedAccount.id == updatedAccount.id) {
                    setState(() {
                      _selectedAccount = updatedAccount;
                    });
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(GradientSnackbar.create("Profile Context Usage Updated!", icon: LucideIcons.brainCircuit));
              }
            },
          ),
        ],
          ),
        ),
      ),
    );
  }

  void _showAddAccountDialog(int currentCount) {
    final TextEditingController _controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: AlertDialog(
              title: const Text("New Account", style: TextStyle(fontSize: 16)),
          content: ConsistentField(
            label: "Account Name",
            controller: _controller,
            hintText: "Account Name (e.g. Algo Expert)",
            // autofocus: true, // ConsistentField doesn't support autofocus yet, but that's fine
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = _controller.text.trim();
                if (name.isNotEmpty) {
                  final newAccount = Account(
                    id: 'acc_${DateTime.now().millisecondsSinceEpoch}', // Unique ID
                    name: name,
                    enabledPlatforms: [
                      PlatformType.youtube,
                      PlatformType.instagram,
                      PlatformType.x,
                      PlatformType.linkedin,
                    ],
                  );
                  
                  // Now SAVING to Firestore
                  await MockRepository.addAccount(newAccount);

                  setState(() {
                    _selectedAccount = newAccount;
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text("Create"),
            ),
          ],
          ),
        ),
      );
      },
    );
  }
}
