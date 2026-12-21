import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'screens/chat.dart';
import 'screens/dashboard.dart';
import 'screens/insights.dart';
import 'screens/knowledge.dart';
import 'widgets/animations.dart';
import 'widgets/common.dart';

class AiChatbotApp extends StatelessWidget {
  const AiChatbotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Chatbot for Business',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const StudioShell(),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _navItems = [
  _NavItem('Dashboard', Icons.dashboard_rounded),
  _NavItem('Live Chat', Icons.chat_bubble_rounded),
  _NavItem('Knowledge', Icons.menu_book_rounded),
  _NavItem('Chats', Icons.forum_rounded),
  _NavItem('Analytics', Icons.insights_rounded),
  _NavItem('Settings', Icons.tune_rounded),
];

class StudioShell extends StatefulWidget {
  const StudioShell({super.key});

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  final ChatbotStore _store = ChatbotStore();
  int _index = 0;

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final isWide = MediaQuery.sizeOf(context).width >= 1024;
        final pages = [
          DashboardScreen(store: _store, onNavigate: _go),
          // Keyed by business so switching business starts a fresh chat.
          ChatScreen(
            key: ValueKey('chat-${_store.activeBusinessId}'),
            store: _store,
          ),
          KnowledgeScreen(store: _store),
          ConversationsScreen(store: _store),
          AnalyticsScreen(store: _store),
          SettingsScreen(store: _store),
        ];
        final body = IndexedStack(index: _index, children: pages);

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                _sidebar(),
                Expanded(
                  child: Column(
                    children: [
                      _topBar(),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _mobileHeader(),
                Expanded(child: body),
              ],
            ),
          ),
          bottomNavigationBar: _mobileNav(),
        );
      },
    );
  }

  Widget _logo({double size = 42}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.accentGradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(Icons.cable_rounded, color: Colors.white, size: size * 0.55),
    );
  }

  Widget _sidebar() {
    final business = _store.activeBusiness;
    final analytics = _store.analyticsFor(business.id);
    return Container(
      width: 264,
      decoration: const BoxDecoration(
        color: AppColors.bgDeep,
        border: Border(right: BorderSide(color: AppColors.stroke)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
              child: Row(
                children: [
                  _logo(),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Switchboard',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('AI Chatbot for Business',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: SwitchboardBoard(height: 86),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (var i = 0; i < _navItems.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _sidebarItem(i),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(businessIcon(business.type),
                            color: Colors.white, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(business.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${analytics.answeredPercent.round()}% answered · '
                      '${analytics.knowledgeCount} facts · '
                      '${analytics.unansweredQuestions.length} to teach',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebarItem(int i) {
    final selected = _index == i;
    final item = _navItems[i];
    return InkWell(
      onTap: () => _go(i),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.accentGradient : null,
          color: selected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.violet.withValues(alpha: 0.45),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(item.icon,
                size: 20, color: selected ? Colors.white : AppColors.muted),
            const SizedBox(width: 12),
            Text(
              item.label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.muted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 14.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    final business = _store.activeBusiness;
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.stroke)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_navItems[_index].label,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800)),
                Text(
                  '${business.name} · bot "${business.botName}" · demo mode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final b in _store.businesses)
                ChoiceChip(
                  avatar: Icon(businessIcon(b.type),
                      size: 16,
                      color:
                          b.id == business.id ? Colors.white : AppColors.muted),
                  label: Text(b.type.label),
                  selected: b.id == business.id,
                  selectedColor: AppColors.violet,
                  labelStyle: TextStyle(
                    color: b.id == business.id ? Colors.white : AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => _store.selectBusiness(b.id),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mobileHeader() {
    final business = _store.activeBusiness;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          _logo(size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AI Chatbot for Business',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(
                  '${business.name} · ${business.botName} online',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            color: AppColors.cardSoft,
            tooltip: 'Switch business',
            icon: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.stroke),
              ),
              child: Icon(businessIcon(business.type),
                  color: AppColors.cyan, size: 19),
            ),
            onSelected: _store.selectBusiness,
            itemBuilder: (context) => [
              for (final b in _store.businesses)
                PopupMenuItem(
                  value: b.id,
                  child: Row(
                    children: [
                      Icon(businessIcon(b.type), size: 18),
                      const SizedBox(width: 10),
                      Text(b.name),
                      if (b.id == business.id) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.check_rounded,
                            color: AppColors.mint, size: 17),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Floating dark pill nav with expanding gradient selected item —
  /// compact and thumb-friendly, not a shrunk desktop sidebar.
  Widget _mobileNav() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.bgDeep,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.stroke),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < _navItems.length; i++) _mobileNavItem(i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileNavItem(int i) {
    final selected = _index == i;
    final item = _navItems[i];
    // Short labels keep 360px clean.
    const shortLabels = ['Home', 'Chat', 'Teach', 'Chats', 'Stats', 'Bot'];
    return InkWell(
      onTap: () => _go(i),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding:
            EdgeInsets.symmetric(horizontal: selected ? 13 : 9, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.accentGradient : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon,
                size: 20, color: selected ? Colors.white : AppColors.faint),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        shortLabels[i],
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
