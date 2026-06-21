import 'package:flutter/material.dart';

class GradientSnackbar {
  static void show(BuildContext context, String message, {bool isError = false, IconData? icon, String? actionLabel, VoidCallback? onAction}) {
    ScaffoldMessenger.of(context).showSnackBar(create(message, isError: isError, icon: icon, actionLabel: actionLabel, onAction: onAction, context: context));
  }
  
  static SnackBar create(String message, {bool isError = false, IconData? icon, String? actionLabel, VoidCallback? onAction, BuildContext? context}) {
     return SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isError 
                  ? [const Color(0xFFFF5252), const Color(0xFFD32F2F)] 
                  : [const Color(0xFF6C63FF), const Color(0xFF4834D4)], // App Theme Colors
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              )
            ]
          ),
          child: Row(
            children: [
               Icon(
                 icon ?? (isError ? Icons.error_outline : Icons.check_circle_outline),
                 color: Colors.white,
                 size: 20
               ),
               const SizedBox(width: 12),
               Expanded(
                 child: Text(
                   message,
                   style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                 ),
               ),
               if (actionLabel != null && onAction != null) ...[
                 const SizedBox(width: 8),
                 TextButton(
                   onPressed: () {
                     if (context != null) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar(); 
                     }
                     onAction();
                   }, 
                   style: TextButton.styleFrom(
                     foregroundColor: Colors.white,
                     backgroundColor: Colors.white.withOpacity(0.2),
                     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                     minimumSize: Size.zero,
                     tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                   ),
                   child: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                 ),
               ]
            ],
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent, // Important
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
     );
  }
}

