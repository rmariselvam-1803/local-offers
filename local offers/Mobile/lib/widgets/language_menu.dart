import 'package:flutter/material.dart';

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Language',
      color: const Color(0xFF1A2233),
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      offset: const Offset(0, 34),
      onSelected: (_) {},
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'English',
          child: Text(
            'English',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'English',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(width: 1),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 22,
          ),
        ],
      ),
    );
  }
}
