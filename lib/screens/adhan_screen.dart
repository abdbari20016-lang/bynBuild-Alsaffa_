import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../services/muezzins.dart';
import '../services/native.dart';
import '../widgets/common.dart';

class AdhanScreen extends StatefulWidget {
  const AdhanScreen({super.key});
  @override
  State<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends State<AdhanScreen> with WidgetsBindingObserver {
  final _player = AudioPlayer();
  Map<String, bool> _status = {};
  String? _busy, _previewing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final s = await Native.status();
      if (mounted) setState(() => _status = s);
    } catch (e) {
      debugPrint('status: $e');
    }
  }

  Future<void> _preview(String path, String id) async {
    try {
      await _player.stop();
      if (_previewing == id) {
        setState(() => _previewing = null);
        return;
      }
      setState(() => _previewing = id);
      await _player.setFilePath(path);
      await _player.play();
    } catch (e) {
      if (mounted) toast(context, context.tr('audioFail'));
    }
    if (mounted && _previewing == id && !_player.playing) setState(() => _previewing = null);
  }

  Future<void> _download(AppState state, Muezzin m) async {
    setState(() => _busy = m.id);
    try {
      await downloadMuezzin(state, m);
    } catch (e) {
      debugPrint('download: $e');
      if (mounted) toast(context, context.tr('downloadFail'));
    }
    if (mounted) setState(() => _busy = null);
  }

  Future<void> _pick(AppState state) async {
    try {
      final path = await Native.pickAudio();
      if (path == null) return;
      await state.setValue('path_custom', path, schedule: true);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) toast(context, context.tr('audioFail'));
    }
  }

  Widget _permission(String key, String label) => ListTile(
        leading: Icon(_status[key] == true ? Icons.check_circle : Icons.error_outline,
            color: _status[key] == true ? Colors.green : Colors.orange),
        title: Text(context.tr(label)),
        subtitle: Text(context.tr(_status[key] == true ? 'granted' : 'notGranted')),
        onTap: () async {
          try {
            if (key == 'notifications' && await Native.requestNotifications()) {
              await _refresh();
              return;
            }
            await Native.openSettings(key);
          } catch (e) {
            debugPrint('settings: $e');
          }
        },
      );

  Widget _voicePicker(AppState state, String prefKey, String current) {
    final i = state.lang == 'ar' ? 0 : 1;
    final options = <String, String>{
      'none': context.tr('none'),
      for (final m in muezzins)
        if (isDownloaded(state, m.id)) m.id: [m.ar, m.en][i],
      if (isDownloaded(state, 'custom')) 'custom': state.prefs.getString('path_custom')!.split('/').last,
    };
    return ListTile(
      title: Text(context.tr(prefKey)),
      subtitle: DropdownButton<String>(
        isExpanded: true,
        value: options.containsKey(current) ? current : 'none',
        items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(o.value, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => state.setValue(prefKey, v, schedule: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final i = state.lang == 'ar' ? 0 : 1;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('adhan'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (Platform.isIOS) SoftCard(highlight: true, child: Text(context.tr('iosNote'))),
        Text(context.tr('perms'), style: const TextStyle(fontSize: 18)),
        _permission('notifications', 'permNotif'),
        if (Platform.isAndroid) _permission('exact', 'permExact'),
        if (Platform.isAndroid) _permission('battery', 'permBattery'),
        const Divider(),
        for (final p in prayerKeys)
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              Expanded(child: Text(context.tr(p))),
              Text(context.tr('notify'), style: Theme.of(context).textTheme.bodySmall),
              Switch(value: state.notify(p), onChanged: (v) => state.setValue('notify_$p', v, schedule: true)),
              Text(context.tr('sound'), style: Theme.of(context).textTheme.bodySmall),
              Switch(value: state.sound(p), onChanged: (v) => state.setValue('sound_$p', v, schedule: true)),
            ]),
          ),
        if (Platform.isAndroid)
          SwitchListTile(
            title: Text(context.tr('silent')),
            value: state.respectSilent,
            onChanged: (v) => state.setValue('respectSilent', v, schedule: true),
          ),
        _voicePicker(state, 'voice', state.voice),
        _voicePicker(state, 'fajrVoice', state.fajrVoice),
        const Divider(),
        for (final m in muezzins)
          ListTile(
            title: Text([m.ar, m.en][i]),
            trailing: _busy == m.id
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : isDownloaded(state, m.id)
                    ? IconButton(
                        tooltip: context.tr('preview'),
                        icon: Icon(_previewing == m.id ? Icons.stop_circle_outlined : Icons.play_circle_outline),
                        onPressed: () => _preview(state.prefs.getString('path_${m.id}')!, m.id),
                      )
                    : IconButton(
                        tooltip: context.tr('download'),
                        icon: const Icon(Icons.download_outlined),
                        onPressed: _busy == null ? () => _download(state, m) : null,
                      ),
          ),
        if (Platform.isAndroid)
          OutlinedButton.icon(onPressed: () => _pick(state), icon: const Icon(Icons.audio_file_outlined), label: Text(context.tr('pickFile'))),
        const SizedBox(height: 8),
        FilledButton.icon(
          icon: const Icon(Icons.notifications_active_outlined),
          label: Text(context.tr('testAlert')),
          onPressed: () async {
            try {
              await Native.testAlarm({
                'id': 999,
                'time': DateTime.now().millisecondsSinceEpoch + 10000,
                'title': '${context.tr('timeFor')} ${context.tr('dhuhr')}',
                'body': context.tr('appName'),
                'notify': true,
                'sound': true,
                'path': state.voicePath(false),
              }, stopLabel: context.tr('stop'));
            } catch (e) {
              if (mounted) toast(context, context.tr('scheduleFail'));
            }
          },
        ),
        TextButton.icon(onPressed: () => Native.stopAdhan(), icon: const Icon(Icons.stop), label: Text(context.tr('stop'))),
      ]),
    );
  }
}
