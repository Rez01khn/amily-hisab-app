import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';

/// Screen 10: Success confirmation screen after saving income/expense.
class SuccessScreen extends ConsumerWidget {
  final VoidCallback? onDone;
  const SuccessScreen({super.key, this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bn = ref.watch(banglaProvider);
    return Scaffold(
      body: BotanicalBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: Color(0xFF159B78),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 38),
                ),
                const SizedBox(height: 22),
                Text(
                  bn ? 'তথ্য সফলভাবে সংরক্ষিত হয়েছে!' : 'Saved successfully!',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  bn
                      ? 'আপনার পরিবারের হিসাব এখন আরও সুরক্ষিত'
                      : 'Your family hisab is now up to date',
                  style: const TextStyle(fontSize: 15, color: textMuted),
                  textAlign: TextAlign.center,
                ),
                const Spacer(flex: 2),
                const HappyFamilyIllustration(height: 200),
                const Spacer(flex: 3),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () {
                      if (onDone != null) {
                        onDone!();
                      } else {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      bn ? 'ঠিক আছে' : 'OK',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
