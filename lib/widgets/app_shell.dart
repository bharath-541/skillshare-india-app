import 'package:flutter/material.dart';

import '../providers/app_provider.dart';
import '../screens/learner/discover_screen.dart';
import '../screens/learner/learning_screen.dart';
import '../screens/learner/projects_screen.dart';
import '../screens/learner/workshops_screen.dart';
import '../screens/learner/downloads_screen.dart';
import '../screens/creator/teacher_screen.dart';
import '../screens/membership/membership_screen.dart';
import 'components.dart';
import '../config/theme.dart';
import '../screens/auth/account_screen.dart';
import '../services/action_service.dart';

class AppShell extends StatefulWidget {
  final AppStore store;
  const AppShell({super.key, required this.store});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  String query = '';
  final search = TextEditingController();
  final scroller = ScrollController();
  static const labels = [
    'Discover',
    'My learning',
    'Projects',
    'Workshops',
    'Downloads',
    'Teach on Skillshare',
    'Membership',
  ];
  static const icons = [
    Icons.explore_outlined,
    Icons.menu_book_outlined,
    Icons.folder_outlined,
    Icons.calendar_month_outlined,
    Icons.download_outlined,
    Icons.person_outline,
    Icons.workspace_premium_outlined,
  ];
  void navigate(int index) {
    setState(() {
      selected = index;
      query = '';
      search.clear();
    });
    if (scroller.hasClients) scroller.jumpTo(0);
    if (index == 5) widget.store.loadTeacherAnalytics();
    if (index == 6) widget.store.loadPayments();
  }

  @override
  void dispose() {
    search.dispose();
    scroller.dispose();
    super.dispose();
  }

