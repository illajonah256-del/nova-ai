import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/chat_message.dart';
import '../services/assistant_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  final service = AssistantService();
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <ChatMessage>[
    ChatMessage(text: 'Hello! I’m NOVA. Tap the microphone or type a message to get started.', isUser: false),
  ];
  bool listening = false, busy = false, speakReplies = true, speechReady = false;
  String partial = '';

  @override
  void initState() { super.initState(); initSpeech(); tts.setLanguage('en-US'); tts.setSpeechRate(0.48); }
  Future<void> initSpeech() async {
    speechReady = await speech.initialize(
      onStatus: (s) { if (s == 'done' || s == 'notListening') { if (mounted) setState(() => listening = false); } },
      onError: (_) { if (mounted) setState(() => listening = false); },
    );
    if (mounted) setState(() {});
  }
  @override
  void dispose() { speech.stop(); tts.stop(); input.dispose(); scroll.dispose(); super.dispose(); }

  Future<void> toggleMic() async {
    if (listening) { await speech.stop(); setState(() => listening = false); return; }
    if (!speechReady) await initSpeech();
    if (!speechReady) { show('Speech recognition is unavailable. Check microphone permission and device speech services.'); return; }
    setState(() { listening = true; partial = ''; });
    await speech.listen(onResult: (r) {
      setState(() { partial = r.recognizedWords; if (r.finalResult) input.text = r.recognizedWords; });
      if (r.finalResult && r.recognizedWords.trim().isNotEmpty) send(r.recognizedWords);
    }, listenFor: const Duration(seconds: 45), pauseFor: const Duration(seconds: 4));
  }
  void show(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> send([String? override]) async {
    final prompt = (override ?? input.text).trim();
    if (prompt.isEmpty || busy) return;
    input.clear();
    setState(() { messages.add(ChatMessage(text: prompt, isUser: true)); busy = true; partial = ''; });
    _scrollDown();
    try {
      final local = await handleShortcut(prompt);
      final answer = local ?? await service.ask(
        prompt: prompt,
        apiKey: widget.prefs.getString('api_key') ?? '',
        baseUrl: widget.prefs.getString('base_url') ?? 'https://api.openai.com/v1',
        model: widget.prefs.getString('model') ?? 'gpt-4o-mini',
      );
      if (!mounted) return;
      setState(() => messages.add(ChatMessage(text: answer, isUser: false)));
      if (speakReplies) await tts.speak(answer);
    } catch (e) {
      if (mounted) setState(() => messages.add(ChatMessage(text: 'I had trouble completing that: $e', isUser: false)));
    } finally { if (mounted) { setState(() => busy = false); _scrollDown(); } }
  }

  Future<String?> handleShortcut(String raw) async {
    final q = raw.toLowerCase().trim();
    if (q == 'stop speaking' || q == 'be quiet') { await tts.stop(); return 'Okay, I stopped speaking.'; }
    if (q.startsWith('search for ') || q.startsWith('google ')) {
      final term = raw.replaceFirst(RegExp(r'^(search for |google )', caseSensitive: false), '');
      await launchUrl(Uri.https('www.google.com', '/search', {'q': term}), mode: LaunchMode.externalApplication);
      return 'I opened a web search for: $term';
    }
    if (q.contains('open camera')) return 'Camera launch is not wired in this starter. Use your phone camera app.';
    if (q.contains('open settings')) {
      await launchUrl(Uri.parse('app-settings:'), mode: LaunchMode.externalApplication).catchError((_) => false);
      return 'I attempted to open device settings. Availability depends on the platform.';
    }
    if (q.contains('open maps')) {
      await launchUrl(Uri.parse('https://maps.google.com'), mode: LaunchMode.externalApplication);
      return 'I opened Maps.';
    }
    if (q.contains('open youtube')) {
      await launchUrl(Uri.parse('https://youtube.com'), mode: LaunchMode.externalApplication);
      return 'I opened YouTube.';
    }
    return null;
  }
  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(children: [Icon(Icons.auto_awesome, color: Color(0xFFB69CFF)), SizedBox(width: 9), Text('NOVA AI', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2))]),
      actions: [
        IconButton(tooltip: speakReplies ? 'Mute replies' : 'Speak replies', onPressed: () => setState(() => speakReplies = !speakReplies), icon: Icon(speakReplies ? Icons.volume_up : Icons.volume_off)),
        IconButton(tooltip: 'Settings', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(prefs: widget.prefs))), icon: const Icon(Icons.settings_outlined)),
      ],
    ),
    body: Column(children: [
      const SizedBox(height: 10),
      Container(width: 112, height: 112, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const RadialGradient(colors: [Color(0xFFB69CFF), Color(0xFF6536C9), Color(0xFF16152F)]), boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(.35), blurRadius: 35, spreadRadius: 5)]), child: const Icon(Icons.graphic_eq, size: 52, color: Colors.white)),
      const SizedBox(height: 8),
      Text(listening ? 'Listening…' : busy ? 'Thinking…' : 'How can I help?', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
      if (partial.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(partial, style: const TextStyle(color: Color(0xFFB69CFF)))),
      const SizedBox(height: 8),
      Expanded(child: ListView.builder(controller: scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12), itemCount: messages.length, itemBuilder: (_, i) {
        final m = messages[i];
        return Align(alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft, child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
          margin: const EdgeInsets.symmetric(vertical: 5), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: m.isUser ? const Color(0xFF5936A8) : const Color(0xFF191C2E), borderRadius: BorderRadius.circular(18)),
          child: Text(m.text, style: const TextStyle(fontSize: 15, height: 1.35)),
        ));
      })),
      if (busy) const LinearProgressIndicator(minHeight: 2),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        IconButton.filledTonal(onPressed: toggleMic, icon: Icon(listening ? Icons.stop : Icons.mic), tooltip: 'Voice input'),
        const SizedBox(width: 8),
        Expanded(child: TextField(controller: input, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'Ask NOVA anything…', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: busy ? null : () => send(), icon: const Icon(Icons.arrow_upward), tooltip: 'Send'),
      ]))),
    ]),
  );
}
