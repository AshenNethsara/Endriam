import 'package:flutter/material.dart';

/// Unified colored feedback SnackBar for Endriam:
/// - Warning / insufficient coins / locked / penalty / error -> Orange
/// - Positive / coins available / redeemed / earned / saved -> Green
void showEndriamSnackBar(
  BuildContext context,
  String message, {
  bool isWarning = false,
  Duration duration = const Duration(seconds: 2),
}) {
  final bg = isWarning ? const Color(0xFFD97706) : const Color(0xFF15803D);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: duration,
      ),
    );
}
