import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../state/permission_provider.dart';
import '../home/home_screen.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PermissionProvider>().checkAccess();
    });
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PermissionProvider>(
      builder: (context, provider, _) {
        if (provider.state == PermissionUiState.granted) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _goHome());
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Allow Access')),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.folder_open, size: 88, color: AppColors.tealGreen),
                const SizedBox(height: 24),
                const Text(
                  'Select the WhatsApp status folder',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                const Text(
                  'On the next screen, Android will show a folder picker. '
                  'Tap through:\n\n'
                  'Android > media > com.whatsapp > WhatsApp > Media > .Statuses\n\n'
                  'then tap "Use this folder". This is a one-time setup - '
                  'exactly how Android requires status-saver apps to work '
                  'from Android 11 onward. On older phones we\'ll just show '
                  'a normal permission popup instead.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 32),
                if (provider.state == PermissionUiState.checking)
                  const CircularProgressIndicator()
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: provider.requestAccess,
                      child: const Text('Continue'),
                    ),
                  ),
                if (provider.state == PermissionUiState.permanentlyDenied) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Access was permanently denied. Please enable it manually '
                    'from Settings > Apps > WhatStatus > Permissions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
