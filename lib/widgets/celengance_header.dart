import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../Screens/notification_screen.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';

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
  Size get preferredSize => const Size.fromHeight(64);

  String get _initials {
    final trimmed = name.trim();

    if (trimmed.isEmpty) return 'C';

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
    return Container(
      color: backgroundColor,

      child: SafeArea(
        bottom: false,

        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),

          child: SizedBox(
            height: 64,

            child: Row(
              children: [
                // MENU
                if (showMenu) ...[
                  IconButton(
                    tooltip: 'Menu',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 44,
                    ),
                    onPressed:
                        onMenuTap ??
                        () {
                          final scaffold = Scaffold.maybeOf(context);

                          if (scaffold?.hasDrawer == true) {
                            scaffold!.openDrawer();
                          }
                        },
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: AppColors.primary,
                      size: 25,
                    ),
                  ),

                  const SizedBox(width: 8),
                ],

                // OFFICIAL BRAND LOGO
                Expanded(
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        'assets/images/celengance_icon.svg',
                        width: 30,
                        height: 30,
                        fit: BoxFit.contain,
                      ),

                      const SizedBox(width: 8),

                      const Flexible(
                        child: Text(
                          'Celengance',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // OPTIONAL ACTION
                if (action != null) ...[action!, const SizedBox(width: 4)],

                // NOTIFICATION
                if (showBell) ...[
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed:
                        onBellTap ??
                        () {
                          showDialog(
                            context: context,
                            barrierDismissible: true,
                            barrierColor: Colors.black.withValues(alpha: 0.20),
                            builder: (_) => const NotificationScreen(),
                          );
                        },

                    icon: ValueListenableBuilder<int>(
                      valueListenable: NotificationService.instance.unreadCount,

                      builder: (context, unreadCount, _) {
                        return SizedBox(
                          width: 28,
                          height: 28,

                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 25,
                                color: AppColors.primary,
                              ),

                              if (unreadCount > 0)
                                Positioned(
                                  top: 1,
                                  right: 1,

                                  child: Container(
                                    width: 9,
                                    height: 9,

                                    decoration: BoxDecoration(
                                      color: AppColors.pink,
                                      shape: BoxShape.circle,

                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 4),
                ],

                // PROFILE AVATAR
                GestureDetector(
                  onTap: onAvatarTap,

                  child: Container(
                    width: 38,
                    height: 38,

                    decoration: BoxDecoration(
                      color: const Color.fromARGB(
                        255,
                        226,
                        247,
                        227,
                      ).withValues(alpha: 0.50),

                      shape: BoxShape.circle,

                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),

                    alignment: Alignment.center,

                    child: Text(
                      _initials,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// SLIVER HEADER
// ======================================================

class CelenganceSliverHeader extends StatelessWidget {
  final String name;
  final Color backgroundColor;
  final VoidCallback? onAvatarTap;

  const CelenganceSliverHeader({
    super.key,
    required this.name,
    this.backgroundColor = Colors.transparent,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return SliverPersistentHeader(
      pinned: true,

      delegate: _CelenganceHeaderDelegate(
        name: name,
        backgroundColor: backgroundColor,
        topPadding: topPadding,
        onAvatarTap: onAvatarTap,
      ),
    );
  }
}

class _CelenganceHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String name;
  final Color backgroundColor;
  final double topPadding;
  final VoidCallback? onAvatarTap;

  const _CelenganceHeaderDelegate({
    required this.name,
    required this.backgroundColor,
    required this.topPadding,
    this.onAvatarTap,
  });

  @override
  double get minExtent => 64 + topPadding;

  @override
  double get maxExtent => 64 + topPadding;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),

        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.80),

            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.40),
                width: 1,
              ),
            ),
          ),

          child: Material(
            color: Colors.transparent,

            child: CelenganceHeader(
              name: name,
              showMenu: false,
              backgroundColor: Colors.transparent,
              onAvatarTap: onAvatarTap,
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_CelenganceHeaderDelegate oldDelegate) {
    return name != oldDelegate.name ||
        backgroundColor != oldDelegate.backgroundColor ||
        topPadding != oldDelegate.topPadding ||
        onAvatarTap != oldDelegate.onAvatarTap;
  }
}
