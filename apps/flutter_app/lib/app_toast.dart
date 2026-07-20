import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _currentToast;
Timer? _toastTimer;

void showAppToast(BuildContext context, String message) {
  _toastTimer?.cancel();
  _currentToast?.remove();

  final overlay = Overlay.of(context, rootOverlay: true);
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 24,
      right: 24,
      bottom: MediaQuery.paddingOf(context).bottom + 24,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Theme.of(context).colorScheme.inverseSurface,
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onInverseSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  _currentToast = entry;
  overlay.insert(entry);
  _toastTimer = Timer(const Duration(seconds: 3), () {
    if (_currentToast == entry) _currentToast = null;
    entry.remove();
  });
}
