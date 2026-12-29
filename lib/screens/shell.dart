import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../services/location_service.dart';
import '../services/native.dart';
import '../services/prayer_service.dart';
import 'azkar_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'qibla_screen.dart';
import 'quran_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _iosTimer;
  AudioPlayer? _player;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
  }

  Future<void> _firstRun() async {
    if (!mounted) return;
    final state = AppScope.of(context);
    try {
      await Native.requestNotifications();
    } catch (e) {
      debugPrint('notifications: $e');
    }
    if (!state.hasLocation) await detectLocation(state);
    await state.reschedule();
    _armIosAdhan();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && mounted) {
      AppScope.of(context).reschedule(); // keeps the 30-day window full
      _armIosAdhan();
    } else if (s == AppLifecycleState.paused) {
      _iosTimer?.cancel();
    }
  }

  /// Android plays the adhan natively. iOS can only play it while we are open.
  void _armIosAdhan() {
    _iosTimer?.cancel();
    if (!Platform.isIOS || !mounted) return;
    final state = AppScope.of(context);
    if (!state.hasLocation) return;
    final next = nextPrayer(state, DateTime.now());
    _iosTimer = Timer(next.value.difference(DateTime.now()), () async {
      final path = state.voicePath(next.key == 'fajr');
      if (state.sound(next.key) && path != null) {
        try {
          _player ??= AudioPlayer();
          await _player!.stop();
          await _player!.setFilePath(path);
          _player!.play();
        } catch (e) {
          debugPrint('adhan: $e');
        }
      }
      Timer(const Duration(seconds: 2), _armIosAdhan);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _iosTimer?.cancel();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only the visible tab is built, so sensors and timers stop when hidden.
    final body = switch (_index) {
      0 => const HomeScreen(),
      1 => const QuranScreen(),
      2 => const QiblaScreen(),
      3 => const AzkarScreen(),
      _ => const MoreScreen(),
    };
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.access_time), label: context.tr('prayer')),
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), label: context.tr('quran')),
          NavigationDestination(icon: const Icon(Icons.explore_outlined), label: context.tr('qibla')),
          NavigationDestination(icon: const Icon(Icons.auto_awesome_outlined), label: context.tr('azkar')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), label: context.tr('more')),
        ],
      ),
    );
  }
}
