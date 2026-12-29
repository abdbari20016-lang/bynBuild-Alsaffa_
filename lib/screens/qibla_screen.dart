import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/native.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'location_screen.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<Map<Object?, Object?>>? _sub;
  double? _heading;
  bool _accurate = true, _failed = false, _wasFacing = false;
  String? _listeningFor;

  void _listen(double lat, double lng) {
    if (_listeningFor == '$lat,$lng') return;
    _listeningFor = '$lat,$lng';
    _sub?.cancel();
    _sub = Native.compass(lat, lng).listen((e) {
      if (!mounted) return;
      setState(() {
        _heading = (e['heading'] as num).toDouble();
        _accurate = e['accurate'] as bool? ?? true;
      });
    }, onError: (Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.hasLocation) {
      return Center(
          child: FilledButton(onPressed: () => push(context, const LocationScreen()), child: Text(context.tr('chooseCity'))));
    }
    _listen(state.lat!, state.lng!);
    final qibla = qiblaBearing(state.lat!, state.lng!);
    final h = _heading;
    final diff = h == null ? 180.0 : ((qibla - h + 540) % 360) - 180;
    final facing = h != null && diff.abs() < 4;
    if (facing && !_wasFacing) HapticFeedback.mediumImpact();
    _wasFacing = facing;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text('${context.tr('qibla')}: ${qibla.toStringAsFixed(1)}° ${context.tr('fromNorth')}', style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 24),
          if (_failed)
            Text(context.tr('compassNone'), textAlign: TextAlign.center)
          else if (h == null)
            const CircularProgressIndicator()
          else
            SizedBox(
              width: 280,
              height: 280,
              // Compass dial must not be mirrored in RTL.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Transform.rotate(
                  angle: -h * pi / 180,
                  child: Stack(alignment: Alignment.center, children: [
                    Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: facing ? Colors.green : kBlue, width: 4))),
                    const Align(alignment: Alignment(0, -0.9), child: Text('N', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20))),
                    const Align(alignment: Alignment(0.9, 0), child: Text('E')),
                    const Align(alignment: Alignment(0, 0.9), child: Text('S')),
                    const Align(alignment: Alignment(-0.9, 0), child: Text('W')),
                    Transform.rotate(
                      angle: qibla * pi / 180,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('🕋', style: TextStyle(fontSize: 32)),
                        Icon(Icons.navigation, size: 90, color: facing ? Colors.green : kBlue),
                        const SizedBox(height: 120),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 24),
          if (facing) Text(context.tr('facing'), style: const TextStyle(color: Colors.green, fontSize: 20)),
          if (!_accurate) Text(context.tr('compassLow'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          Text(context.tr('compassHint'), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
