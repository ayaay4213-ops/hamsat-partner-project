import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

class WelcomeIntroScreen extends StatefulWidget {
  const WelcomeIntroScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<WelcomeIntroScreen> createState() => _WelcomeIntroScreenState();
}

class _WelcomeIntroScreenState extends State<WelcomeIntroScreen> {
  late final VideoPlayerController _controller;
  bool _videoReady = false;
  bool _videoFailed = false;

  static const _videoUrl =
      'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/%D8%AE%D9%84%D9%81%D9%8A%D8%A9%20%D8%A7%D9%84%D8%A7%D9%8A%D9%85%D9%8A%D9%84/bayramovaraya56_pindown.io_1796927930.mp4';

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(_videoUrl));
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      await _controller.initialize().timeout(const Duration(seconds: 15));
      await _controller.setLooping(true);
      await _controller.setVolume(1);
      await _controller.play();
      if (mounted) setState(() => _videoReady = true);
    } catch (_) {
      if (mounted) setState(() => _videoFailed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: HamsatApp.background,
      body: ColoredBox(
        color: HamsatApp.background,
        child: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_videoReady)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 520,
                        maxHeight: 420,
                      ),
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: VideoPlayer(_controller),
                        ),
                      ),
                    ),
                  ),
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF20180E), Color(0xFF090806)],
                    ),
                  ),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55000000), Color(0xCC000000)],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            color: HamsatApp.gold,
                            size: 17,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'H A M S A T',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: HamsatApp.gold,
                              letterSpacing: 5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(
                            Icons.auto_awesome,
                            color: HamsatApp.gold,
                            size: 17,
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text(
                            'HAMSAT',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: HamsatApp.gold,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.introHeadline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.introSubline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          if (!_videoReady && !_videoFailed) ...[
                            const SizedBox(height: 20),
                            const CircularProgressIndicator(
                              color: HamsatApp.gold,
                            ),
                          ],
                          if (_videoFailed)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                l10n.videoFallback,
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: widget.onContinue,
                          style: FilledButton.styleFrom(
                            backgroundColor: HamsatApp.gold,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 17),
                          ),
                          child: Text(
                            l10n.startNow,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
