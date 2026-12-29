import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'adhan_screen.dart';
import 'calendar_screen.dart';
import 'location_screen.dart';
import 'settings_screen.dart';
import 'tasbih_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = <(IconData, String, Widget)>[
      (Icons.calendar_month_outlined, 'calendar', CalendarScreen()),
      (Icons.radio_button_checked, 'tasbih', TasbihScreen()),
      (Icons.volume_up_outlined, 'adhan', AdhanScreen()),
      (Icons.location_city_outlined, 'chooseCity', LocationScreen()),
      (Icons.settings_outlined, 'settings', SettingsScreen()),
    ];
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(context.tr('appName'), textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 36, color: kBlue)),
      for (final (icon, key, page) in items)
        SoftCard(
          onTap: () => push(context, page),
          child: Row(children: [
            Icon(icon, color: kBlue),
            const SizedBox(width: 14),
            Text(context.tr(key), style: const TextStyle(fontSize: 17)),
          ]),
        ),
    ]);
  }
}
