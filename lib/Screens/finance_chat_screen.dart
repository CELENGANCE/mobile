import 'package:flutter/material.dart';

import '../services/api_service.dart';

class FinanceChatScreen extends StatefulWidget {
  const FinanceChatScreen({super.key});

  @override
  State<FinanceChatScreen> createState() => _FinanceChatScreenState();
}

class _FinanceChatScreenState extends State<FinanceChatScreen> {
  final _controller = TextEditingController();
  final _messages = <Map<String, dynamic>>[
    {
      'role': 'assistant',
      'text':
          'Hai! Ceritakan kendala keuanganmu. Saya bisa bantu meninjau pengeluaran, tabungan, dan tujuan finansialmu.'
    }
  ];
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _loading) return;

    setState(() {
      _messages.add({'role': 'user', 'text': message});
      _loading = true;
    });
    _controller.clear();

    try {
      final reply = await ApiService.chatWithFinanceAssistant(message);
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'text': reply});
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'assistant',
          'text': 'Maaf, asisten sementara tidak tersedia.',
        });
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance Assistant'),
        foregroundColor: forest,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['role'] == 'user';
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? forest
                          : const Color(0xFFF0F4F1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message['text'].toString(),
                      style: TextStyle(
                        color: isUser ? Colors.white : forest,
                        height: 1.35,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pertanyaan keuangan...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
