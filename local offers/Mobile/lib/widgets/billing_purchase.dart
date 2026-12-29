import 'package:flutter/material.dart';
import '../subscription.dart';

String billingDate(dynamic value) {
  if (value is! int) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(value).toLocal();
  return '${d.day}/${d.month}/${d.year}';
}

class BillingPurchase extends StatefulWidget {
  const BillingPurchase({super.key, required this.onSuccess});
  final VoidCallback onSuccess;
  @override
  State<BillingPurchase> createState() => _BillingPurchaseState();
}

class _BillingPurchaseState extends State<BillingPurchase>
    with WidgetsBindingObserver {
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) load();
  }

  Future<void> load() async {
    if (mounted) setState(() => busy = true);
    try {
      await refreshSubscription();
      if (mounted) setState(() => error = null);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pay() async {
    setState(() => busy = true);
    try {
      final state = await purchaseSubscription();
      if (!mounted) return;
      if (state['active'] == true) {
        widget.onSuccess();
      } else {
        setState(() =>
            error = 'Payment is pending. Check payment before trying again.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = billingState;
    final active = s?['active'] == true, trial = s?['trialAvailable'] == true;
    final amount = (s?['amount'] as num? ?? 0) / 100;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
          height: 54,
          child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF2D6A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14))),
              onPressed: busy
                  ? null
                  : active
                      ? widget.onSuccess
                      : s == null
                          ? load
                          : pay,
              child: Text(
                  busy
                      ? 'Checking…'
                      : active
                          ? 'View subscription →'
                          : s == null
                              ? 'Retry connection'
                              : trial
                                  ? 'Start 2 months free →'
                                  : amount <= 0
                                      ? 'Activate free plan →'
                                      : 'Pay ₹${amount.toStringAsFixed(0)} →',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)))),
      const SizedBox(height: 10),
      Text(
          active
              ? '${s?['trial'] == true ? 'Free trial' : 'Active plan'} · valid until ${billingDate(s?['expiresAt'])}'
              : 'Manual renewal. No automatic debit.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: Color(0xFF65748B))),
      if (error != null)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error!,
                style: const TextStyle(fontSize: 12, color: Colors.red))),
      if (s?['checkError'] != null)
        Text('${s!['checkError']}',
            style: const TextStyle(fontSize: 11, color: Colors.red)),
      TextButton(
          onPressed: busy ? null : load,
          child: const Text('Check payment / refresh status')),
      if ((s?['history'] as List?)?.isNotEmpty == true) ...[
        const Text('Payment history',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Color(0xFF312E81))),
        ...((s!['history'] as List).take(5).map((dynamic row) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
                '₹${((row['amount'] as num) / 100).toStringAsFixed(0)} · ${row['status']} · ${billingDate(row['createdAt'])}',
                style:
                    const TextStyle(fontSize: 11, color: Color(0xFF65748B))))))
      ]
    ]);
  }
}

class SubscriptionReceipt extends StatelessWidget {
  const SubscriptionReceipt({super.key});
  @override
  Widget build(BuildContext context) {
    final s = billingState;
    final history = s?['history'] as List? ?? [];
    final paid = history.where((dynamic p) => p['status'] == 'paid');
    final rows = <String, String>{
      'Start date': billingDate(s?['startsAt']),
      'Valid until': billingDate(s?['expiresAt']),
      'Renewal': 'Manual · no automatic debit',
      'Payment': s?['trial'] == true
          ? 'Free trial · ₹0'
          : paid.isNotEmpty
              ? 'Active plan · ₹${((paid.first['amount'] as num) / 100).toStringAsFixed(0)}'
              : 'Verified subscription'
    };
    return Column(
        children: rows.entries
            .map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified_user_outlined,
                          color: Color(0xFF3B82F6), size: 19),
                      const SizedBox(width: 9),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(e.key,
                                style: const TextStyle(
                                    color: Color(0xFF9AA0A8), fontSize: 11)),
                            Text(e.value,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E1B4B),
                                    fontSize: 12))
                          ]))
                    ])))
            .toList());
  }
}
