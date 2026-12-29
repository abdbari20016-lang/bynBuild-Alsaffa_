import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';
import 'adhan_screen.dart';
import 'location_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final i = state.lang == 'ar' ? 0 : 1;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: const Icon(Icons.location_city_outlined),
          title: Text(context.tr('chooseCity')),
          subtitle: Text(state.placeName),
          onTap: () => push(context, const LocationScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.volume_up_outlined),
          title: Text(context.tr('adhan')),
          onTap: () => push(context, const AdhanScreen()),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.notifications_active_outlined),
          title: Text(context.tr('persistentNotification')),
          subtitle: Text(context.tr('persistentNotificationHint')),
          value: state.persistentNotification,
          onChanged: (v) async {
            await state.setValue('persistentNotification', v);
            await state.reschedule();
          },
        ),
        const Divider(),
        Text(context.tr('method')),
        DropdownButton<String>(
          isExpanded: true,
          value: state.method,
          items: [
            DropdownMenuItem(value: 'auto', child: Text(context.tr('auto'))),
            for (final m in methodNames.entries) DropdownMenuItem(value: m.key, child: Text(m.value[i])),
          ],
          onChanged: (v) => state.setValue('method', v, schedule: true),
        ),
        SwitchListTile(
          title: Text(context.tr('asrMadhab')),
          value: state.hanafi,
          onChanged: (v) => state.setValue('hanafi', v, schedule: true),
        ),
        ExpansionTile(title: Text(context.tr('adjust')), children: [
          for (final p in prayerKeys)
            ListTile(
              title: Text(context.tr(p)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: state.adjust(p) > -30 ? () => state.setValue('adj_$p', state.adjust(p) - 1, schedule: true) : null),
                Text('${state.adjust(p)}', textDirection: TextDirection.ltr),
                IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: state.adjust(p) < 30 ? () => state.setValue('adj_$p', state.adjust(p) + 1, schedule: true) : null),
              ]),
            ),
        ]),
        const Divider(),
        Text(context.tr('language')),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'en', label: Text('English'))],
          selected: {state.lang},
          onSelectionChanged: (v) => state.setValue('lang', v.first, schedule: true),
        ),
        const SizedBox(height: 16),
        Text(context.tr('appearance')),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(context.tr('system'))),
            ButtonSegment(value: 1, label: Text(context.tr('light'))),
            ButtonSegment(value: 2, label: Text(context.tr('dark'))),
          ],
          selected: {state.themeMode.index},
          onSelectionChanged: (v) => state.setValue('theme', v.first),
        ),
      ]),
    );
  }
}
