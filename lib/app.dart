import 'dart:ui';

import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'screens/leads.dart';
import 'screens/manual.dart';
import 'screens/studio.dart';
import 'widgets/animations.dart';

class AiChatbotApp extends StatelessWidget {
  const AiChatbotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BotStudio — Chatbot for Any Website',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const StudioShell(),
    );
  }
}

class StudioShell extends StatefulWidget {
  const StudioShell({super.key});

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  final ChatbotStore _store = ChatbotStore();
  int _index = 0;

  static const _items = [
    ('Create Bot', Icons.auto_awesome_rounded),
    ('Leads', Icons.people_alt_rounded),
    ('Manual', Icons.auto_stories_rounded),
  ];

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final wide = MediaQuery.sizeOf(context).width >= 900;
        final pages = [
          StudioScreen(store: _store),
          LeadsScreen(store: _store),
          ManualScreen(
            onNavigate: (_) => setState(() => _index = 0),
            onOpenCustomers: (_) => setState(() => _index = 0),
          ),
        ];
        final body = AuroraBackground(
          child: IndexedStack(index: _index, children: pages),
        );
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                _sidebar(),
                Expanded(child: _withFloatingHeader(body, wide: true)),
              ],
            ),
          );
        }
        return Scaffold(
          body: _withFloatingHeader(body, wide: false),
          bottomNavigationBar: _mobileNav(),
        );
      },
    );
  }

  Business get _b => _store.activeBusiness;

  Widget _sidebar() => Container(
    width: 258,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF0C5A4A), Color(0xFF073F35), Color(0xFF04241E)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Stack(
      children: [
        const Positioned.fill(
          child: AuroraBackground(dark: true, child: SizedBox.expand()),
        ),
        SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                child: Row(
                  children: [
                    MascotVariantMark(variantId: _b.mascotVariant, size: 48),
                    const SizedBox(width: 12),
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
                          const Text(
                            'CHATBOT FOR ANY WEBSITE',
                            style: TextStyle(
                              color: AppColors.amberLight,
                              fontSize: 9.5,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              for (var i = 0; i < _items.length; i++) _navTile(i),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'HOW IT WORKS',
                  style: TextStyle(
                    color: AppColors.amberLight.withValues(alpha: 0.9),
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _sideStep(
                Icons.edit_note_rounded,
                '1 · Fill the form',
                'Name, answers, mascot — preview updates live.',
              ),
              _sideStep(
                Icons.chat_bubble_outline_rounded,
                '2 · Test your bot',
                'Chat like a visitor, fix answers.',
              ),
              _sideStep(
                Icons.rocket_launch_rounded,
                '3 · Publish',
                'Copy one code into your website.',
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ready checklist',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      _check(
                        _b.name.trim().isNotEmpty && _b.name != 'My Website',
                        'Website name',
                      ),
                      _check(
                        _store
                                .knowledgeFor(_b.id)
                                .where((e) => e.answer.trim().isNotEmpty)
                                .length >=
                            3,
                        'At least 3 answers',
                      ),
                      _check(
                        _b.ownerWhatsapp.trim().isNotEmpty,
                        'WhatsApp for leads',
                      ),
                      _check(_b.platform.isNotEmpty, 'Website platform chosen'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4ADE80),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${_b.botName} is awake',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_b.name} · ${_store.knowledgeFor(_b.id).length} answers ready',
                        style: const TextStyle(
                          color: Color(0xFFBFE3D2),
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
      ],
    ),
  );

  Widget _sideStep(IconData icon, String title, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.amberLight, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(
                  color: Color(0xFFBFE3D2),
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _check(bool done, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: done ? const Color(0xFF4ADE80) : AppColors.amberLight,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFFD8EDE3), fontSize: 12.5),
          ),
        ),
      ],
    ),
  );

  Widget _navTile(int i) {
    final selected = i == _index;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Material(
        color: selected ? AppColors.amberLight : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _index = i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(
                  _items[i].$2,
                  color: selected
                      ? AppColors.emeraldDeep
                      : const Color(0xFFBFE3D2),
                  size: 20,
                ),
                const SizedBox(width: 11),
                Text(
                  _items[i].$1,
                  style: TextStyle(
                    color: selected ? AppColors.emeraldDeep : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Premium floating glass pill header: content scrolls beneath it
  /// and fades out through an ivory gradient mask (portfolio style).
  Widget _withFloatingHeader(Widget body, {required bool wide}) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned.fill(child: body),
        // Fade mask: content dissolves under the floating header as
        // it scrolls — solid at the very top, fully clear well below
        // the pill, so cards melt away instead of cutting off.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topPad + 148,
          child: IgnorePointer(
            child: DecoratedBox(
              key: const ValueKey('header-fade-mask'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bg,
                    AppColors.bg.withValues(alpha: 0.94),
                    AppColors.bg.withValues(alpha: 0.62),
                    AppColors.bg.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.42, 0.72, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: _headerBar(wide, topPad)),
      ],
    );
  }

  Widget _headerBar(bool wide, double topPad) {
    return ClipRRect(
      key: const ValueKey('premium-full-header'),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            wide ? 24 : 16,
            topPad + 14,
            wide ? 24 : 16,
            14,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF0E6B57).withValues(alpha: 0.96),
                AppColors.emeraldDeep.withValues(alpha: 0.94),
                const Color(0xFF052E27).withValues(alpha: 0.96),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(28),
            ),
            border: Border(
              bottom: BorderSide(
                color: AppColors.amberLight.withValues(alpha: 0.65),
                width: 1.4,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.emeraldDeep.withValues(alpha: 0.38),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: AppColors.amber.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.amberLight.withValues(alpha: 0.8),
                    width: 1.6,
                  ),
                ),
                child: MascotVariantMark(variantId: _b.mascotVariant, size: 46),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      wide ? _items[_index].$1 : 'BotStudio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppColors.display(size: 17, color: Colors.white),
                    ),
                    Text(
                      '${_b.name} · ${_b.botName} is awake',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBFE3D2),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_done_rounded,
                      color: AppColors.amberLight,
                      size: 15,
                    ),
                    if (MediaQuery.sizeOf(context).width >= 430) ...[
                      const SizedBox(width: 5),
                      const Text(
                        'Autosaved',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileNav() => SafeArea(
    child: Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.emeraldDeep,
        borderRadius: BorderRadius.circular(99),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: Material(
                color: i == _index ? AppColors.amberLight : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
                child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => setState(() => _index = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _items[i].$2,
                          size: 19,
                          color: i == _index
                              ? AppColors.emeraldDeep
                              : const Color(0xFFBFE3D2),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            _items[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: i == _index
                                  ? AppColors.emeraldDeep
                                  : Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
