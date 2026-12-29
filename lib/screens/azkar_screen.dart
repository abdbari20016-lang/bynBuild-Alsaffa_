import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'tasbih_screen.dart';

const _icons = {
  'morning': Icons.wb_sunny_outlined,
  'evening': Icons.nights_stay_outlined,
  'prayer': Icons.mosque_outlined,
  'sleep': Icons.bedtime_outlined,
  'wake': Icons.alarm,
};

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});
  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  late final Future<List<dynamic>> _future =
      rootBundle.loadString('assets/data/adhkar.json').then((s) => jsonDecode(s) as List<dynamic>);

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text(context.tr('loadFail')));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        return ListView(padding: const EdgeInsets.all(16), children: [
          for (final c in snap.data!.cast<Map<String, dynamic>>())
            SoftCard(
              onTap: () => push(context, AzkarDetail(title: c[lang] as String, items: (c['items'] as List).cast<Map<String, dynamic>>())),
              child: Row(children: [
                Icon(_icons[c['id']], color: kBlue),
                const SizedBox(width: 14),
                Expanded(child: Text(c[lang] as String, style: const TextStyle(fontSize: 17))),
                Text('${(c['items'] as List).length}'),
              ]),
            ),
          SoftCard(
            onTap: () => push(context, const TasbihScreen()),
            child: Row(children: [
              const Icon(Icons.radio_button_checked, color: kBlue),
              const SizedBox(width: 14),
              Text(context.tr('tasbih'), style: const TextStyle(fontSize: 17)),
            ]),
          ),
        ]);
      },
    );
  }
}

class AzkarDetail extends StatefulWidget {
  const AzkarDetail({super.key, required this.title, required this.items});
  final String title;
  final List<Map<String, dynamic>> items;
  @override
  State<AzkarDetail> createState() => _AzkarDetailState();
}

class _AzkarDetailState extends State<AzkarDetail> {
  late final _left = [for (final i in widget.items) i['count'] as int];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        IconButton(
          tooltip: context.tr('reset'),
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(() {
            for (var i = 0; i < _left.length; i++) {
              _left[i] = widget.items[i]['count'] as int;
            }
          }),
        ),
      ]),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: widget.items.length,
        itemBuilder: (context, i) {
          final item = widget.items[i];
          final ref = item['ref'] as String;
          return Opacity(
            opacity: _left[i] == 0 ? 0.45 : 1,
            child: SoftCard(
              onTap: _left[i] == 0
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      setState(() => _left[i]--);
                    },
              child: Column(children: [
                Text(item['text'] as String,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, height: 1.9)),
                if (ref.isNotEmpty) Text(ref, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Chip(label: Text(_left[i] == 0 ? context.tr('done') : '${_left[i]} / ${item['count']}')),
              ]),
            ),
          );
        },
      ),
    );
  }
}
