import 'package:flutter/material.dart';

class PlaylistScreen extends StatelessWidget {
  final Map<String, dynamic> arguments;

  const PlaylistScreen({Key? key, required this.arguments}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final playlistName = arguments['name'] as String? ?? 'Плейлист';
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(playlistName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(
                  Icons.queue_music_rounded,
                  size: 48,
                  color: colors.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                playlistName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Подборка появится здесь, когда загрузится её содержимое.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Вернуться в библиотеку'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
