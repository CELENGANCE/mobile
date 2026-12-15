import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';

const _forest = Color(0xFF0B2B16);
const _rose = Color(0xFFC24A5C);
const _roseDeep = Color(0xFFB3263E);
const _bubble = Color(0xFFFFDAE0);
const _button = Color(0xFFFC8F9D);
const _ink = Color(0xFF333333);
const _muted = Color(0xFF808080);

class FinanceChatScreen extends StatefulWidget {
  const FinanceChatScreen({super.key, this.userName = ''});

  final String userName;

  @override
  State<FinanceChatScreen> createState() => _FinanceChatScreenState();
}

class _ChatMessage {
  _ChatMessage(this.text, {required this.isUser});

  final String text;
  final bool isUser;
  bool liked = false;
}

class _FinanceChatScreenState extends State<FinanceChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  final _messages = <_ChatMessage>[];
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;

    setState(() => _messages.add(_ChatMessage(text, isUser: true)));
    _controller.clear();
    _focus.requestFocus();
    await _ask(text);
  }

  Future<void> _retry() async {
    if (_loading || _messages.length < 2 || _messages.last.isUser) return;
    setState(() => _messages.removeLast());
    await _ask(_messages.last.text);
  }

  Future<void> _ask(String question) async {
    setState(() => _loading = true);
    _scrollToBottom();

    String reply;
    try {
      reply = await ApiService.chatWithFinanceAssistant(question);
    } catch (error) {
      reply = error.toString().contains('not configured')
          ? 'Asisten AI belum dikonfigurasi di server. Coba lagi nanti.'
          : 'Maaf, asisten sementara tidak tersedia. Coba lagi nanti.';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage(reply, isUser: false));
      _loading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _notify(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<InlineSpan> _inlineMarkdown(String text) {
    final pattern = RegExp(
      r'\*\*(.+?)\*\*|__(.+?)__|`([^`]+)`|\*([^*]+)\*|_([^_]+)_',
    );
    final spans = <InlineSpan>[];
    var offset = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > offset) {
        spans.add(TextSpan(text: text.substring(offset, match.start)));
      }

      final boldText = match.group(1) ?? match.group(2);
      final codeText = match.group(3);
      final italicText = match.group(4) ?? match.group(5);
      final value = boldText ?? codeText ?? italicText ?? match.group(0)!;
      spans.add(
        TextSpan(
          text: value,
          style: TextStyle(
            fontWeight: boldText == null ? null : FontWeight.w700,
            fontStyle: italicText == null ? null : FontStyle.italic,
            fontFamily: codeText == null ? null : 'monospace',
            backgroundColor: codeText == null
                ? null
                : const Color(0x140B2B16),
          ),
        ),
      );
      offset = match.end;
    }

    if (offset < text.length) {
      spans.add(TextSpan(text: text.substring(offset)));
    }
    return spans;
  }

  Widget _assistantMarkdown(String text, double fontSize) {
    final baseStyle = TextStyle(color: _ink, fontSize: fontSize, height: 1.5);
    final blocks = <Widget>[];

    for (final rawLine in text.replaceAll('\r', '').split('\n')) {
      final line = rawLine.trimRight();
      if (line.trim().isEmpty) {
        if (blocks.isNotEmpty && blocks.last is! SizedBox) {
          blocks.add(const SizedBox(height: 10));
        }
        continue;
      }

      final heading = RegExp(r'^\s{0,3}(#{1,6})\s+(.+?)\s*#*\s*$')
          .firstMatch(line);
      if (heading != null) {
        final level = heading.group(1)!.length;
        final headingSize =
            fontSize + (3 - level).clamp(0, 2).toDouble() * 2;
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 3),
            child: SelectableText.rich(
              TextSpan(children: _inlineMarkdown(heading.group(2)!)),
              style: baseStyle.copyWith(
                fontSize: headingSize,
                fontWeight: FontWeight.w700,
                color: _forest,
              ),
            ),
          ),
        );
        continue;
      }

      final bullet = RegExp(r'^(\s*)[-*+]\s+(.+)$').firstMatch(line);
      if (bullet != null) {
        blocks.add(
          Padding(
            padding: EdgeInsets.only(
              left: (bullet.group(1)!.length ~/ 2) * 14,
              bottom: 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: baseStyle.copyWith(color: _roseDeep)),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(children: _inlineMarkdown(bullet.group(2)!)),
                    style: baseStyle,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final numbered = RegExp(r'^(\s*)(\d+)[.)]\s+(.+)$').firstMatch(line);
      if (numbered != null) {
        blocks.add(
          Padding(
            padding: EdgeInsets.only(
              left: (numbered.group(1)!.length ~/ 2) * 14,
              bottom: 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${numbered.group(2)}.  ',
                  style: baseStyle.copyWith(fontWeight: FontWeight.w700),
                ),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(children: _inlineMarkdown(numbered.group(3)!)),
                    style: baseStyle,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final quote = RegExp(r'^\s*>\s?(.*)$').firstMatch(line);
      if (quote != null) {
        blocks.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: _button, width: 3)),
            ),
            child: SelectableText.rich(
              TextSpan(children: _inlineMarkdown(quote.group(1)!)),
              style: baseStyle.copyWith(
                color: _muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        );
        continue;
      }

      blocks.add(
        SelectableText.rich(
          TextSpan(children: _inlineMarkdown(line)),
          style: baseStyle,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFDFD),
              Color(0xFFFFEAEE),
              Color(0xFFFFFDFD),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Padding(
                padding: EdgeInsets.all(wide ? 28 : 12),
                child: Column(
                  children: [
                    _navBar(wide),
                    Expanded(
                      child: _messages.isEmpty ? _hero(wide) : _chat(wide),
                    ),
                    _inputBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navBar(bool wide) {
    final name = widget.userName.trim();

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDFD),
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          if (Navigator.canPop(context)) const BackButton(color: _forest),
          Image.asset(
            'assets/images/celengance_brand.webp',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
            semanticLabel: 'Celengance logo',
          ),
          const SizedBox(width: 8),
          const Text(
            'Celengance',
            style: TextStyle(
              color: _forest,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          if (wide) ...[
            for (final label in ['How it Works', 'Features', 'AI Insight'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const Spacer(),
          ],
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFFD0D6D2),
            child: Text(
              name.isEmpty ? 'U' : name[0].toUpperCase(),
              style: const TextStyle(
                color: _forest,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (wide && name.isNotEmpty) ...[
            const SizedBox(width: 10),
            Text(
              name,
              style: const TextStyle(
                color: _forest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _hero(bool wide) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFBE737F), Color(0xFF74776B)],
              ).createShader(bounds),
              child: Text(
                'Do More. Stress Less.\nLet AI Handle It.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: wide ? 48 : 28,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Text(
                'I can help you understand your transactions, find spending '
                'patterns, or give personalized suggestions.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: wide ? 16 : 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chat(bool wide) {
    return ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.symmetric(vertical: 32, horizontal: wide ? 40 : 8),
      itemCount: _messages.length + (_loading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: _button),
            ),
          );
        }

        final message = _messages[index];
        final size = wide ? 20.0 : 15.0;

        if (message.isUser) {
          return Align(
            alignment: Alignment.centerRight,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: BoxDecoration(
                color: _bubble,
                borderRadius: BorderRadius.circular(32),
              ),
              child: Text(
                message.text,
                style: TextStyle(color: _rose, fontSize: size, height: 1.5),
              ),
            ),
          );
        }

        final canRetry = index == _messages.length - 1 && !_loading;

        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _assistantMarkdown(message.text, size),
              const SizedBox(height: 6),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Salin',
                    iconSize: 18,
                    color: _muted,
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: message.text));
                      if (mounted) _notify('Jawaban disalin');
                    },
                  ),
                  IconButton(
                    tooltip: 'Suka',
                    iconSize: 18,
                    color: message.liked ? _rose : _muted,
                    icon: Icon(
                      message.liked
                          ? Icons.thumb_up
                          : Icons.thumb_up_outlined,
                    ),
                    onPressed: () =>
                        setState(() => message.liked = !message.liked),
                  ),
                  if (canRetry)
                    TextButton.icon(
                      onPressed: _retry,
                      style: TextButton.styleFrom(foregroundColor: _muted),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retry'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDFD),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: const Color(0xFFD27C89)),
        boxShadow: const [
          BoxShadow(color: Color(0x33FC8F9D), blurRadius: 28),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              cursorColor: _rose,
              style: const TextStyle(color: _ink, fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'Tulis pertanyaan keuangan...',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Kirim',
            onPressed: _loading ? null : _send,
            style: IconButton.styleFrom(
              backgroundColor: _button,
              foregroundColor: Colors.white,
              fixedSize: const Size(52, 52),
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
  }
}
