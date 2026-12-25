import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

// Cloudflare server manzilingizni shu yerga yozing
const server = 'https://jonibekai.jonibekalimboyev729.workers.dev';

void main() => runApp(MaterialApp(
      title: 'Jonibek.AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF3F6E5A)),
      darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF3F6E5A), brightness: Brightness.dark),
      home: const Chat(),
    ));

class Message {
  Message(this.mine, this.text, [this.image, this.mime]);
  final bool mine;
  final String text;
  final List<int>? image;
  final String? mime;

  Map<String, dynamic> toJson() => {
        'role': mine ? 'user' : 'model',
        'parts': [
          if (image != null) {'inlineData': {'mimeType': mime, 'data': base64Encode(image!)}},
          {'text': text}
        ]
      };
}

class Chat extends StatefulWidget {
  const Chat({super.key});
  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  final messages = <Message>[];
  List<int>? image;
  String mime = 'image/jpeg';
  bool busy = false;
  String error = '';

  Future<void> pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    final name = f.name.toLowerCase();
    setState(() {
      image = bytes;
      mime = name.endsWith('.png') ? 'image/png' : name.endsWith('.webp') ? 'image/webp' : 'image/jpeg';
    });
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (busy || (text.isEmpty && image == null)) return;
    final sent = Message(true, text.isEmpty ? 'Bu rasmni tushuntir' : text, image, mime);
    setState(() {
      messages.add(sent);
      input.clear();
      image = null;
      busy = true;
      error = '';
    });
    try {
      final recent = messages.length > 9 ? messages.sublist(messages.length - 9) : messages;
      final r = await http
          .post(Uri.parse(server),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'contents': recent, 'time': '${DateTime.now()} ${DateTime.now().timeZoneName}'}))
          .timeout(const Duration(seconds: 90));
      if (r.statusCode != 200) throw 'Server xatosi ${r.statusCode}';
      messages.add(Message(false, jsonDecode(utf8.decode(r.bodyBytes))['text']));
    } catch (e) {
      messages.remove(sent);
      input.text = text;
      image = sent.image;
      error = '$e';
    }
    setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Jonibek.AI'), actions: [
        IconButton(
            tooltip: 'Yangi suhbat',
            onPressed: busy ? null : () => setState(messages.clear),
            icon: const Icon(Icons.edit_square))
      ]),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(children: [
              Expanded(
                child: messages.isEmpty
                    ? const Center(child: Text('Bugun nimani o\'rganamiz?', style: TextStyle(fontSize: 24)))
                    : ListView(reverse: true, padding: const EdgeInsets.all(16), children: [
                        for (final m in messages.reversed)
                          Align(
                            alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: EdgeInsets.all(m.mine ? 12 : 0),
                              decoration: BoxDecoration(
                                  color: m.mine ? colors.surfaceContainerHighest : null,
                                  borderRadius: BorderRadius.circular(18)),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                if (m.image != null)
                                  Image.memory(Uint8List.fromList(m.image!), height: 180),
                                SelectableText(m.text, style: const TextStyle(fontSize: 16, height: 1.5)),
                              ]),
                            ),
                          ),
                      ]),
              ),
              if (busy) const LinearProgressIndicator(),
              if (error.isNotEmpty) Text(error),
              if (image != null)
                InputChip(label: const Text('Rasm tanlandi'), onDeleted: () => setState(() => image = null)),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: input,
                  minLines: 1,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Jonibek.AI ga yozing',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    prefixIcon: IconButton(onPressed: pick, icon: const Icon(Icons.add_photo_alternate)),
                    suffixIcon: IconButton(onPressed: send, icon: const Icon(Icons.arrow_upward)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
