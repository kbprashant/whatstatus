import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/usecases/share_status.dart';
import '../../state/status_list_provider.dart';
import '../preview/status_preview_screen.dart';
import 'widgets/status_action_sheet.dart';
import 'widgets/status_grid_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _shareStatus = const ShareStatus();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatusListProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WhatStatus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<StatusListProvider>().load(),
          ),
        ],
      ),
      body: Consumer<StatusListProvider>(
        builder: (context, provider, _) {
          switch (provider.state) {
            case StatusListState.idle:
            case StatusListState.loading:
              return const Center(child: CircularProgressIndicator());
            case StatusListState.error:
              return _MessageView(
                icon: Icons.error_outline,
                message:
                    'Something went wrong.\n${provider.errorMessage ?? ''}',
                onRetry: provider.load,
              );
            case StatusListState.empty:
              return _MessageView(
                icon: Icons.image_search,
                message: 'No statuses found right now.\n'
                    'Open WhatsApp, view a few contacts\' statuses, then come back.',
                onRetry: provider.load,
              );
            case StatusListState.loaded:
              return RefreshIndicator(
                onRefresh: provider.load,
                child: MasonryGridView.count(
                  padding: const EdgeInsets.all(10),
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  itemCount: provider.items.length,
                  itemBuilder: (context, index) {
                    final item = provider.items[index];
                    return StatusGridTile(
                      item: item,
                      isSaved: provider.isSaved(item),
                      onTap: () {
                        debugPrint('>>> TILE TAPPED: ${item.contentUri}');
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StatusPreviewScreen(item: item),
                          ),
                        );
                      },
                      onLongPress: () => showStatusActionSheet(
                        context: context,
                        item: item,
                        shareStatus: _shareStatus,
                        onSave: () async {
                          final path = await provider.save(item);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Saved to $path')),
                          );
                        },
                      ),
                    );
                  },
                ),
              );
          }
        },
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback onRetry;

  const _MessageView(
      {required this.icon, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