  Widget brand() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'SKILLSHARE',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.45,
          color: Color(0xFF07192C),
        ),
      ),
      Container(
        width: 7,
        height: 7,
        margin: const EdgeInsets.only(left: 2, top: 14),
        decoration: const BoxDecoration(color: mint, shape: BoxShape.circle),
      ),
    ],
  );

  Widget sidebar({bool drawer = false}) => Container(
    width: 260,
    color: Colors.white,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 34),
              child: brand(),
            ),
            Expanded(
              child: ListView(
                children: List.generate(
                  labels.length,
                  (i) => Column(
                    children: [
                      if (i == 5)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 15),
                          child: Divider(),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Material(
                          color: selected == i ? paleMint : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              if (drawer) Navigator.pop(context);
                              navigate(i);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 13,
                              ),
                              child: Row(
                                children: [
                                  Icon(icons[i], size: 21),
                                  const SizedBox(width: 16),
                                  Text(
                                    labels[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: selected == i
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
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
              ),
            ),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: paleMint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.store.plan != null
                        ? '${widget.store.plan} membership'
                        : widget.store.trialStarted != null
                        ? '${widget.store.trialDays} days left'
                        : '7-day free trial',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.store.plan != null
                        ? 'Your next creative chapter starts here.'
                        : widget.store.trialStarted != null
                        ? 'Keep creating. Make the most of your full access.'
                        : 'A little curiosity goes a long way. Explore every class, free for 7 days.',
                    style: const TextStyle(fontSize: 12, height: 1.6),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: widget.store.busy || widget.store.initializing
                          ? null
                          : () async {
                              if (widget.store.trialStarted == null &&
                                  widget.store.plan == null) {
                                await runAction(
                                  context,
                                  widget.store,
                                  widget.store.startTrial,
                                  success: 'Your 7-day trial has started. Happy creating!',
                                );
                              } else {
                                navigate(6);
                              }
                            },
                      child: Text(
                        widget.store.trialStarted == null &&
                                widget.store.plan == null
                            ? 'Start free trial'
                            : 'View membership',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Made for curious creators in India',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
      ),
    ),
  );

  Widget page() {
    final s = widget.store;
    return switch (selected) {
      0 => DiscoverScreen(
        store: s,
        query: query,
        onLearning: () => navigate(1),
      ),
      1 => LearningScreen(store: s, onDiscover: () => navigate(0)),
      2 => ProjectsScreen(store: s),
      3 => WorkshopsScreen(store: s, onMembership: () => navigate(6)),
      4 => DownloadsScreen(
        store: s,
        onDiscover: () => navigate(0),
        onMembership: () => navigate(6),
      ),
      5 => TeacherScreen(store: s),
      _ => MembershipScreen(store: s),
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final wide = MediaQuery.sizeOf(context).width >= 1050;
      return Scaffold(
        drawer: wide ? null : Drawer(width: 260, child: sidebar(drawer: true)),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: selected < 4 ? selected : 4,
                backgroundColor: Colors.white,
                indicatorColor: paleMint,
                height: 72,
                onDestinationSelected: (i) {
                  if (i < 4) {
                    navigate(i);
                  } else {
                    showModalBottomSheet(
                      context: context,
                      showDragHandle: true,
                      builder: (context) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var n = 4; n < labels.length; n++)
                              ListTile(
                                leading: Icon(icons[n]),
                                title: Text(labels[n]),
                                onTap: () {
                                  Navigator.pop(context);
                                  navigate(n);
                                },
                              ),
                          ],
                        ),
                      ),
                    );
                  }
                },
                destinations: [
                  for (var i = 0; i < 4; i++)
                    NavigationDestination(
                      icon: Icon(icons[i], size: 22),
                      label: [
                        'Discover',
                        'Learning',
                        'Projects',
                        'Workshops',
                      ][i],
                    ),
                  const NavigationDestination(
                    icon: Icon(Icons.more_horiz),
                    label: 'More',
                  ),
                ],
              ),
        body: SafeArea(
          child: Row(
            children: [
              if (wide) sidebar(),
              if (wide) const VerticalDivider(width: 1),
              Expanded(
                child: Column(
                  children: [
                    if (widget.store.initializing)
                      const LinearProgressIndicator(minHeight: 2),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 28 : 18,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          if (!wide)
                            Builder(
                              builder: (context) => IconButton(
                                tooltip: 'Open navigation',
                                onPressed: () =>
                                    Scaffold.of(context).openDrawer(),
                                icon: const Icon(Icons.menu),
                              ),
                            ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 540,
                                ),
                                child: SizedBox(
                                  height: 46,
                                  child: TextField(
                                    controller: search,
                                    onChanged: (value) => setState(() {
                                      query = value;
                                      selected = 0;
                                    }),
                                    decoration: InputDecoration(
                                      hintText: wide
                                          ? 'What do you want to create?'
                                          : 'Find a class',
                                      prefixIcon: const Icon(
                                        Icons.search,
                                        color: muted,
                                        size: 21,
                                      ),
                                      suffixIcon: query.isEmpty
                                          ? null
                                          : IconButton(
                                              tooltip: 'Clear search',
                                              onPressed: () => setState(() {
                                                search.clear();
                                                query = '';
                                              }),
                                              icon: const Icon(
                                                Icons.close,
                                                size: 18,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          TextButton(
                            onPressed:
                                widget.store.busy || widget.store.initializing
                                ? null
                                : () => showAccount(context, widget.store),
                            child: widget.store.signedIn
                                ? Avatar(
                                    widget.store.user?['name'] ?? 'Creator',
                                    size: 38,
                                  )
                                : const Text('Sign in'),
                          ),
                        ],
                      ),
                    ),
                    if (widget.store.persistenceError != null)
                      MaterialBanner(
                        content: Text(widget.store.persistenceError!),
                        actions: [
                          TextButton(
                            onPressed:
                                widget.store.busy || widget.store.initializing
                                ? null
                                : widget.store.refresh,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: scroller,
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 20,
                          4,
                          wide ? 28 : 20,
                          32,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1400),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                page(),
                                const SizedBox(height: 40),
                                const Divider(),
                                const SizedBox(height: 14),
                                const Text(
                                  'ITM Skills University · Semester V · Skillshare India case study',
                                  style: TextStyle(color: muted, fontSize: 11),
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
            ],
          ),
        ),
      );
    },
  );
}
