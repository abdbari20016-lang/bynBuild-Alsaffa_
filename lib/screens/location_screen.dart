import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../services/location_service.dart';
import '../widgets/common.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});
  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  String _query = '';
  bool _busy = false;

  Future<void> _auto() async {
    final state = AppScope.of(context);
    setState(() => _busy = true);
    final err = await detectLocation(state);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      Navigator.pop(context);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.tr(err)),
      action: err == 'locForever' || err == 'locOff'
          ? SnackBarAction(
              label: context.tr('openSettings'),
              onPressed: () => err == 'locOff' ? Geolocator.openLocationSettings() : Geolocator.openAppSettings())
          : null,
    ));
  }

  Future<void> _manual() async {
    final state = AppScope.of(context);
    final lat = TextEditingController(text: state.lat?.toString() ?? '');
    final lng = TextEditingController(text: state.lng?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.tr('manual')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (ctl, key) in [(lat, 'lat'), (lng, 'lng')])
            TextField(
              controller: ctl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(labelText: context.tr(key)),
            ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(context.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.tr('save'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final a = double.tryParse(lat.text.trim()), o = double.tryParse(lng.text.trim());
    if (a == null || o == null || a.abs() > 66 || o.abs() > 180) {
      toast(context, context.tr('invalid'));
      return;
    }
    await state.setLocation(a, o);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final q = _query.trim().toLowerCase();
    final list = state.cities.where((c) => c.ar.contains(q) || c.en.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('chooseCity'))),
      body: Column(children: [
        if (_busy) const LinearProgressIndicator(),
        ListTile(leading: const Icon(Icons.my_location), title: Text(context.tr('autoLocate')), onTap: _busy ? null : _auto),
        ListTile(leading: const Icon(Icons.edit_location_alt_outlined), title: Text(context.tr('manual')), subtitle: Text(context.tr('tzNote')), onTap: _manual),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('search')),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(state.lang == 'ar' ? list[i].ar : list[i].en),
              trailing: Text(list[i].country),
              onTap: () async {
                await state.setLocation(list[i].lat, list[i].lng, city: list[i]);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ),
        ),
      ]),
    );
  }
}
