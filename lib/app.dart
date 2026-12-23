import 'dart:ui';

import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/models.dart';
import 'data/store.dart';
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                    child: Row(
                      children: [
                        MascotVariantMark(
                            variantId: _b.mascotVariant, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('BotStudio',
                                  style: AppColors.display(
                                      size: 19, color: Colors.white)),
                              const Text('CHATBOT FOR ANY WEBSITE',
                                  style: TextStyle(
                                      color: AppColors.amberLight,
                                      fontSize: 9.5,
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < _items.length; i++) _navTile(i),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14)),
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
                                child: Text('${_b.botName} is awake',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${_b.name} · ${_store.knowledgeFor(_b.id).length} answers ready',
                            style: const TextStyle(
                                color: Color(0xFFBFE3D2), fontSize: 12),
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
                Icon(_items[i].$2,
                    color: selected
                        ? AppColors.emeraldDeep
                        : const Color(0xFFBFE3D2),
                    size: 20),
                const SizedBox(width: 11),
                Text(_items[i].$1,
                    style: TextStyle(
                        color: selected ? AppColors.emeraldDeep : Colors.white,
                        fontWeight: FontWeight.w700)),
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
        // Fade mask: content dissolves under the header as it scrolls.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topPad + 118,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bg.withValues(alpha: 0.97),
                    AppColors.bg.withValues(alpha: 0.82),
                    AppColors.bg.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: topPad + 12,
          left: wide ? 22 : 14,
          right: wide ? 22 : 14,
          child: Center(child: _glassPill(wide)),
        ),
      ],
    );
  }

  Widget _glassPill(bool wide) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.emeraldDeep.withValues(alpha: 0.88),
                  const Color(0xFF0A4A3E).withValues(alpha: 0.82),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: AppColors.amberLight.withValues(alpha: 0.45)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emeraldDeep.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MascotVariantMark(variantId: _b.mascotVariant, size: 40),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wide ? _items[_index].$1 : 'BotStudio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppColors.display(size: 16.5, color: Colors.white),
                      ),
                      Text(
                        '${_b.name} · ${_b.botName} is awake',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFBFE3D2), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(99),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_done_rounded,
                          color: AppColors.amberLight, size: 15),
                      if (MediaQuery.sizeOf(context).width >= 430) ...[
                        const SizedBox(width: 5),
                        const Text('Autosaved',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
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
                    color:
                        i == _index ? AppColors.amberLight : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => setState(() => _index = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_items[i].$2,
                                size: 19,
                                color: i == _index
                                    ? AppColors.emeraldDeep
                                    : const Color(0xFFBFE3D2)),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(_items[i].$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: i == _index
                                          ? AppColors.emeraldDeep
                                          : Colors.white,
                                      fontWeight: FontWeight.w700)),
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
