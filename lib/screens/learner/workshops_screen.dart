import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../models/app_models.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../../services/action_service.dart';

const monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
DateTime indiaTime(DateTime date) =>
    date.toUtc().add(const Duration(hours: 5, minutes: 30));
String workshopDate(DateTime date) {
  final d = indiaTime(date);
  final minute = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${monthNames[d.month - 1]} · ${d.hour.toString().padLeft(2, '0')}:$minute IST';
}

class WorkshopsScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onMembership;
  const WorkshopsScreen({
    super.key,
    required this.store,
    required this.onMembership,
  });
  @override
  State<WorkshopsScreen> createState() => _WorkshopsScreenState();
}

class _WorkshopsScreenState extends State<WorkshopsScreen> {
  String? day;
  bool bookedOnly = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final list = s.workshops
        .where(
          (w) =>
              (day == null || workshopDate(w.date).split(' · ').first == day) &&
              (!bookedOnly || s.bookings.contains(w.id)),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          'A little more creative, together',
          subtitle:
              'Live workshops. Small groups. Space to ask, make and share.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Your workshop calendar',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilterChip(
                    label: const Text('My bookings'),
                    selected: bookedOnly,
                    onSelected: (v) => setState(() => bookedOnly = v),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('All dates'),
                    selected: day == null,
                    onSelected: (_) => setState(() => day = null),
                  ),
                  for (final date
                      in s.workshops
                          .map((w) => workshopDate(w.date).split(' · ').first)
                          .toSet())
                    ChoiceChip(
                      label: Text(date),
                      selected: day == date,
                      onSelected: (_) => setState(() => day = date),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'All sessions use Indian Standard Time (IST).',
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        if (list.isEmpty)
          const EmptyState(
            icon: Icons.event_available_outlined,
            title: 'A little space in your calendar',
            message: 'Choose another date or book a workshop below.',
          ),
        ResponsiveGrid(
          children: list.map((w) {
            final booked = s.bookings.contains(w.id);
            final past = w.date.isBefore(DateTime.now().toUtc());
            return Panel(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: AspectRatio(aspectRatio: 2, child: Cover(w.image)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workshopDate(w.date),
                          style: const TextStyle(
                            color: Color(0xFF008E6B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          w.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'With ${w.teacher}',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Tag(w.category),
                            Tag('${w.minutes} min'),
                            Tag('${w.seats} seats available'),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: past
                                ? null
                                : () async {
                                    if (!s.hasAccess && !booked) {
                                      toast(
                                        context,
                                        'Start your free trial or choose a plan to book workshops.',
                                      );
                                      widget.onMembership();
                                      return;
                                    }
                                    await runAction(
                                      context,
                                      s,
                                      () => s.toggleBooking(w.id),
                                      success: booked
                                          ? 'Your booking has been cancelled.'
                                          : 'You’re booked! Your seat is saved to your account.',
                                    );
                                  },
                            icon: Icon(
                              booked ? Icons.check : Icons.event_available,
                              size: 18,
                            ),
                            label: Text(
                              past
                                  ? 'Session ended'
                                  : booked
                                  ? 'Booked · Cancel seat'
                                  : 'Book your seat',
                            ),
                          ),
                        ),
                        if (booked)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: TextButton.icon(
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => WorkshopRoom(workshop: w),
                              ),
                              icon: const Icon(
                                Icons.video_call_outlined,
                                size: 19,
                              ),
                              label: const Text('Preview workshop room'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        const Text(
          'Bookings are saved to your account. Workshop rooms are previews; live video conferencing is not connected.',
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }
}

class WorkshopRoom extends StatefulWidget {
  final Workshop workshop;
  const WorkshopRoom({super.key, required this.workshop});
  @override
  State<WorkshopRoom> createState() => _WorkshopRoomState();
}

class _WorkshopRoomState extends State<WorkshopRoom> {
  final message = TextEditingController();
  final messages = <String>[
    'Session guide: Welcome! Write down one thing you want to explore today.',
  ];
  bool raised = false;
  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.workshop.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Leave workshop room',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 170,
              width: double.infinity,
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.groups_outlined, color: mint, size: 40),
                  SizedBox(height: 12),
                  Text(
                    'Workshop room preview',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Local interaction demo · no live connection',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => setState(() => raised = !raised),
              icon: Icon(
                raised ? Icons.check : Icons.back_hand_outlined,
                size: 19,
              ),
              label: Text(
                raised ? 'Hand raised · Lower hand' : 'Raise your hand',
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Session discussion',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            const SizedBox(height: 12),
            for (final m in messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(m),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: message,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'Your question'),
            ),
            FilledButton(
              onPressed: () {
                if (message.text.trim().isEmpty) return;
                setState(() {
                  messages.add('You: ${message.text.trim()}');
                  message.clear();
                });
              },
              child: const Text('Send to local discussion'),
            ),
          ],
        ),
      ),
    ),
  );
}
