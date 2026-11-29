import 'package:flutter/material.dart';

import '../widgets/task_ui.dart';

/// Dedicated error state for failed task saves. The parent supplies retry and
/// keep-draft behavior so this screen stays independent from the backend.
class SaveFailedScreen extends StatelessWidget {
  const SaveFailedScreen({
    super.key,
    this.message = 'Your task could not be saved. Check your connection and try again.',
    required this.onRetry,
    required this.onKeepDraft,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onKeepDraft;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onKeepDraft,
                  icon: const Icon(Icons.close, color: TandemColors.ink),
                ),
              ),
              const Spacer(),
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3E3D8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  size: 34,
                  color: TandemColors.ink,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Couldn’t save your task',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TandemColors.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TandemColors.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: PrimaryActionButton(
                  label: 'Try again',
                  onPressed: onRetry,
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onKeepDraft,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TandemColors.ink,
                    backgroundColor: TandemColors.surface,
                    side: const BorderSide(color: TandemColors.border),
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: const Text('Keep draft'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
