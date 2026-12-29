import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/quran_repository.dart';
import '../widgets/common.dart';

class SurahScreen extends StatefulWidget {
  const SurahScreen({super.key, required this.surah, this.initialAyah = 1});
  final Surah surah;
  final int initialAyah;
  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  final _player = AudioPlayer();
  final _keys = <int, GlobalKey>{};
  final _listKey = GlobalKey();
  final _centerKey = GlobalKey();
  late AppState _state;
  int? _playing;
  int _session = 0; // invalidates older playback loops
  late int _top = widget.initialAyah;

  Surah get s => widget.surah;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.of(context);
  }

  @override
  void dispose() {
    _session++;
    _state.prefs.setString('lastRead', '${s.number}:$_top');
    _player.dispose();
    super.dispose();
  }

  Future<void> _playFrom(int start) async {
    final session = ++_session;
    try {
      for (var a = start; a <= s.ayahs.length; a++) {
        if (session != _session || !mounted) return;
        setState(() => _playing = a);
        final ctx = _keys[a]?.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.2);
        await _player.stop();
        if (session != _session) return;
        await _player.setUrl(ayahAudioUrl(_state.reciter, s.number, a)).timeout(const Duration(seconds: 25));
        if (session != _session) return;
        await _player.play(); // completes when the ayah ends
      }
    } catch (e) {
      debugPrint('audio: $e');
      if (mounted && session == _session) toast(context, context.tr('audioFail'));
    }
    if (mounted && session == _session) setState(() => _playing = null);
  }

  void _stop() {
    _session++;
    _player.stop();
    setState(() => _playing = null);
  }

  /// Records the first ayah still visible at the top of the viewport.
  void _trackPosition() {
    final box = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final visible = <int>[];
    for (final e in _keys.entries) {
      final r = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (r != null && r.attached && r.localToGlobal(Offset.zero).dy + r.size.height > top + 8) visible.add(e.key);
    }
    if (visible.isEmpty) return;
    visible.sort();
    _top = visible.first;
    _state.prefs.setString('lastRead', '${s.number}:$_top');
  }

  Future<void> _menu(int a) async {
    final marks = _state.prefs.getStringList('bookmarks') ?? [];
    final id = '${s.number}:$a';
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.play_arrow),
            title: Text(context.tr('play')),
            onTap: () {
              Navigator.pop(sheet);
              _playFrom(a);
            },
          ),
          ListTile(
            leading: Icon(marks.contains(id) ? Icons.bookmark : Icons.bookmark_add_outlined),
            title: Text(context.tr('bookmark')),
            onTap: () async {
              Navigator.pop(sheet);
              marks.contains(id) ? marks.remove(id) : marks.add(id);
              await _state.prefs.setStringList('bookmarks', marks);
              if (mounted) setState(() {});
            },
          ),
          ListTile(
            leading: const Icon(Icons.push_pin_outlined),
            title: Text(context.tr('saveHere')),
            onTap: () {
              Navigator.pop(sheet);
              _top = a;
              _state.prefs.setString('lastRead', '${s.number}:$a');
              toast(context, context.tr('saved'));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy),
            title: Text(context.tr('copy')),
            onTap: () {
              Navigator.pop(sheet);
              Clipboard.setData(ClipboardData(text: '${s.ayahs[a - 1]} [${s.name}: $a]'));
            },
          ),
        ]),
      ),
    );
  }

  Widget _ayah(int a) {
    final marked = (_state.prefs.getStringList('bookmarks') ?? []).contains('${s.number}:$a');
    return KeyedSubtree(
      key: _keys.putIfAbsent(a, GlobalKey.new),
      child: SoftCard(
        highlight: _playing == a,
        onTap: () => _menu(a),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.ayahs[a - 1],
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              style: TextStyle(fontFamily: 'AmiriQuran', fontFamilyFallback: const ['Amiri'], fontSize: _state.fontSize, height: 2.1)),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (marked) const Icon(Icons.bookmark, size: 18, color: kBlue),
            Text(' ﴿$a﴾', style: const TextStyle(color: kBlue)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.initialAyah.clamp(1, s.ayahs.length);
    final header = Column(children: [
      DropdownButton<String>(
        isExpanded: true,
        value: _state.reciter,
        items: [
          for (final r in reciters.entries)
            DropdownMenuItem(value: r.key, child: Text(r.value[_state.lang == 'ar' ? 0 : 1])),
        ],
        onChanged: (v) {
          _stop();
          _state.setValue('reciter', v);
        },
      ),
      Row(children: [
        Text(context.tr('fontSize')),
        Expanded(
          child: Slider(min: 20, max: 44, value: _state.fontSize, onChanged: (v) => _state.setValue('fontSize', v)),
        ),
      ]),
      if (s.number != 1 && s.number != 9)
        const Text('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
            textDirection: TextDirection.rtl, style: TextStyle(fontFamily: 'AmiriQuran', fontSize: 28, height: 2)),
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(_state.lang == 'ar' ? 'سورة ${s.name}' : s.en)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _playing == null ? _playFrom(_top) : _stop(),
        icon: Icon(_playing == null ? Icons.play_arrow : Icons.stop),
        label: Text(context.tr(_playing == null ? 'play' : 'stop')),
      ),
      body: NotificationListener<ScrollEndNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical) _trackPosition();
          return false;
        },
        // `center` opens the list exactly at the saved ayah without measuring.
        child: CustomScrollView(key: _listKey, center: _centerKey, slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => i < start - 1 ? _ayah(start - 1 - i) : Padding(padding: const EdgeInsets.only(top: 8), child: header),
                childCount: start,
              ),
            ),
          ),
          SliverPadding(
            key: _centerKey,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((_, i) => _ayah(start + i), childCount: s.ayahs.length - start + 1),
            ),
          ),
        ]),
      ),
    );
  }
}
