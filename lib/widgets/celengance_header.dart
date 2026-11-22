import 'package:flutter/material.dart';

import '../Screens/notification_screen.dart';
import '../services/notification_service.dart';

class CelenganceHeader extends StatelessWidget implements PreferredSizeWidget {
  final String name;
  final bool showMenu;
  final bool showBell;
  final VoidCallback? onMenuTap;
  final VoidCallback? onBellTap;
  final VoidCallback? onAvatarTap;
  final Color backgroundColor;
  final Widget? action;

  const CelenganceHeader({
    super.key,
    this.name = '',
    this.showMenu = false,
    this.showBell = true,
    this.onMenuTap,
    this.onBellTap,
    this.onAvatarTap,
    this.backgroundColor = Colors.transparent,
    this.action,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  String get _initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'JD';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.length >= 2
        ? trimmed.substring(0, 2).toUpperCase()
        : trimmed.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);

    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              // ======================================================
              // HAMBURGER BUTTON (Secondary Button in Figma)
              // ======================================================
              if (showMenu)
                GestureDetector(
                  onTap:
                      onMenuTap ??
                      () {
                        if (Scaffold.of(context).hasDrawer) {
                          Scaffold.of(context).openDrawer();
                        }
                      },
                  child: Container(
                    width: 32,
                    height: 32,
                    color: Colors.transparent,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 3.4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        const SizedBox(height: 3.4),
                        Container(
                          width: 22,
                          height: 3.4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        const SizedBox(height: 3.4),
                        Container(
                          width: 22,
                          height: 3.4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const SizedBox(width: 32),

              // ======================================================
              // BRAND LOGO (Centered)
              // ======================================================
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: forest,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        '✦',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Celengance',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: forest,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),

              // ======================================================
              // BELL & AVATAR
              // ======================================================
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (action != null) ...[action!, const SizedBox(width: 8)],
                  if (showBell) ...[
                    GestureDetector(
                      onTap:
                          onBellTap ??
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationScreen(),
                            ),
                          ),
                      child: ValueListenableBuilder<int>(
                        valueListenable:
                            NotificationService.instance.unreadCount,
                        builder: (context, unreadCount, _) => SizedBox(
                          width: 28,
                          height: 28,
                          child: Stack(
                            children: [
                              const Align(
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.notifications_none_rounded,
                                  size: 24,
                                  color: Color(0xFF888888),
                                ),
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  top: 1,
                                  right: 1,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF788D),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  GestureDetector(
                    onTap: onAvatarTap,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF1A1A1A),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initials,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CelenganceSliverHeader extends StatelessWidget {
  final String name;
  final Color backgroundColor;

  const CelenganceSliverHeader({
    super.key,
    required this.name,
    this.backgroundColor = Colors.transparent,
  });

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _CelenganceHeaderDelegate(name, backgroundColor),
  );
}

class _CelenganceHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String name;
  final Color backgroundColor;

  const _CelenganceHeaderDelegate(this.name, this.backgroundColor);

  @override
  double get minExtent => 64;

  @override
  double get maxExtent => 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => CelenganceHeader(
    name: name,
    showMenu: false,
    backgroundColor: backgroundColor,
  );

  @override
  bool shouldRebuild(_CelenganceHeaderDelegate oldDelegate) =>
      name != oldDelegate.name ||
      backgroundColor != oldDelegate.backgroundColor;
}
