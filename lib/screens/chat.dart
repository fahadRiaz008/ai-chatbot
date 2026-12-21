import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Live chat preview: talk to the bot exactly like a customer would,
/// with intent + confidence shown on every bot reply.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.store});

  final ChatbotStore store;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late Conversation _conversation;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _typing = false;
  String? _pendingUserText;
  Timer? _timer;

  ChatbotStore get store => widget.store;
  Business get business => store.activeBusiness;

  @override
  void initState() {
    super.initState();
    _conversation = store.startConversation(business.id, notify: false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _send(String raw) {
    final text = raw.trim();
    if (text.isEmpty || _typing) return;
    _input.clear();
    setState(() {
      _pendingUserText = text;
      _typing = true;
    });
    _scrollToBottom();
    // Neural Pulse "thinking" beat before the answer lands.
    _timer = Timer(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      store.sendMessage(_conversation, text);
      setState(() {
        _pendingUserText = null;
        _typing = false;
      });
      _scrollToBottom();
    });
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _typing = false;
      _pendingUserText = null;
      _conversation = store.startConversation(business.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1024;
    final messages = _conversation.messages;
    final lastBot = messages.lastWhere(
      (m) => m.sender == Sender.bot,
      orElse: () => messages.first,
    );

    final chatPanel = Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        children: [
          _chatHeader(),
          const Divider(height: 1, color: AppColors.stroke),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              itemCount: messages.length +
                  (_pendingUserText != null ? 1 : 0) +
                  (_typing ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < messages.length) {
                  return _bubble(messages[index]);
                }
                if (_pendingUserText != null && index == messages.length) {
                  return _bubble(ChatMessage(
                    sender: Sender.user,
                    text: _pendingUserText!,
                    at: DateTime.now(),
                  ));
                }
                return _typingBubble();
              },
            ),
          ),
          if (!_typing && lastBot.quickReplies.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final reply in lastBot.quickReplies)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(reply),
                        avatar: const Icon(Icons.bolt_rounded,
                            size: 15, color: AppColors.cyan),
                        onPressed: () => _send(reply),
                      ),
                    ),
                ],
              ),
            ),
          _composer(),
        ],
      ),
    );

    if (!isWide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        child: chatPanel,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: chatPanel),
          const SizedBox(width: 20),
          Expanded(flex: 2, child: _inspector(lastBot)),
        ],
      ),
    );
  }

  Widget _chatHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.accentGradient,
                ),
                child: const Icon(Icons.smart_toy_rounded,
                    color: Colors.white, size: 24),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.mint,
                    border: Border.all(color: AppColors.card, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${business.botName} · ${business.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w700)),
                Text(
                  _typing
                      ? 'Neural Pulse thinking…'
                      : 'Online · replies instantly',
                  style: TextStyle(
                    color: _typing ? AppColors.cyan : AppColors.mint,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'New conversation',
            onPressed: _restart,
            icon: const Icon(Icons.restart_alt_rounded, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage message) {
    final isBot = message.sender == Sender.bot;
    final maxWidth = MediaQuery.sizeOf(context).width >= 1024 ? 520.0 : 300.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isBot) ...[
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.accentGradient,
              ),
              child: const Icon(Icons.smart_toy_rounded,
                  color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: MessageMorph(
              fromBot: isBot,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: isBot ? null : AppColors.accentGradient,
                    color: isBot ? AppColors.cardSoft : null,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isBot ? 5 : 18),
                      bottomRight: Radius.circular(isBot ? 18 : 5),
                    ),
                    border: isBot ? Border.all(color: AppColors.stroke) : null,
                    boxShadow: [
                      BoxShadow(
                        color: (isBot ? Colors.black : AppColors.violet)
                            .withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(message.text,
                          style: TextStyle(
                            color: isBot ? AppColors.text : Colors.white,
                            fontSize: 14,
                            height: 1.45,
                          )),
                      if (isBot && message.intent != null) ...[
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Pill(
                              label: message.intent!,
                              color: message.answered
                                  ? categoryColor(message.intent!)
                                  : AppColors.rose,
                              icon: message.answered
                                  ? Icons.hub_rounded
                                  : Icons.help_outline_rounded,
                            ),
                            if (message.confidence != null)
                              Pill(
                                label:
                                    '${(message.confidence! * 100).round()}% sure',
                                color: message.confidence! >= 0.7
                                    ? AppColors.mint
                                    : message.confidence! >= 0.45
                                        ? AppColors.amber
                                        : AppColors.rose,
                                icon: Icons.speed_rounded,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.accentGradient,
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.cardSoft,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(5),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: AppColors.stroke),
            ),
            child: const TypingWave(),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              textInputAction: TextInputAction.send,
              onSubmitted: _send,
              decoration: InputDecoration(
                hintText: 'Ask ${business.botName} anything…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: AppColors.stroke),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide:
                      const BorderSide(color: AppColors.cyan, width: 1.4),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              ),
            ),
          ),
          const SizedBox(width: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.accentGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.5),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: IconButton(
              tooltip: 'Send',
              onPressed: () => _send(_input.text),
              icon: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Desktop side panel: the brain, made visible.
  Widget _inspector(ChatMessage lastBot) {
    final analytics = store.analyticsFor(business.id);
    return ListView(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: NeuralPulse(height: 190, intensity: _typing ? 2.6 : 1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Pill(
                        label: 'Brain inspector',
                        color: Colors.white,
                        icon: Icons.psychology_rounded),
                    const SizedBox(height: 70),
                    Text(
                      _typing
                          ? 'Matching intent…'
                          : 'Last intent: ${lastBot.intent ?? '—'}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _typing
                          ? 'Scoring keywords against the knowledge base'
                          : 'Confidence ${((lastBot.confidence ?? 0) * 100).round()}% · '
                              '${lastBot.answered ? 'answered from knowledge base' : 'sent to Needs Teaching'}',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Try asking',
          subtitle: 'Suggested questions for ${business.name}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final question in business.suggestedQuestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: OutlinedButton(
                    onPressed: () => _send(question),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      foregroundColor: AppColors.text,
                      side: const BorderSide(color: AppColors.stroke),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child:
                        Text(question, style: const TextStyle(fontSize: 13.5)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'This bot so far',
          child: Column(
            children: [
              _inspectorRow('Knowledge entries', '${analytics.knowledgeCount}'),
              _inspectorRow(
                  'Answered rate', '${analytics.answeredPercent.round()}%'),
              _inspectorRow('Avg. confidence',
                  '${(analytics.averageConfidence * 100).round()}%'),
              _inspectorRow('Waiting to be taught',
                  '${analytics.unansweredQuestions.length}'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inspectorRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
          ),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
        ],
      ),
    );
  }
}
