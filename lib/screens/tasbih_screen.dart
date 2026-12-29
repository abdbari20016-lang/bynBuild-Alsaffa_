import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/strings.dart';

const _phrases = ['سُبْحَانَ اللَّهِ', 'الْحَمْدُ لِلَّهِ', 'اللَّهُ أَكْبَرُ', 'لَا إِلَهَ إِلَّا اللَّهُ', 'أَسْتَغْفِرُ اللَّهَ', 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ'];

class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final phrase = state.prefs.getInt('tasbihPhrase') ?? 0;
    final count = state.prefs.getInt('tasbihCount') ?? 0;
    final total = state.prefs.getInt('tasbihTotal') ?? 0;
    final target = state.prefs.getInt('tasbihTarget') ?? 33;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tasbih'))),
      body: Center(
        child: SingleChildScrollView(
          child: Column(children: [
            DropdownButton<int>(
              value: phrase,
              items: [for (var i = 0; i < _phrases.length; i++) DropdownMenuItem(value: i, child: Text(_phrases[i], style: const TextStyle(fontFamily: 'Amiri', fontSize: 20)))],
              onChanged: (v) {
                state.setValue('tasbihPhrase', v);
                state.setValue('tasbihCount', 0);
              },
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [ButtonSegment(value: 33, label: Text('33')), ButtonSegment(value: 100, label: Text('100'))],
              selected: {target},
              onSelectionChanged: (v) => state.setValue('tasbihTarget', v.first),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 220,
              height: 220,
              child: FilledButton(
                style: FilledButton.styleFrom(shape: const CircleBorder()),
                onPressed: () {
                  (count + 1) % target == 0 ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
                  state.setValue('tasbihCount', count + 1);
                  state.setValue('tasbihTotal', total + 1);
                },
                child: Text('$count', style: const TextStyle(fontSize: 64)),
              ),
            ),
            const SizedBox(height: 20),
            Text('${count ~/ target} × $target'),
            Text('${context.tr('total')}: $total'),
            TextButton.icon(onPressed: () => state.setValue('tasbihCount', 0), icon: const Icon(Icons.refresh), label: Text(context.tr('reset'))),
          ]),
        ),
      ),
    );
  }
}
