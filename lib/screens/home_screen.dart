import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/hijri_service.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'location_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _countdown(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final date = '${hijriText(now, state.hijriOffset, state.lang)}  •  ${gregorianText(now, state.lang)}';

    if (!state.hasLocation) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.location_on_outlined, size: 72, color: kBlue),
            const SizedBox(height: 16),
            Text(context.tr('setLocation'), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => push(context, const LocationScreen()), child: Text(context.tr('chooseCity'))),
          ]),
        ),
      );
    }

    final times = prayerTimes(state, now);
    final next = nextPrayer(state, now);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(colors: [kBlue, kBlueDark], begin: Alignment.topRight, end: Alignment.bottomLeft),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: Column(children: [
              InkWell(
                onTap: () => push(context, const LocationScreen()),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.location_on, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  Flexible(child: Text(state.placeName, style: const TextStyle(color: Colors.white))),
                ]),
              ),
              const SizedBox(height: 14),
              Text('${context.tr('next')}: ${context.tr(next.key)}', style: const TextStyle(color: Colors.white, fontSize: 18)),
              Text(_countdown(next.value.difference(now)),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w300, fontFeatures: [FontFeature.tabularFigures()])),
              Text(date, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        for (final e in times.entries)
          SoftCard(
            highlight: e.key == next.key && e.value == next.value,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(children: [
              Expanded(child: Text(context.tr(e.key), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
              Text(hm(e.value), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              if (e.key == 'sunrise')
                const SizedBox(width: 96, height: 48, child: Icon(Icons.wb_twilight_outlined, color: kBlue))
              else ...[
                IconButton(
                  tooltip: context.tr('notify'),
                  icon: Icon(state.notify(e.key) ? Icons.notifications_active : Icons.notifications_off_outlined),
                  onPressed: () => state.setValue('notify_${e.key}', !state.notify(e.key), schedule: true),
                ),
                IconButton(
                  tooltip: context.tr('sound'),
                  icon: Icon(state.sound(e.key) ? Icons.volume_up : Icons.volume_off_outlined),
                  onPressed: () => state.setValue('sound_${e.key}', !state.sound(e.key), schedule: true),
                ),
              ],
            ]),
          ),
        if (state.scheduleError != null)
          Text(context.tr('scheduleFail'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    );
  }
}
