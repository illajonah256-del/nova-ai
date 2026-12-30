import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController keyController, baseController, modelController;
  bool saved = false;
  @override
  void initState() {
    super.initState();
    keyController = TextEditingController(text: widget.prefs.getString('api_key') ?? '');
    baseController = TextEditingController(text: widget.prefs.getString('base_url') ?? 'https://api.openai.com/v1');
    modelController = TextEditingController(text: widget.prefs.getString('model') ?? 'gpt-4o-mini');
  }
  @override
  void dispose() { keyController.dispose(); baseController.dispose(); modelController.dispose(); super.dispose(); }
  Future<void> save() async {
    await widget.prefs.setString('api_key', keyController.text.trim());
    await widget.prefs.setString('base_url', baseController.text.trim());
    await widget.prefs.setString('model', modelController.text.trim());
    setState(() => saved = true);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('NOVA settings')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('AI connection', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Use an OpenAI-compatible chat-completions endpoint. A key is optional for voice input, speech output and shortcuts.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 20),
      TextField(controller: baseController, decoration: const InputDecoration(labelText: 'API base URL')),
      const SizedBox(height: 12),
      TextField(controller: modelController, decoration: const InputDecoration(labelText: 'Model')),
      const SizedBox(height: 12),
      TextField(controller: keyController, obscureText: true, decoration: const InputDecoration(labelText: 'API key')),
      const SizedBox(height: 8),
      const Text('Security: this starter stores the key locally. For a public release, use a secured backend instead of embedding a shared key in the app.', style: TextStyle(color: Colors.amberAccent, fontSize: 12)),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Save settings')),
      if (saved) const Padding(padding: EdgeInsets.only(top: 12), child: Text('Settings saved on this device.', style: TextStyle(color: Colors.greenAccent))),
    ]),
  );
}
