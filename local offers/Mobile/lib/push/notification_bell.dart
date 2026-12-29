import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../widgets/home_post_feed.dart';
import 'push_controls.dart';
import 'push_transport.dart';

Future<List<Map<String, dynamic>>> _loadNotifications() async {
  final data = jsonDecode(await readInbox()) as List;
  return data.cast<Map<String, dynamic>>();
}

bool _unread(Map<String, dynamic> item) => item['isRead'] == 0;

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _count = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final items = await _loadNotifications();
      if (mounted) setState(() => _count = items.where(_unread).length);
    } catch (_) {
      // The inbox can retry when opened.
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Notifications',
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => Theme(
              data: ThemeData(
                useMaterial3: true,
                fontFamily: 'Poppins',
                fontFamilyFallback: const ['Segoe UI', 'Roboto'],
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFFF3B4A),
                  brightness: Brightness.light,
                ),
                scaffoldBackgroundColor: Colors.white,
                appBarTheme: const AppBarTheme(
                  backgroundColor: Colors.white,
                  foregroundColor: Color(0xFF1A1A1A),
                  surfaceTintColor: Colors.transparent,
                ),
                bottomSheetTheme:
                    const BottomSheetThemeData(backgroundColor: Colors.white),
              ),
              child: const _NotificationInbox(),
            ),
          ));
          if (mounted) await _refresh();
        },
        icon: Badge(
          isLabelVisible: _count > 0,
          label: Text('$_count'),
          child: const Icon(Icons.notifications_none_rounded,
              color: Color(0xFF1A1A1A)),
        ),
      );
}

class _NotificationInbox extends StatefulWidget {
  const _NotificationInbox();

  @override
  State<_NotificationInbox> createState() => _NotificationInboxState();
}

class _NotificationInboxState extends State<_NotificationInbox> {
  late Future<List<Map<String, dynamic>>> _items;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _items = _loadNotifications();
  }

  Future<void> _refresh() async {
    setState(() => _items = _loadNotifications());
    try {
      await _items;
    } catch (_) {
      // The FutureBuilder shows the retry action.
    }
  }

  Future<void> _select(List<Map<String, dynamic>> items,
      {String? postId}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final ids = items.where(_unread).map((item) => item['id']).toList();
      if (ids.isNotEmpty) {
        await markInboxRead(jsonEncode(ids));
        if (mounted) await _refresh();
      }
      if (postId != null && mounted) {
        final post = jsonDecode(await readNotificationOffer(postId))
            as Map<String, dynamic>;
        if (mounted) openStoredPost(context, post);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not open this update. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            IconButton(
              tooltip: 'Device notification settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: PushControls(),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _items,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: OutlinedButton(
                  onPressed: _refresh,
                  child: const Text('Could not load notifications. Retry'),
                ),
              );
            }
            final items = snapshot.data ?? [];
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  if (items.any(_unread))
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : () => _select(items),
                        child: const Text('Mark all as read'),
                      ),
                    ),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('No notifications yet')),
                    ),
                  for (final item in items)
                    ListTile(
                      leading: Icon(item['postId'] == null
                          ? Icons.notifications_outlined
                          : Icons.local_offer_outlined),
                      title: Text(item['title'] as String),
                      subtitle: Text(item['body'] as String),
                      trailing: _unread(item)
                          ? Icon(Icons.circle,
                              size: 9,
                              color: Theme.of(context).colorScheme.primary)
                          : null,
                      onTap: _busy
                          ? null
                          : () => _select([item],
                              postId: item['postId'] as String?),
                    ),
                ],
              ),
            );
          },
        ),
      );
}
