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
      title: 'BotStudio — AI Chatbot for Business',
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
  _NavItem('Home', Icons.home_rounded),
  _NavItem('Try My Bot', Icons.chat_bubble_rounded),
  _NavItem('My Answers', Icons.menu_book_rounded),
  _NavItem('Customers', Icons.people_rounded),
  _NavItem('Reports', Icons.bar_chart_rounded),
  _NavItem('My Shop', Icons.storefront_rounded),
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
        // Soft page transition (fade + gentle rise/scale) while every
        // page keeps its state and scroll position.
        final body = AuroraBackground(
          child: Stack(
            children: [
              for (var i = 0; i < pages.length; i++)
                Positioned.fill(
                  child: Visibility(
                    visible: i == _index,
                    maintainState: true,
                    maintainAnimation: true,
                    child: IgnorePointer(
                      ignoring: i != _index,
                      child: AnimatedOpacity(
                        opacity: i == _index ? 1 : 0,
                        duration: const Duration(milliseconds: 340),
                        curve: Curves.easeOutCubic,
                        child: AnimatedSlide(
                          offset: i == _index
                              ? Offset.zero
                              : const Offset(0, 0.025),
                          duration: const Duration(milliseconds: 340),
                          curve: Curves.easeOutCubic,
                          child: AnimatedScale(
                            scale: i == _index ? 1 : 0.985,
                            duration: const Duration(milliseconds: 340),
                            curve: Curves.easeOutCubic,
                            child: pages[i],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );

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

  Widget _logo({double size = 42}) => BotMark(size: size);

  Widget _sidebar() {
    final business = _store.activeBusiness;
    final analytics = _store.analyticsFor(business.id);
    return Container(
      width: 264,
      decoration: const BoxDecoration(
        color: Color(0xFFFBF8F0),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BotStudio', style: AppColors.display(size: 17)),
                        const Text('BUSINESS AI',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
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
                  boxShadow: AppColors.softShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(businessIcon(business.type),
                            color: AppColors.amberLight, size: 19),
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
                        color: Colors.white.withValues(alpha: 0.8),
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
    return PressScale(
      scale: 0.97,
      child: InkWell(
        onTap: () => _go(i),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.emeraldSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: AppColors.emerald.withValues(alpha: 0.25))
                : null,
          ),
          child: Row(
            children: [
              Icon(item.icon,
                  size: 20,
                  color: selected ? AppColors.emerald : AppColors.muted),
              const SizedBox(width: 12),
              Text(
                item.label,
                style: TextStyle(
                  color: selected ? AppColors.ink : AppColors.muted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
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
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position:
                          Tween(begin: const Offset(0, 0.35), end: Offset.zero)
                              .animate(CurvedAnimation(
                                  parent: anim, curve: Curves.easeOutCubic)),
                      child: child,
                    ),
                  ),
                  child: Text(_navItems[_index].label,
                      key: ValueKey(_index),
                      style: AppColors.display(size: 19)),
                ),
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
                  selectedColor: AppColors.emerald,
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
                Text('BotStudio',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppColors.display(size: 16)),
                Text(
                  '${business.name} · ${business.botName} is awake',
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
                  color: AppColors.emerald, size: 19),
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
            color: AppColors.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.stroke),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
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
    const shortLabels = ['Home', 'Try', 'Answers', 'People', 'Report', 'Shop'];
    return PressScale(
      scale: 0.92,
      child: InkWell(
        onTap: () => _go(i),
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding:
              EdgeInsets.symmetric(horizontal: selected ? 13 : 9, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.heroGradient : null,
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
      ),
    );
  }
}
