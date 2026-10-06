import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import 'discover_screen.dart';

class DownloadsScreen extends StatelessWidget {
  final AppStore store;
  final VoidCallback onDiscover, onMembership;
  const DownloadsScreen({
    super.key,
    required this.store,
    required this.onDiscover,
    required this.onMembership,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeading(
        'Take your creativity offline',
        subtitle:
            'Your learning travels with you. Even when the internet doesn’t.',
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 24,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.storage_outlined, size: 26),
                Text(
                  '${(store.usedBytes / 1024 / 1024).toStringAsFixed(1)} MB used',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                DropdownButton<int>(
                  value: store.storageLimitMb,
                  underline: const SizedBox(),
                  items: [50, 100, 250, 500]
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text('$v MB limit'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (store.usedBytes > v! * 1024 * 1024) {
                      toast(
                        context,
                        'Remove downloads before lowering the storage limit.',
                      );
                      return;
                    }
                    store.setStorageLimit(v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: (store.usedBytes / (store.storageLimitMb * 1024 * 1024))
                  .clamp(0, 1),
              color: mint,
              backgroundColor: line,
              borderRadius: BorderRadius.circular(8),
              minHeight: 7,
            ),
            const SizedBox(height: 12),
            Text(
              kIsWeb
                  ? 'Videos are saved in this browser’s cache. Keep this app open for offline playback; browser cleanup can remove downloads.'
                  : 'Videos are saved on your device and play without an internet connection.',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 6),
            const Text(
              'This demo saves course videos hosted for this app. External free courses open on their provider’s website and use the provider’s own offline options.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      if (!store.hasAccess)
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: OutlinedButton(
            onPressed: onMembership,
            child: const Text('Get full access to offline learning'),
          ),
        ),
      for (final id in store.downloading.keys)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.course(id).title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: store.downloading[id],
                  color: mint,
                  backgroundColor: line,
                ),
                const SizedBox(height: 6),
                Text(
                  'Downloading ${(store.downloading[id]! * 100).round()}%…',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      for (final id in store.downloadErrors.keys)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.course(id).title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  store.downloadErrors[id]!,
                  style: const TextStyle(color: Colors.red),
                ),
                TextButton(
                  onPressed: () => store.download(store.course(id)),
                  child: const Text('Retry download'),
                ),
              ],
            ),
          ),
        ),
      if (store.downloads.isEmpty && store.downloading.isEmpty)
        EmptyState(
          icon: Icons.download_for_offline_outlined,
          title: 'Make room for a little inspiration',
          message: 'Open a class and download its sample to learn offline.',
          action: FilledButton(
            onPressed: onDiscover,
            child: const Text('Find a class to download'),
          ),
        ),
      for (final entry in store.downloads.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Panel(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 84,
                        height: 65,
                        child: Cover(store.course(entry.key).image),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.course(entry.key).title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${(entry.value['bytes'] / 1024 / 1024).toStringAsFixed(1)} MB · Ready offline',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove download',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final remove = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Remove this download?'),
                            content: const Text(
                              'Your chapter progress stays saved. You can download this class again.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Keep it'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Remove'),
                              ),
                            ],
                          ),
                        );
                        if (remove == true) {
                          try {
                            await store.removeDownload(entry.key);
                          } catch (_) {
                            if (context.mounted) {
                              toast(
                                context,
                                'Could not remove the download. Try again.',
                              );
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        openCourse(context, store, store.course(entry.key)),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Play offline sample'),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
