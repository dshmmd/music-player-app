import 'package:flutter/material.dart';

import '../data/net_log.dart';

/// Shows every call the app made to the backend, newest first.
class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final log = NetLog.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('گزارش ارتباط با سرور'),
        actions: [IconButton(tooltip: 'پاک کردن', onPressed: log.clear, icon: const Icon(Icons.delete_sweep_outlined))],
      ),
      body: ListenableBuilder(
        listenable: log,
        builder: (context, _) => log.entries.isEmpty
            ? const Center(child: Text('هنوز درخواستی ثبت نشده است'))
            : ListView.separated(
                itemCount: log.entries.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => _LogTile(log.entries[i]),
              ),
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile(this.e);
  final LogEntry e;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = e.ok ? Colors.green : scheme.error;
    final uri = Uri.parse(e.url);
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    final time =
        '${e.time.hour.toString().padLeft(2, '0')}:${e.time.minute.toString().padLeft(2, '0')}:${e.time.second.toString().padLeft(2, '0')}';
    // Requests are technical data, keep them left-to-right.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
          child: Text(
            '${e.status ?? 'ERR'}',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text('${e.method} ${uri.path}', style: mono, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text('$time • ${e.ms} ms', style: const TextStyle(fontSize: 12)),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          SelectableText(e.url, style: mono),
          for (final (label, body) in [('Request', e.request), ('Response', e.response)])
            if (body.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(body.length > 4000 ? '${body.substring(0, 4000)}\n…' : body, style: mono),
              ),
            ],
        ],
      ),
    );
  }
}
