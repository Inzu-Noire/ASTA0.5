
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AstaApp());
}

class AstaApp extends StatelessWidget {
  const AstaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ASTA',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080B16),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7957FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage(this.text, this.isUser);
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<ChatMessage> messages = [
    ChatMessage(
      "Good day, sir. I am ASTA, your personal assistant. How may I help you?",
      false,
    ),
  ];

  void sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add(ChatMessage(text, true));
      controller.clear();
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      String reply;

      final input = text.toLowerCase();

      if (input.contains('hello') || input.contains('hi')) {
        reply = "Hello, sir. It is a pleasure to assist you.";
      } else if (input.contains('your name')) {
        reply = "I am ASTA — Advanced Smart Technology Assistant.";
      } else if (input.contains('time')) {
        reply = "The current time is ${TimeOfDay.now().format(context)}.";
      } else if (input.contains('who are you')) {
        reply = "I am ASTA, your personal digital assistant.";
      } else if (input.contains('thank')) {
        reply = "Always at your service, sir.";
      } else if (input.contains('help')) {
        reply = "Certainly, sir. Tell me what you need help with.";
      } else {
        reply = "I have received your message, sir. My advanced AI brain is not connected yet. That will be our next upgrade.";
      }

      setState(() {
        messages.add(ChatMessage(reply, false));
      });

      Future.delayed(const Duration(milliseconds: 100), () {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    });
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF101626),
        title: const Row(
          children: [
            Icon(Icons.blur_circular, color: Color(0xFF9AAEFF)),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ASTA', style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                )),
                Text('At your service, sir.',
                  style: TextStyle(fontSize: 10, color: Colors.white54)),
              ],
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.circle, color: Colors.green, size: 10),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];

                return Align(
                  alignment: message.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 290),
                    margin: const EdgeInsets.symmetric(vertical: 7),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: message.isUser
                          ? const Color(0xFF5140A8)
                          : const Color(0xFF151E30),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: message.isUser
                            ? const Color(0xFF7965E8)
                            : const Color(0xFF27334A),
                      ),
                    ),
                    child: Text(
                      message.text,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF101626),
              border: Border(
                top: BorderSide(color: Color(0xFF27334A)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    onSubmitted: (_) => sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Message ASTA...',
                      filled: true,
                      fillColor: const Color(0xFF080B16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  backgroundColor: const Color(0xFF7957FF),
                  child: IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
