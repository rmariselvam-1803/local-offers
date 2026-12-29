import 'package:flutter/material.dart';

enum AccountKind { customer, owner }

class AccountNavBar extends StatelessWidget {
  const AccountNavBar({
    super.key,
    required this.account,
    required this.onHome,
    this.onSearch,
    this.onProfile,
    this.onAddPost,
    this.searchSelected = true,
    this.profileSelected = false,
    this.homeSelected = false,
    this.addPostActive = false,
  });

  final AccountKind account;
  final VoidCallback onHome;
  final VoidCallback? onSearch;
  final VoidCallback? onProfile;
  final VoidCallback? onAddPost;
  final bool searchSelected;
  final bool profileSelected;
  final bool homeSelected;
  final bool addPostActive;

  @override
  Widget build(BuildContext context) {
    final owner = account == AccountKind.owner;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEDEDED))),
      ),
      child: SizedBox(
        height: owner ? 64 : 62,
        child: Row(
          children: [
            _NavSlot(icon: Icons.home_rounded, label: 'Home', selected: homeSelected, onTap: onHome),
            if (owner) _AddPostSlot(onTap: onAddPost, active: addPostActive),
            _NavSlot(icon: Icons.search_rounded, label: 'Search', selected: searchSelected, onTap: onSearch),
            _NavSlot(
              icon: profileSelected ? Icons.person : Icons.person_outline_rounded,
              label: 'Profile',
              selected: profileSelected,
              onTap: onProfile,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFFFF3B3B) : const Color(0xFF8E8E93);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPostSlot extends StatelessWidget {
  const _AddPostSlot({this.onTap, this.active = false});

  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const idle = Color(0xFF8E8E93);
    const live = Color(0xFFFF1430);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? live : Colors.transparent,
                border: Border.all(color: active ? live : idle, width: 1.6),
              ),
              child: Icon(Icons.add, color: active ? Colors.white : idle, size: 20),
            ),
            const SizedBox(height: 2),
            Text('Add Post', style: TextStyle(color: active ? live : idle, fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

void popToHome(BuildContext context, AccountKind account) {
  final home = account == AccountKind.owner ? 'owner-home' : 'customer-home';
  Navigator.of(context).popUntil(
    (route) => route.settings.name == home || route.isFirst,
  );
}
