import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AstaApp());
}

const Color bg = Color(0xFF0B1020);
const Color panel = Color(0xFF151D32);
const Color accent = Color(0xFF8292FF);

class AstaApp extends StatelessWidget {
  const AstaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ASTA',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    ),
    home: const AstaHome(),
  );
}

class ChatLine {
  final String text;
  final bool mine;
  final DateTime time;
  ChatLine(this.text, this.mine, this.time);
  Map<String, dynamic> toJson() => {'text': text, 'mine': mine, 'time': time.toIso8601String()};
  factory ChatLine.fromJson(Map<String, dynamic> j) => ChatLine(
    j['text'] ?? '',
    j['mine'] ?? false,
    DateTime.tryParse(j['time'] ?? '') ?? DateTime.now(),
  );
}

class TaskItem {
  String title;
  String priority;
  bool done;
  TaskItem(this.title, this.priority, this.done);
  Map<String, dynamic> toJson() => {'title': title, 'priority': priority, 'done': done};
  factory TaskItem.fromJson(Map<String, dynamic> j) =>
      TaskItem(j['title'] ?? '', j['priority'] ?? 'Normal', j['done'] ?? false);
}

class AstaHome extends StatefulWidget {
  const AstaHome({super.key});
  @override
  State<AstaHome> createState() => _AstaHomeState();
}

class _AstaHomeState extends State<AstaHome> {
  int page = 0;
  bool loading = true;
  bool listening = false;
  bool speechReady = false;
  bool speakReplies = false;
  final message = TextEditingController();
  final taskText = TextEditingController();
  final noteText = TextEditingController();
  final listScroll = ScrollController();
  final recognizer = stt.SpeechToText();
  final speaker = FlutterTts();
  List<ChatLine> chat = [];
  List<TaskItem> tasks = [];
  List<String> notes = [];

