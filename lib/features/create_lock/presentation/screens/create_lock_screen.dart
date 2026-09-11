import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/core/constants/app_colors.dart';
import 'package:locked_in/features/create_lock/presentation/providers/create_lock_notifier.dart';
import 'package:locked_in/features/create_lock/presentation/providers/create_lock_state.dart';
import 'package:locked_in/features/create_lock/presentation/widgets/app_search_bar.dart';
import 'package:locked_in/features/create_lock/presentation/widgets/create_lock_app_bar.dart';
import 'package:locked_in/features/create_lock/presentation/widgets/selectable_app_tile.dart';
import 'package:locked_in/features/create_lock/presentation/screens/lock_duration_screen.dart';

class CreateLockScreen extends ConsumerWidget {
  const CreateLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createLockProvider);

    if (Platform.isIOS) {
      return _IosCreateLockScreen(state: state);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CreateLockAppBar(),
      body: _buildBody(context, ref, state),
      bottomNavigationBar: _ContinueButton(
        enabled: state.hasSelection,
        onTap: () {
          ref.read(createLockProvider.notifier).resetStatus();
          final selectedApps = state.allApps
              .where((a) => state.selectedAppIds.contains(a.id))
              .toList();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  LockDurationScreen(selectedApps: selectedApps),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
      BuildContext context,
      WidgetRef ref,
      CreateLockState state,
      ) {
    if (state.status == CreateLockStatus.loading ||
        (state.status == CreateLockStatus.initial && state.allApps.isEmpty)) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.status == CreateLockStatus.failure) {
      return Center(
        child: Text(
          state.errorMessage ?? 'Something went wrong',
          style: const TextStyle(color: AppColors.gray),
        ),
      );
    }

    return Column(
      children: [
        AppSearchBar(
          onChanged: (q) => ref.read(createLockProvider.notifier).search(q),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: state.filteredApps.length,
            itemBuilder: (_, i) {
              final app = state.filteredApps[i];
              return SelectableAppTile(
                app: app,
                isSelected: state.selectedAppIds.contains(app.id),
                onTap: () =>
                    ref.read(createLockProvider.notifier).toggleApp(app),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── iOS: Apple's native picker replaces the checkbox list ──────────────────

class _IosCreateLockScreen extends ConsumerWidget {
  final CreateLockState state;
  const _IosCreateLockScreen({required this.state});

  Future<void> _openPicker(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(createLockProvider.notifier);
    final authorized = await notifier.requestIosAuthorization();
    if (!authorized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Screen Time permission is required')),
      );
      return;
    }
    await notifier.pickIosApps();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CreateLockAppBar(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: () => _openPicker(context, ref),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.apps_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _selectionLabel(state.iosSelectedAppCount, state.iosSelectedCategoryCount),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.gray),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ContinueButton(
        enabled: state.hasIosSelection,
        onTap: () {
          ref.read(createLockProvider.notifier).resetStatus();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const LockDurationScreen(selectedApps: [])),
          );
        },
      ),
    );
  }

  String _selectionLabel(int apps, int categories) {
    if (apps == 0 && categories == 0) return 'Select apps to lock';
    final parts = <String>[];
    if (apps > 0) {
      parts.add('$apps app${apps > 1 ? "s" : ""}');
    }
    if (categories > 0) {
      parts.add('$categories categor${categories > 1 ? "ies" : "y"}');
    }
    return '${parts.join(", ")} selected';
  }
}

// ─── Bottom Continue Button ──────────────────────────────────────────────────

class _ContinueButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _ContinueButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: enabled ? onTap : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primary.withOpacity(0.4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Continue',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
