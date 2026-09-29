import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:locked_in/core/services/app_monitoring_service.dart';
import 'package:locked_in/core/utils/lock_time_calculator.dart';
import 'dart:developer' as dev;

class UsageStat {
  final String packageName;
  final String appName;
  final Duration duration;
  final int opens;
  final double percentage;
  final Uint8List? appIcon;

  UsageStat({
    required this.packageName,
    required this.appName,
    required this.duration,
    required this.opens,
    this.percentage = 0,
    this.appIcon,
  });

  UsageStat copyWith({double? percentage}) {
    return UsageStat(
      packageName: packageName,
      appName: appName,
      duration: duration,
      opens: opens,
      percentage: percentage ?? this.percentage,
      appIcon: appIcon,
    );
  }
}

class DayUsage {
  final DateTime date;
  final Duration totalUsage;

  DayUsage(this.date, this.totalUsage);
}

class UsageStatsState {
  final List<UsageStat> stats;
  final bool isLoading;
  final Duration totalUsage;
  final Duration yesterdayTotalUsage;
  final List<DayUsage> weeklyStats;
  final String? errorMessage;

  UsageStatsState({
    required this.stats,
    this.isLoading = false,
    this.totalUsage = Duration.zero,
    this.yesterdayTotalUsage = Duration.zero,
    this.weeklyStats = const [],
    this.errorMessage,
  });

  UsageStatsState copyWith({
    List<UsageStat>? stats,
    bool? isLoading,
    Duration? totalUsage,
    Duration? yesterdayTotalUsage,
    List<DayUsage>? weeklyStats,
    String? errorMessage,
  }) {
    return UsageStatsState(
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
      totalUsage: totalUsage ?? this.totalUsage,
      yesterdayTotalUsage: yesterdayTotalUsage ?? this.yesterdayTotalUsage,
      weeklyStats: weeklyStats ?? this.weeklyStats,
      errorMessage: errorMessage,
    );
  }
}

class UsageStatsNotifier extends StateNotifier<UsageStatsState> {
  final AppMonitoringService _monitoringService = AppMonitoringService();

  UsageStatsNotifier() : super(UsageStatsState(stats: [])) {
    loadStats();
  }

  Future<void> loadStats({bool silent = false}) async {
    // Set loading while keeping current data
    if (!silent) {
      state = state.copyWith(isLoading: true, errorMessage: null);
    }

    try {
      final now = DateTime.now();
      final todayStr = DateFormat('yyyyMMdd').format(now);

      // Perform IO and Native calls concurrently
      final results = await Future.wait([
        _monitoringService
            .getAppUsageStats(date: todayStr)
            .catchError((_) => <Map<String, dynamic>>[]),
        LockTimeCalculator.getSessions(),
      ]);

      final rawToday = results[0] as List<Map<String, dynamic>>;
      final sessions = results[1] as List<Map<String, dynamic>>;

      // 1. Safe parsing of App Usage Stats
      List<UsageStat> todayStats = rawToday.map((s) {
        try {
          return UsageStat(
            packageName: (s['packageName'] ?? 'unknown') as String,
            appName: (s['appName'] ?? 'Unknown App') as String,
            duration: Duration(milliseconds: (s['usageMs'] ?? 0) as int),
            opens: (s['opens'] ?? 0) as int,
            appIcon: s['appIcon'] as Uint8List?,
          );
        } catch (e) {
          dev.log("Error parsing individual app stat: $e");
          return UsageStat(
            packageName: 'error',
            appName: 'Error',
            duration: Duration.zero,
            opens: 0,
          );
        }
      }).where((element) => element.packageName != 'error').toList();

      todayStats.sort((a, b) => b.duration.compareTo(a.duration));
      final todayTotalMs = todayStats.fold<int>(
        0, (sum, item) => sum + item.duration.inMilliseconds,
      );

      if (todayTotalMs > 0) {
        todayStats = todayStats.map((s) => s.copyWith(
          percentage: (s.duration.inMilliseconds / todayTotalMs) * 100,
        )).toList();
      }

      // 2. Fetch focus time from sessions (Hive)
      final todayFocusMins = LockTimeCalculator.calculateLockedMinutesForDate(
        sessions: sessions,
        date: now,
        now: now,
      );
      final yesterday = now.subtract(const Duration(days: 1));
      final yesterdayFocusMins = LockTimeCalculator.calculateLockedMinutesForDate(
        sessions: sessions,
        date: yesterday,
        now: now,
      );

      // 3. Calculate Weekly Trend
      List<DayUsage> weekTrend = [];
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: i));
        final dayMins = LockTimeCalculator.calculateLockedMinutesForDate(
          sessions: sessions,
          date: date,
          now: now,
        );
        weekTrend.add(DayUsage(date, Duration(seconds: (dayMins * 60).round())));
      }

      state = state.copyWith(
        stats: todayStats,
        isLoading: false,
        totalUsage: Duration(seconds: (todayFocusMins * 60).round()),
        yesterdayTotalUsage: Duration(seconds: (yesterdayFocusMins * 60).round()),
        weeklyStats: weekTrend.reversed.toList(),
      );

    } catch (e, stack) {
      dev.log("Critical error in UsageStatsNotifier", error: e, stackTrace: stack);
      state = state.copyWith(
        isLoading: false, 
        errorMessage: "Unable to load usage data"
      );
    }
  }

  /// Only recomputes locked-time numbers from Hive sessions
  /// (no native usage query, no loading spinner).
  Future<void> refreshFocusOnly() async {
    try {
      final sessions = await LockTimeCalculator.getSessions();
      final now = DateTime.now();

      double minsFor(DateTime d) =>
          LockTimeCalculator.calculateLockedMinutesForDate(
            sessions: sessions,
            date: d,
            now: now,
          );
      Duration toDur(double mins) => Duration(seconds: (mins * 60).round());

      final weekTrend = <DayUsage>[];
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: i));
        weekTrend.add(DayUsage(date, toDur(minsFor(date))));
      }

      if (!mounted) return;
      state = state.copyWith(
        totalUsage: toDur(minsFor(now)),
        yesterdayTotalUsage: toDur(
          minsFor(now.subtract(const Duration(days: 1))),
        ),
        weeklyStats: weekTrend.reversed.toList(),
      );
    } catch (e) {
      dev.log('refreshFocusOnly failed: $e');
    }
  }
}

final usageStatsProvider =
    StateNotifierProvider<UsageStatsNotifier, UsageStatsState>((ref) {
      return UsageStatsNotifier();
    });
