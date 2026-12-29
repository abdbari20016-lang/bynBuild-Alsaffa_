import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/hijri_service.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ar = state.lang == 'ar';
    final off = state.hijriOffset;
    final now = DateTime.now();
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = _month.weekday % 7; // Sunday first

    final upcoming = <(DateTime, String)>[];
    var previous = 0;
    for (var i = 0; i < 355 && upcoming.length < events.length; i++) {
      final d = DateTime(now.year, now.month, now.day + i, 12);
      final h = hijriOf(d, off);
      for (var e = 0; e < events.length; e++) {
        final (m, day, a, en) = events[e];
        if (h.hMonth == m && h.hDay == day && previous != e + 1) {
          upcoming.add((d, ar ? a : en));
          previous = e + 1;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('calendar'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SoftCard(
          child: Column(children: [
            Text(hijriText(now, off, state.lang), style: const TextStyle(fontSize: 22, color: kBlue)),
            Text(gregorianText(now, state.lang)),
          ]),
        ),
        SoftCard(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            Row(children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
              Expanded(child: Text('${gregorianMonths[_month.month - 1][ar ? 0 : 1]} ${_month.year}', textAlign: TextAlign.center)),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
            ]),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              childAspectRatio: 0.8,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final w in ar ? ['أحد', 'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت'] : ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'])
                  Center(child: Text(w, style: const TextStyle(fontSize: 11))),
                for (var i = 0; i < lead; i++) const SizedBox(),
                for (var d = 1; d <= days; d++) _cell(DateTime(_month.year, _month.month, d, 12), off, now),
              ],
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.all(8), child: Text(context.tr('events'), style: const TextStyle(fontSize: 18))),
        for (final (d, name) in upcoming)
          SoftCard(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${hijriText(d, off, state.lang)}  •  ${gregorianText(d, state.lang)}', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              Text(_until(d, now, context)),
            ]),
          ),
        ListTile(
          title: Text(context.tr('hijriOffset')),
          trailing: DropdownButton<int>(
            value: off,
            items: [for (var i = -2; i <= 2; i++) DropdownMenuItem(value: i, child: Text('$i', textDirection: TextDirection.ltr))],
            onChanged: (v) => state.setValue('hijriOffset', v),
          ),
        ),
      ]),
    );
  }

  String _until(DateTime d, DateTime now, BuildContext context) {
    final n = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    return n == 0 ? context.tr('today') : '$n ${context.tr('days')}';
  }

  Widget _cell(DateTime d, int off, DateTime now) {
    final h = hijriOf(d, off);
    final today = d.year == now.year && d.month == now.month && d.day == now.day;
    final event = events.any((e) => e.$1 == h.hMonth && e.$2 == h.hDay);
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: today ? kBlue : null,
        border: event ? Border.all(color: kBlue) : null,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('${d.day}', style: TextStyle(color: today ? Colors.white : null)),
        Text('${h.hDay}', style: TextStyle(fontSize: 10, color: today ? Colors.white70 : kBlue)),
      ]),
    );
  }
}
