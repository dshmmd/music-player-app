import 'package:flutter/material.dart';

import '../biometric.dart';
import '../data/api.dart';
import '../data/models.dart';
import '../data/settings.dart';
import '../device_check.dart';
import '../track_widgets.dart';
import '../widgets.dart';
import 'logs.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<User> _me = Api.instance.me();
  final _device = checkDevice();
  bool _biometric = false;

  @override
  void initState() {
    super.initState();
    Biometric.enabled.then((v) {
      if (mounted) setState(() => _biometric = v);
    });
  }

  Future<void> _toggleBiometric(bool on) async {
    if (on && !await Biometric.available) {
      if (mounted) showMessage(context, 'حسگر بیومتریک فعالی روی این دستگاه پیدا نشد');
      return;
    }
    // Confirm it's really the owner before turning it on or off.
    if (!await Biometric.authenticate('برای تغییر ورود بیومتریک هویت خود را تأیید کنید')) return;
    await Biometric.setEnabled(on);
    setState(() => _biometric = on);
  }

  @override
  Widget build(BuildContext context) {
    final settings = Settings.instance;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('پروفایل')),
      body: ListView(
        children: [
          SizedBox(
            height: 150,
            child: AsyncView(
              future: _me,
              onRetry: () => setState(() => _me = Api.instance.me()),
              builder: (context, user) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: scheme.primaryContainer,
                    child: Text(
                      user.username.isEmpty ? '?' : user.username[0].toUpperCase(),
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(user.displayName ?? user.username, style: Theme.of(context).textTheme.titleMedium),
                  Text(user.email, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          const _Section('امنیت'),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: const Text('ورود با اثر انگشت'),
            subtitle: const Text('هنگام باز کردن برنامه هویت شما بررسی می‌شود'),
            value: _biometric,
            onChanged: _toggleBiometric,
          ),
          FutureBuilder<DeviceStatus>(
            future: _device,
            builder: (context, s) {
              final d = s.data;
              return ListTile(
                leading: Icon(
                  d == null ? Icons.shield_outlined : (d.secure ? Icons.verified_user : Icons.gpp_bad),
                  color: d == null ? null : (d.secure ? Colors.green : scheme.error),
                ),
                title: const Text('وضعیت امنیتی دستگاه'),
                subtitle: Text(
                  d == null
                      ? 'در حال بررسی…'
                      : [
                          d.rooted ? 'روت شده ⚠️' : 'روت نشده ✓',
                          d.emulator ? 'شبیه‌ساز ⚠️' : 'دستگاه واقعی ✓',
                        ].join('  •  '),
                ),
              );
            },
          ),
          const _Section('تنظیمات'),
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('حالت تاریک'),
              value: settings.themeMode == ThemeMode.dark,
              onChanged: settings.setDark,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('گزارش ارتباط با سرور'),
            subtitle: const Text('درخواست‌ها و پاسخ‌های رد و بدل شده با سرور'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LogsScreen())),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: scheme.error),
            title: Text('خروج از حساب', style: TextStyle(color: scheme.error)),
            onTap: Api.instance.logout,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(
      title,
      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
    ),
  );
}
