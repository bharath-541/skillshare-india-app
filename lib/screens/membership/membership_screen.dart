import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../auth/account_screen.dart';
import '../../services/action_service.dart';

String paymentDate(Map<String, dynamic> payment) {
  final value = payment['date']?.toString() ?? '';
  return value.length >= 10 ? value.substring(0, 10) : 'Date unavailable';
}

class MembershipScreen extends StatefulWidget {
  final AppStore store;
  const MembershipScreen({super.key, required this.store});
  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  final email = TextEditingController();
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.store.loadPayments();
  }

  Future<void> activatePlan(String name, String price) async {
    final s = widget.store;
    if (!s.signedIn) {
      await showAccount(context, s);
      if (!mounted || !s.signedIn) return;
    }
    final ok = await s.selectPlan(name);
    if (mounted) {
      toast(
        context,
        s.localOnly && ok
            ? '$name membership activated.'
            : s.paymentMessage ?? 'Could not start checkout.',
      );
    }
  }

  Widget plan(
    String name,
    String price,
    String period,
    String detail,
    bool featured,
  ) {
    final active = widget.store.plan == name;
    if (MediaQuery.sizeOf(context).width < 600) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: featured ? ink : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: line),
        ),
        child: DefaultTextStyle(
          style: TextStyle(color: featured ? Colors.white : ink),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (featured) const Tag('Save 48%'),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    price,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(period, style: const TextStyle(fontSize: 12)),
                ],
              ),
              const SizedBox(height: 10),
              Text(detail, style: const TextStyle(fontSize: 12, height: 1.5)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: featured
                      ? FilledButton.styleFrom(
                          backgroundColor: mint,
                          foregroundColor: ink,
                        )
                      : null,
                  onPressed: active || widget.store.busy
                      ? null
                      : () => activatePlan(name, '$price $period'),
                  child: Text(
                    active
                        ? 'Current plan'
                        : widget.store.busy
                        ? 'Please wait…'
                        : 'Continue · $price',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: featured ? ink : Colors.white,
        border: Border.all(color: featured ? ink : line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle(
        style: TextStyle(color: featured ? Colors.white : ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (featured) const Tag('Save 48%'),
              ],
            ),
            const SizedBox(height: 26),
            Text(
              price,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              period,
              style: TextStyle(
                fontSize: 13,
                color: featured ? Colors.white70 : muted,
              ),
            ),
            const SizedBox(height: 18),
            Text(detail, style: const TextStyle(fontSize: 13, height: 1.6)),
            const SizedBox(height: 24),
            for (final text in [
              'Unlimited creative classes',
              'Projects and peer feedback',
              'Offline sample downloads',
              'Interactive workshop bookings',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.check,
                      size: 17,
                      color: featured ? mint : const Color(0xFF008D6A),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(text, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: featured
                    ? FilledButton.styleFrom(
                        backgroundColor: mint,
                        foregroundColor: ink,
                      )
                    : null,
                onPressed: active || widget.store.busy
                    ? null
                    : () => activatePlan(name, '$price $period'),
                child: Text(active ? 'Current plan' : 'Continue · $price'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            'Invest in your next chapter',
            subtitle: 'One membership. A world of creative possibilities.',
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: paleMint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.plan != null
                      ? 'You’re on the ${s.plan} plan'
                      : s.trialStarted == null
                      ? 'Find your spark. Try 7 days free.'
                      : s.trialDays > 0
                      ? '${s.trialDays} days of creativity left in your trial'
                      : 'Your trial has ended. Keep your creativity going.',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.trialStarted == null
                      ? 'Full access to classes, projects, workshops and offline sample downloads. No card required.'
                      : s.plan != null
                      ? 'Your membership is active. Enjoy your next creative chapter.'
                      : 'Your progress and projects stay with you after your trial ends.',
                ),
                const SizedBox(height: 16),
                if (s.trialStarted == null && s.plan == null)
                  FilledButton(
                    onPressed: s.busy
                        ? null
                        : () => runAction(
                            context,
                            s,
                            s.startTrial,
                            success: 'Your 7-day trial is active.',
                          ),
                    child: const Text('Start my free trial'),
                  ),
                if (s.planExpires != null && s.plan != null)
                  Text(
                    'Valid until ${s.planExpires!.toLocal().day}/${s.planExpires!.toLocal().month}/${s.planExpires!.toLocal().year} · No automatic renewal',
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          ResponsiveGrid(
            children: [
              plan(
                'Monthly',
                '₹799',
                '/ month',
                'Explore at your own pace, one month at a time.',
                false,
              ),
              plan(
                'Annual',
                '₹4,999',
                '/ year',
                'About ₹417 per month. Save 48% compared with monthly billing.',
                true,
              ),
              plan(
                'Team',
                '₹2,999',
                '/ month · 5 members',
                'Shared access for your studio, team or creative circle.',
                false,
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Secure checkout by Razorpay. Test payments are simulated; no real money moves. Membership lasts 30 or 365 days and does not renew automatically.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 16),
          if (!s.paymentsConfigured && !s.localOnly)
            const Panel(
              child: Text(
                'Online checkout is currently unavailable. Please try again later.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          if (s.paymentMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(s.paymentMessage!),
            ),
          if (s.paymentHistory.isNotEmpty) ...[
            const SizedBox(height: 24),
            const SectionHeading('Payment history'),
            for (final payment in s.paymentHistory)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${payment['plan']} · ₹${((payment['amount'] as num) / 100).toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${payment['status'] == 'paid'
                            ? 'Captured'
                            : payment['status'] == 'created'
                            ? 'Awaiting payment'
                            : payment['status']} · ${paymentDate(payment)}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      if (payment['paymentId'] != null) ...[
                        const SizedBox(height: 4),
                        SelectableText(
                          'Razorpay payment ID · ${payment['paymentId']}',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                      SelectableText(
                        'Order ID · ${payment['orderId']}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      if (payment['status'] != 'paid')
                        TextButton(
                          onPressed: s.busy
                              ? null
                              : () async {
                                  await s.reconcilePayment(payment['id']);
                                  if (context.mounted) {
                                    toast(
                                      context,
                                      s.paymentMessage ?? 'Status updated.',
                                    );
                                  }
                                },
                          child: const Text('Check payment status'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 32),
          const SectionHeading(
            'A creative circle of your own',
            subtitle:
                'Team member management · 5 shared-access seats, including you',
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.plan != 'Team')
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Choose the Team plan to manage shared access.',
                      style: TextStyle(color: muted),
                    ),
                  ),
                Text(
                  '${s.members.length} / 5 seats',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                for (final member in s.members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(member),
                    title: Text(member, style: const TextStyle(fontSize: 13)),
                    subtitle: Text(
                      member == s.members.first ? 'Owner' : 'Shared access',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                    trailing: member == s.members.first
                        ? null
                        : IconButton(
                            tooltip: 'Remove team member',
                            onPressed: s.plan == 'Team' && !s.busy
                                ? () => runAction(
                                    context,
                                    s,
                                    () => s.removeMember(member),
                                  )
                                : null,
                            icon: const Icon(
                              Icons.person_remove_outlined,
                              size: 20,
                            ),
                          ),
                  ),
                const SizedBox(height: 18),
                TextField(
                  controller: email,
                  enabled: s.plan == 'Team' && s.members.length < 5,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Member email',
                    hintText: 'creator@example.com',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: s.plan == 'Team' && s.members.length < 5
                      ? () async {
                          final error = await s.addMember(email.text);
                          if (!context.mounted) return;
                          if (error != null) {
                            toast(context, error);
                          } else {
                            email.clear();
                            toast(
                              context,
                              'Member added. Shared access is active for their registered account.',
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Add team member'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
