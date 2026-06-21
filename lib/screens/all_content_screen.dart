import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../data/mock_repository.dart';
import '../data/persistence_service.dart';
import '../models.dart';
import '../core/constants/app_theme.dart';
import '../core/constants/status_colors.dart';
import '../core/utils/relative_date_formatter.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/quick_add_sheet.dart';

class AllContentScreen extends StatefulWidget {
  const AllContentScreen({super.key});

  @override
  State<AllContentScreen> createState() => _AllContentScreenState();
}

class _AllContentScreenState extends State<AllContentScreen> {
  Account? _selectedAccount;
  ContentStatus? _statusFilter;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    final savedId = await PersistenceService.loadSelectedAccount();
    if (savedId != null && mounted) {
      MockRepository.accountsStream.first.then((accounts) {
        if (mounted) {
          final found = accounts.firstWhere((a) => a.id == savedId, orElse: () => accounts.first);
          setState(() => _selectedAccount = found);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("All Content"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_statusFilter != null ? LucideIcons.filterX : LucideIcons.filter),
            tooltip: _statusFilter != null ? 'Clear Filter' : 'Filter',
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Container(
        decoration: AppTheme.backgroundGradient,
        child: SafeArea(
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search content...',
                    hintStyle: TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(LucideIcons.search, color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  style: const TextStyle(color: Colors.white),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              
              // Filter Chip (if active)
              if (_statusFilter != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Chip(
                        label: Text(_statusFilter!.name.toUpperCase()),
                        backgroundColor: StatusColors.getBackgroundColor(_statusFilter!),
                        labelStyle: TextStyle(color: StatusColors.getTextColor(_statusFilter!), fontWeight: FontWeight.bold),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () => setState(() => _statusFilter = null),
                      ),
                    ],
                  ),
                ),
              
              // Content List
              Expanded(
                child: StreamBuilder<List<ContentItem>>(
                  stream: MockRepository.contentStream,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: 5,
                        itemBuilder: (_, __) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ListItemSkeleton(),
                        ),
                      );
                    }
                    
                    var items = snapshot.data!;
                    
                    // Filter by account
                    if (_selectedAccount != null) {
                      items = items.where((i) => i.accountId == _selectedAccount!.id).toList();
                    }
                    
                    // Filter by status
                    if (_statusFilter != null) {
                      items = items.where((i) => i.status == _statusFilter).toList();
                    }
                    
                    // Filter by search
                    if (_searchQuery.isNotEmpty) {
                      final query = _searchQuery.toLowerCase();
                      items = items.where((i) => 
                        i.title.toLowerCase().contains(query) ||
                        (i.script?.toLowerCase().contains(query) ?? false)
                      ).toList();
                    }
                    
                    // Sort by updated date (newest first)
                    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
                    
                    if (items.isEmpty) {
                      return EmptyStateWidget(
                        icon: LucideIcons.fileSearch,
                        message: "No content found",
                        subMessage: _searchQuery.isNotEmpty 
                            ? "Try a different search term" 
                            : "Start creating content to see it here",
                      );
                    }
                    
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _buildContentTile(item);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        tooltip: 'Quick Add Idea',
        onPressed: () async {
          await showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: const Color(0xFF1E1E1E),
            builder: (context) => ScaffoldMessenger(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: QuickAddSheet(preSelectedAccount: _selectedAccount!),
              ),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildContentTile(ContentItem item) {
    final statusColor = StatusColors.getTextColor(item.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            StatusColors.getIcon(item.status),
            color: statusColor,
            size: 20,
          ),
        ),
        title: Text(
          item.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Row(
          children: [
            Text(
              item.platform.name.toUpperCase(),
              style: TextStyle(fontSize: 10, color: Colors.white38),
            ),
            const SizedBox(width: 8),
            Text(
              RelativeDateFormatter.formatTimeSince(item.updatedAt),
              style: TextStyle(fontSize: 10, color: Colors.white30, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: statusColor.withOpacity(0.3)),
          ),
          child: Text(
            item.status.name.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
        ),
        onTap: () {
          // TODO: Navigate to edit dialog or detail view
        },
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Filter by Status",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ContentStatus.values.map((status) {
                final isSelected = _statusFilter == status;
                return FilterChip(
                  selected: isSelected,
                  label: Text(status.name.toUpperCase()),
                  backgroundColor: Colors.white.withOpacity(0.05),
                  selectedColor: StatusColors.getBackgroundColor(status),
                  labelStyle: TextStyle(
                    color: isSelected 
                        ? StatusColors.getTextColor(status) 
                        : Colors.white70,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  checkmarkColor: StatusColors.getTextColor(status),
                  onSelected: (selected) {
                    setState(() => _statusFilter = selected ? status : null);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            if (_statusFilter != null)
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    setState(() => _statusFilter = null);
                    Navigator.pop(context);
                  },
                  child: const Text("Clear Filter"),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
