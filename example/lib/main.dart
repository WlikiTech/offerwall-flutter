import 'dart:convert';
import 'dart:io' show Platform;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:rewardrail_offerwall/rewardrail_offerwall.dart';

import 'demo_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String startup;
  try {
    await Rewardrail.init(
      DemoConfig.placementKey,
      options: OfferwallOptions(
        loaderBackgroundColor: const Color(0xFFF5F3FF),
        endpoint: DemoConfig.endpoint.isEmpty ? null : DemoConfig.endpoint,
      ),
    );
    startup = 'init ok';
  } on RewardrailError catch (e) {
    startup = 'init failed: ${e.code.name} · ${e.message}';
  }
  runApp(ExampleApp(startup: startup));
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.startup});

  final String startup;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rewardrail example',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6D28D9), useMaterial3: true),
      home: EarnScreen(startup: startup),
    );
  }
}

/// One screen: a user id, "Open offerwall", and every callback written below it.
class EarnScreen extends StatefulWidget {
  const EarnScreen({super.key, required this.startup});

  final String startup;

  @override
  State<EarnScreen> createState() => _EarnScreenState();
}

class _EarnScreenState extends State<EarnScreen> {
  final _userId = TextEditingController(text: 'sample-user-1');
  final _log = <String>[];
  bool _adConsent = false;

  @override
  void initState() {
    super.initState();
    _log
      ..add(_stamp('plugin ${Rewardrail.version} · ${DemoConfig.endpoint.isEmpty ? 'production endpoint' : DemoConfig.endpoint}'))
      ..add(_stamp(widget.startup));
  }

  @override
  void dispose() {
    _userId.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      if (Platform.isAndroid) await Rewardrail.setAdvertisingIdConsent(_adConsent);
      final link = _signOnYourServer(_userId.text.trim());
      await Rewardrail.setUser(link.userId, link.timestamp, link.signature);
    } on RewardrailError catch (e) {
      _write('setUser failed: ${e.code.name} · ${e.message}');
      return;
    }
    await Rewardrail.showOfferwall(
      onShowed: () => _write('showed'),
      onOfferStarted: (offerId) => _write('offer started: $offerId'),
      onClosed: () => _write("closed: refresh the user's coins from your server"),
      onFailed: (error) => _write('failed: ${error.code.name} · ${error.message}'),
    );
  }

  /// DEMO ONLY. A real app asks its own server for this: the app secret must
  /// never be inside an app.
  /// signature = HMAC-SHA256(placementKey|userId|timestamp, secret)
  ({String userId, int timestamp, String signature}) _signOnYourServer(String userId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final hmac = Hmac(sha256, utf8.encode(DemoConfig.secret));
    final signature = hmac.convert(utf8.encode('${DemoConfig.placementKey}|$userId|$timestamp')).toString();
    return (userId: userId, timestamp: timestamp, signature: signature);
  }

  void _write(String line) {
    if (mounted) setState(() => _log.add(_stamp(line)));
  }

  static String _stamp(String line) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}  $line';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rewardrail example')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _userId,
            decoration: const InputDecoration(labelText: 'User id', border: OutlineInputBorder()),
          ),
          if (Platform.isAndroid)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _adConsent,
              onChanged: (v) => setState(() => _adConsent = v ?? false),
              title: const Text('User allowed personalised ads'),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _open, child: const Text('Open offerwall')),
          const SizedBox(height: 16),
          for (final line in _log)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(line, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
