import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../services/notification_service.dart';
import '../core/error_handling/app_error.dart';

class ActivityLogPanel extends StatelessWidget {
  const ActivityLogPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ActivityItem>>(
      stream: NotificationService().activityStream,
      initialData: NotificationService().history,
      builder: (context, snapshot) {
        final history = snapshot.data ?? [];
        
        if (history.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Text("No recent activity", style: TextStyle(color: Colors.white54)),
            ),
          );
        }

        return Container(
          width: 300,
          color: const Color(0xFF1E1E1E),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               const Padding(
                 padding: EdgeInsets.all(16.0),
                 child: Text("Activity History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
               ),
               const Divider(height: 1, color: Colors.white10),
               Expanded(
                 child: ListView.separated(
                   padding: const EdgeInsets.all(8),
                   itemCount: history.length,
                   separatorBuilder: (_, __) => const SizedBox(height: 8),
                   itemBuilder: (context, index) {
                     final item = history[index];
                     return _ActivityRow(item: item);
                   },
                 ),
               ),
            ],
          ),
        );
      },
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final ActivityItem item;
  const _ActivityRow({required this.item});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (item.status) {
      case ActivityStatus.running:
        icon = Icons.sync;
        color = Colors.blueAccent;
        break;
      case ActivityStatus.success:
        icon = LucideIcons.checkCircle;
        color = Colors.greenAccent;
        break;
      case ActivityStatus.failure:
        icon = LucideIcons.alertCircle;
        color = Colors.redAccent;
        break;
    }

    return InkWell(
      onTap: item.error != null ? () => _showErrorDetails(context, item.error!) : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            if (item.status == ActivityStatus.running)
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(color)))
            else
              Icon(icon, size: 16, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('h:mm:ss a').format(item.startTime), 
                    style: const TextStyle(fontSize: 11, color: Colors.white38),
                  ),
                  if (item.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        item.error!.message, 
                        style: const TextStyle(color: Colors.redAccent, fontSize: 11),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorDetails(BuildContext context, AppError error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Error Details"),
        backgroundColor: const Color(0xFF2A2A2A),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Message: ${error.message}", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Code: ${error.code}", style: const TextStyle(fontSize: 12, fontFamily: 'Courier', color: Colors.orangeAccent)),
            if (error.details != null) ...[
               const SizedBox(height: 16),
               const Text("Technical Details:", style: TextStyle(fontSize: 12, color: Colors.white54)),
               const SizedBox(height: 4),
               Container(
                 padding: const EdgeInsets.all(8),
                 color: Colors.black26,
                 width: double.infinity,
                 child: Text(error.details!, style: const TextStyle(fontSize: 11, fontFamily: 'Courier', color: Colors.white38)),
               ),
            ]
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }
}
