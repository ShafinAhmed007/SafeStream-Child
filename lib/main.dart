import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';

const BASE = "https://consentstreambridge--arinisshafin.replit.app";
const WS = "wss://consentstreambridge--arinisshafin.replit.app/ws";

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: PairScreen());
  }
}

class PairScreen extends StatefulWidget {
  const PairScreen({super.key});
  @override
  State<PairScreen> createState() => _PairScreenState();
}

class _PairScreenState extends State<PairScreen> {
  final codeCtrl = TextEditingController();
  final deviceId = const Uuid().v4();
  String status = "Enter pairing code";

  Future<void> pair() async {
    final res = await http.post(Uri.parse("$BASE/pair/confirm"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"code": codeCtrl.text.trim(), "deviceId": deviceId}));
    if (res.statusCode == 200) {
      setState(() => status = "Paired. Connecting...");
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => StreamScreen(deviceId)));
    } else {
      setState(() => status = "Pairing failed");
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text("SafeStream Child")),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text("Device ID: $deviceId"),
            TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: "Pairing Code")),
            ElevatedButton(onPressed: pair, child: const Text("Pair")),
            Text(status)
          ]),
        ),
      );
}

class StreamScreen extends StatefulWidget {
  final String deviceId;
  const StreamScreen(this.deviceId, {super.key});
  @override
  State<StreamScreen> createState() => _StreamScreenState();
}

class _StreamScreenState extends State<StreamScreen> {
  late WebSocketChannel ch;
  String log = "Waiting for commands...";

  @override
  void initState() {
    super.initState();
    ch = WebSocketChannel.connect(Uri.parse(WS));
    ch.sink.add(jsonEncode({"type": "HELLO", "role": "device", "deviceId": widget.deviceId}));
    ch.stream.listen((m) {
      final msg = jsonDecode(m);
      setState(() => log = "Command: ${msg['command'] ?? msg['type']}");
    });
  }

  @override
  void dispose() {
    ch.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text("Connected")),
      body: Center(child: Text(log)));
}
