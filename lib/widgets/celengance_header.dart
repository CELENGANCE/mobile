import 'package:flutter/material.dart';

const _headerForest = Color(0xFF123B27);
const _headerBackground = Color(0xFFF4F7F4);

class CelenganceHeader extends StatelessWidget implements PreferredSizeWidget {
  final String name;
  final Widget? action;
  final Color backgroundColor;

  const CelenganceHeader({
    super.key,
    this.name = '',
    this.action,
    this.backgroundColor = _headerBackground,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final trimmedName = name.trim();
    final initial = trimmedName.isEmpty
        ? 'C'
        : trimmedName.substring(0, 1).toUpperCase();

    return Container(
      height: preferredSize.height,
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: _headerForest,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.savings_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Celengance',
            style: TextStyle(
              color: _headerForest,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          if (action != null) ...[action!, const SizedBox(width: 10)],
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFDDE8DF),
            child: Text(
              initial,
              style: const TextStyle(
                color: _headerForest,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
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
    this.backgroundColor = _headerBackground,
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
  ) => CelenganceHeader(name: name, backgroundColor: backgroundColor);

  @override
  bool shouldRebuild(_CelenganceHeaderDelegate oldDelegate) =>
      name != oldDelegate.name ||
      backgroundColor != oldDelegate.backgroundColor;
}
