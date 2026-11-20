import 'package:flutter/material.dart';

import '../data/api.dart';
import 'auth.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Soundify')),
      body: Center(
        child: TextButton(
          onPressed: () async {
            await Api.instance.logout();
            if (context.mounted) {
              Navigator.of(context)
                  .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
            }
          },
          child: const Text('خروج از حساب'),
        ),
      ),
    );
  }
}
