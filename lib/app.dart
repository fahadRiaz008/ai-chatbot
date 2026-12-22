import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'screens/chat.dart';
import 'screens/dashboard.dart';
import 'screens/insights.dart';
import 'screens/knowledge.dart';
import 'screens/leads.dart';
import 'screens/manual.dart';
import 'widgets/animations.dart';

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
  _NavItem('Manual', Icons.auto_stories_rounded),
];

class StudioShell extends StatefulWidget {
  const StudioShell({super.key});

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  final ChatbotStore _store = ChatbotStore();
  int _index = 0;
  CustomersSection _customersSection = CustomersSection.chats;

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  void _go(int index) => setState(() => _index = index);

  /// Dashboard entry point into Customers → Leads / Website widget.
  void _openCustomers(CustomersSection section) => setState(() {
        _customersSection = section;
        _index = 3;
      });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final isWide = MediaQuery.sizeOf(context).width >= 1024;
        final pages = [
          DashboardScreen(
            store: _store,
            onNavigate: _go,
            onOpenCustomers: _openCustomers,
          ),
          // Keyed by business so switching business starts a fresh chat.
          ChatScreen(
            key: ValueKey('chat-${_store.activeBusinessId}'),
            store: _store,
          ),
          KnowledgeScreen(store: _store),
          ConversationsScreen(
            store: _store,
            section: _customersSection,
            onSectionChanged: (section) =>
                setState(() => _customersSection = section),
          ),
          AnalyticsScreen(store: _store),
          SettingsScreen(store: _store),
          ManualScreen(onNavigate: _go, onOpenCustomers: _openCustomers),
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
      width: 272,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C5A4A), Color(0xFF073F35), Color(0xFF04241E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33073F35),
            blurRadius: 28,
            offset: Offset(8, 0),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: AuroraBackground(dark: true, child: SizedBox.expand()),
          ),
          Positioned(right: -44, top: -44, child: _sideCircle(130, 0.10)),
          Positioned(left: -30, bottom: 150, child: _sideCircle(90, 0.08)),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                  child: Row(
                    children: [
                      _logo(size: 48),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BotStudio',
                              style: AppColors.display(
                                size: 19,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const LiveDot(size: 7),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'BUSINESS AI · LIVE',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.amberLight.withValues(
                                        alpha: 0.95,
                                      ),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                // Business switcher glass card.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            BusinessBotMark(type: business.type, size: 42),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    business.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    '${business.type.label} · Bot "${business.botName}"',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final b in _store.businesses)
                                PressScale(
                                  scale: 0.9,
                                  child: InkWell(
                                    onTap: () => _store.selectBusiness(b.id),
                                    borderRadius: BorderRadius.circular(14),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 280),
                                      curve: Curves.easeOutCubic,
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: b.id == business.id
                                              ? AppColors.amberLight
                                              : Colors.white.withValues(
                                                  alpha: 0.18,
                                                ),
                                          width: b.id == business.id ? 2 : 1,
                                        ),
                                        color: b.id == business.id
                                            ? Colors.white
                                                .withValues(alpha: 0.14)
                                            : Colors.transparent,
                                      ),
                                      child: BusinessBotMark(
                                        type: b.type,
                                        size: 38,
                                        still: true,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      for (var i = 0; i < _navItems.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: _sidebarItem(i),
                        ),
                    ],
                  ),
                ),
                // Bottom live status card.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF12805F), Color(0xFF0B5D4E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const LiveDot(size: 9),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Bot is awake',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              '${analytics.answeredPercent.round()}%',
                              style: AppColors.display(
                                size: 18,
                                color: AppColors.amberLight,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        AnimatedGradientBar(
                          value: analytics.answeredPercent / 100,
                        ),
                        const SizedBox(height: 9),
                        Text(
                          '${analytics.knowledgeCount} answers · '
                          '${analytics.totalConversations} chats · '
                          '${_store.leadStatsFor(business.id).newCount} new leads',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideCircle(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.amberLight.withValues(alpha: alpha),
          border: Border.all(
            color: AppColors.amberLight.withValues(alpha: alpha + 0.06),
          ),
        ),
      );

  Widget _sidebarItem(int i) {
    final selected = _index == i;
    final item = _navItems[i];
    return PressScale(
      scale: 0.97,
      child: InkWell(
        onTap: () => _go(i),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFFF0C56B), Color(0xFFD99A26)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: selected ? null : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.amber.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: selected ? 5 : 0,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.emeraldDeep,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (selected) const SizedBox(width: 9),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.32)
                      : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  item.icon,
                  size: 19,
                  color: selected
                      ? AppColors.emeraldDeep
                      : Colors.white.withValues(alpha: 0.88),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.emeraldDeep
                        : Colors.white.withValues(alpha: 0.86),
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.emeraldDeep,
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
                      position: Tween(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: child,
                    ),
                  ),
                  child: Text(
                    _navItems[_index].label,
                    key: ValueKey(_index),
                    style: AppColors.display(size: 19),
                  ),
                ),
                Text(
                  '${business.name} · bot "${business.botName}" · demo mode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Business chips: intrinsic width, horizontally scrollable,
          // never truncated (Fahad screenshot 2026-12-22: Schoo/Clini…).
          Flexible(
            flex: 2,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final b in _store.businesses) ...[
                    Tooltip(
                      message: '${b.name} · Bot "${b.botName}"',
                      child: ChoiceChip(
                        avatar: BusinessBotMark(
                          type: b.type,
                          size: 24,
                          still: true,
                        ),
                        label: Text(
                          b.type.label,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                        ),
                        selected: b.id == business.id,
                        selectedColor: AppColors.emerald,
                        labelStyle: TextStyle(
                          color: b.id == business.id
                              ? Colors.white
                              : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => _store.selectBusiness(b.id),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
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
                Text(
                  'BotStudio',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppColors.display(size: 16),
                ),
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
            icon: BusinessBotMark(type: business.type, size: 40),
            onSelected: _store.selectBusiness,
            itemBuilder: (context) => [
              for (final b in _store.businesses)
                PopupMenuItem(
                  value: b.id,
                  child: Row(
                    children: [
                      BusinessBotMark(type: b.type, size: 34, still: true),
                      const SizedBox(width: 10),
                      Text(b.name),
                      if (b.id == business.id) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_rounded,
                          color: AppColors.mint,
                          size: 17,
                        ),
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
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0C5A4A), Color(0xFF04241E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.amberLight.withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.emeraldDeep.withValues(alpha: 0.45),
                blurRadius: 24,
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
    const shortLabels = [
      'Home',
      'Try',
      'Answers',
      'People',
      'Report',
      'Shop',
      'Manual',
    ];
    return PressScale(
      scale: 0.92,
      child: InkWell(
        onTap: () => _go(i),
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: selected ? 10 : 6,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFFF0C56B), Color(0xFFD99A26)],
                  )
                : null,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                size: 20,
                color: selected
                    ? AppColors.emeraldDeep
                    : Colors.white.withValues(alpha: 0.75),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          shortLabels[i],
                          style: const TextStyle(
                            color: AppColors.emeraldDeep,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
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