  @override
  void initState() {
    super.initState();
    _load();
    _setupVoice();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawChat = jsonDecode(prefs.getString('chat') ?? '[]') as List;
    final rawTasks = jsonDecode(prefs.getString('tasks') ?? '[]') as List;
    if (!mounted) return;
    setState(() {
      chat = rawChat.map((e) => ChatLine.fromJson(Map<String, dynamic>.from(e))).toList();
      tasks = rawTasks.map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e))).toList();
      notes = prefs.getStringList('notes') ?? [];
      if (chat.isEmpty) {
        chat.add(ChatLine('Good day. I am ASTA. How may I assist you?', false, DateTime.now()));
      }
      loading = false;
    });
    await _saveChat();
  }

  Future<void> _saveChat() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chat', jsonEncode(chat.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tasks', jsonEncode(tasks.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('notes', notes);
  }

  Future<void> _setupVoice() async {
    speechReady = await recognizer.initialize(
      onStatus: (status) {
        if (mounted) setState(() => listening = status == 'listening');
      },
      onError: (_) {
        if (mounted) setState(() => listening = false);
      },
    );
    await speaker.setLanguage('en-US');
    await speaker.setSpeechRate(0.46);
    await speaker.setPitch(0.85);
    if (mounted) setState(() {});
  }

  String _reply(String text) {
    final q = text.toLowerCase().trim();
    if (q == 'hi' || q == 'hey' || q.contains('hello')) {
      return 'Greetings. ASTA is at your service.';
    }
    if (q.contains('who are you') || q.contains('your name')) {
      return 'I am ASTA — Advanced Smart Technology Assistant.';
    }
    if (q.contains('time')) {
      return 'The time is ${DateFormat('h:mm a').format(DateTime.now())}.';
    }
    if (q.contains('date') || q.contains('today')) {
      return 'Today is ${DateFormat('EEEE, d MMMM y').format(DateTime.now())}.';
    }
    if (q.contains('task')) {
      return 'You have ${tasks.where((task) => !task.done).length} pending task(s). Open Tasks to manage them.';
    }
    if (q.contains('thank')) {
      return 'You are most welcome. It is my pleasure to assist.';
    }
    if (q.contains('help')) {
      return 'I can answer a few basic questions offline, keep notes, manage tasks, and speak replies. My current brain is rule-based, not a full AI model yet.';
    }
    if (q.contains('good night')) {
      return 'Good night. Rest well. I will be here when you return.';
    }
    return 'I understand. My offline knowledge is limited for now. A connected AI brain can be added in a later upgrade.';
  }

  Future<void> _send() async {
    final text = message.text.trim();
    if (text.isEmpty) return;
    message.clear();
    setState(() => chat.add(ChatLine(text, true, DateTime.now())));
    await _saveChat();
    final answer = _reply(text);
    if (!mounted) return;
    setState(() => chat.add(ChatLine(answer, false, DateTime.now())));
    await _saveChat();
    if (speakReplies) await speaker.speak(answer);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (listScroll.hasClients) {
        listScroll.animateTo(
          listScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _listen() async {
    if (listening) {
      await recognizer.stop();
      return;
    }
    if (!speechReady) await _setupVoice();
    if (!speechReady) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition is unavailable on this phone.')),
        );
      }
      return;
    }
    await recognizer.listen(onResult: (result) {
      if (mounted) setState(() => message.text = result.recognizedWords);
    });
  }

  Future<void> _addTask() async {
    final value = taskText.text.trim();
    if (value.isEmpty) return;
    setState(() {
      tasks.insert(0, TaskItem(value, 'Normal', false));
      taskText.clear();
    });
    await _saveTasks();
  }

  Future<void> _addNote() async {
    final value = noteText.text.trim();
    if (value.isEmpty) return;
    setState(() {
      notes.insert(0, value);
      noteText.clear();
    });
    await _saveNotes();
  }

  @override
  void dispose() {
    message.dispose();
    taskText.dispose();
    noteText.dispose();
    listScroll.dispose();
    recognizer.stop();
    speaker.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final views = [_chatPage(), _tasksPage(), _notesPage(), _settingsPage()];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          CircleAvatar(backgroundColor: accent, child: Icon(Icons.bolt, color: Colors.white)),
          SizedBox(width: 10),
          Text('ASTA', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        ]),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: Text('V0.5', style: TextStyle(color: Colors.white54))),
          ),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : views[page],
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (value) => setState(() => page = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.bookmark_outline), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _chatPage() => Column(children: [
    Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
      child: const Row(children: [
        Icon(Icons.circle, color: Colors.greenAccent, size: 10),
        SizedBox(width: 8),
        Expanded(child: Text('Ready to assist · Offline mode', style: TextStyle(color: Colors.white70))),
      ]),
    ),
    Expanded(
      child: ListView.builder(
        controller: listScroll,
        padding: const EdgeInsets.all(14),
        itemCount: chat.length,
        itemBuilder: (context, index) {
          final item = chat[index];
          return Align(
            alignment: item.mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 310),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: item.mine ? const Color(0xFF303D70) : panel,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.text),
                const SizedBox(height: 5),
                Text(DateFormat('h:mm a').format(item.time),
                  style: const TextStyle(fontSize: 10, color: Colors.white38)),
              ]),
            ),
          );
        },
      ),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      child: Row(children: [
        IconButton(
          onPressed: _listen,
          icon: Icon(listening ? Icons.mic : Icons.mic_none,
            color: listening ? Colors.redAccent : accent),
        ),
        Expanded(
          child: TextField(
            controller: message,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: const InputDecoration(
              hintText: 'Message ASTA...',
              contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
      ]),
    ),
  ]);

  Widget _tasksPage() {
    final pending = tasks.where((task) => !task.done).length;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your tasks', style: Theme.of(context).textTheme.headlineMedium),
        Text('$pending pending · ${tasks.length - pending} completed',
          style: const TextStyle(color: Colors.white60)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: TextField(
              controller: taskText,
              onSubmitted: (_) => _addTask(),
              decoration: const InputDecoration(hintText: 'Add a task...'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _addTask, icon: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: tasks.isEmpty
            ? const Center(child: Text('No tasks yet. Add one above.'))
            : ListView.builder(
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  return Card(
                    color: panel,
                    child: ListTile(
                      leading: Checkbox(
                        value: task.done,
                        onChanged: (value) async {
                          setState(() => task.done = value ?? false);
                          await _saveTasks();
                        },
                      ),
                      title: Text(task.title,
                        style: TextStyle(decoration: task.done ? TextDecoration.lineThrough : null)),
                      subtitle: Text('${task.priority} priority'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) async {
                          setState(() => task.priority = value);
                          await _saveTasks();
                        },
                        itemBuilder: (_) => ['Low', 'Normal', 'High']
                          .map((value) => PopupMenuItem(value: value, child: Text('$value priority')))
                          .toList(),
                        icon: const Icon(Icons.more_vert),
                      ),
                      onLongPress: () async {
                        setState(() => tasks.removeAt(index));
                        await _saveTasks();
                      },
                    ),
                  );
                },
              ),
        ),
        const Text('Long-press a task to delete it. Use the menu to set priority.',
          style: TextStyle(color: Colors.white38, fontSize: 12)),
      ]),
    );
  }

  Widget _notesPage() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Personal notes', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 6),
      const Text('Notes are stored locally on this phone.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 14),
      TextField(
        controller: noteText,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(hintText: 'Write a note...'),
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(onPressed: _addNote, icon: const Icon(Icons.save), label: const Text('Save note')),
      ),
      const Divider(height: 24),
      Expanded(
        child: notes.isEmpty
          ? const Center(child: Text('No saved notes yet.'))
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) => Card(
                color: panel,
                child: ListTile(
                  title: Text(notes[index]),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      setState(() => notes.removeAt(index));
                      await _saveNotes();
                    },
                  ),
                ),
              ),
            ),
      ),
    ]),
  );

  Widget _settingsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 12),
    Card(
      color: panel,
      child: SwitchListTile(
        value: speakReplies,
        onChanged: (value) => setState(() => speakReplies = value),
        title: const Text('Speak ASTA replies'),
        subtitle: const Text('Uses the Android system text-to-speech voice.'),
        secondary: const Icon(Icons.volume_up),
      ),
    ),
    Card(
      color: panel,
      child: ListTile(
        leading: const Icon(Icons.mic),
        title: const Text('Speech recognition'),
        subtitle: Text(speechReady ? 'Available' : 'Unavailable or not initialized'),
        trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: _setupVoice),
      ),
    ),
    Card(
      color: panel,
      child: ListTile(
        leading: const Icon(Icons.delete_sweep_outlined),
        title: const Text('Clear chat history'),
        subtitle: const Text('Tasks and notes will remain.'),
        onTap: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Clear chat history?'),
              content: const Text('This cannot be undone.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
              ],
            ),
          );
          if (confirmed == true) {
            setState(() => chat = [ChatLine('Chat history cleared. I am ready.', false, DateTime.now())]);
            await _saveChat();
          }
        },
      ),
    ),
    const SizedBox(height: 20),
    const Center(
      child: Text('ASTA · Advanced Smart Technology Assistant\nVersion 0.5',
        textAlign: TextAlign.center, style: TextStyle(color: Colors.white38)),
    ),
  ]);
}
