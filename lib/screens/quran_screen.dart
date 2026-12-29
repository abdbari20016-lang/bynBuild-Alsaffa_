import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../services/quran_repository.dart';
import '../widgets/common.dart';
import 'surah_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  late final Future<List<Surah>> _future = loadQuran();
  String _query = '';

  String _normalize(String s) => s.replaceAll(RegExp('[أإآٱ]'), 'ا').replaceAll(RegExp('[\u064B-\u065F\u0670]'), '').toLowerCase();

  Future<void> _open(Surah s, int ayah) async {
    await push(context, SurahScreen(surah: s, initialAyah: ayah));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return FutureBuilder<List<Surah>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text(context.tr('loadFail')));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final all = snap.data!;
        final q = _normalize(_query.trim());
        final list = all.where((s) => _normalize(s.name).contains(q) || _normalize(s.en).contains(q) || '${s.number}' == q).toList();
        final last = state.prefs.getString('lastRead')?.split(':').map(int.parse).toList();
        final marks = (state.prefs.getStringList('bookmarks') ?? []).map((m) => m.split(':').map(int.parse).toList()).toList();
        return DefaultTabController(
          length: 2,
          child: Column(children: [
            TabBar(tabs: [Tab(text: context.tr('surahs')), Tab(text: context.tr('bookmarks'))]),
            Expanded(
              child: TabBarView(children: [
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length + 2,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return TextField(
                        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('search')),
                        onChanged: (v) => setState(() => _query = v),
                      );
                    }
                    if (i == 1) {
                      if (last == null) return const SizedBox.shrink();
                      return SoftCard(
                        highlight: true,
                        onTap: () => _open(all[last[0] - 1], last[1]),
                        child: Text('${context.tr('lastRead')}: ${all[last[0] - 1].name} - ${context.tr('ayah')} ${last[1]}'),
                      );
                    }
                    final s = list[i - 2];
                    return SoftCard(
                      onTap: () => _open(s, 1),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(children: [
                        CircleAvatar(radius: 17, child: Text('${s.number}', style: const TextStyle(fontSize: 12))),
                        const SizedBox(width: 12),
                        Expanded(child: Text(state.lang == 'ar' ? s.name : s.en, style: const TextStyle(fontSize: 18, fontFamily: 'Amiri'))),
                        Text('${s.ayahs.length} ${context.tr('ayahs')}', style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    );
                  },
                ),
                marks.isEmpty
                    ? Center(child: Text(context.tr('noBookmarks')))
                    : ListView(padding: const EdgeInsets.all(12), children: [
                        for (final m in marks)
                          SoftCard(
                            onTap: () => _open(all[m[0] - 1], m[1]),
                            child: Row(children: [
                              Expanded(child: Text('${all[m[0] - 1].name} - ${context.tr('ayah')} ${m[1]}')),
                              IconButton(
                                tooltip: context.tr('bookmark'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  final l = state.prefs.getStringList('bookmarks') ?? [];
                                  l.remove('${m[0]}:${m[1]}');
                                  await state.prefs.setStringList('bookmarks', l);
                                  if (mounted) setState(() {});
                                },
                              ),
                            ]),
                          ),
                      ]),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
