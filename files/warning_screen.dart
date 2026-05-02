import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/warning_service.dart';

/// WarningScreen — Phase 3
///
/// The climax. Launched inside WarningActivity (its own FlutterActivity).
/// 
/// Flow:
///   1. Activity opens → Kotlin already spiked volume.
///   2. We fetch the intercepted app name from Kotlin.
///   3. Video starts playing instantly (autoplay).
///   4. Audio SFX fires ~300ms in for dramatic sync.
///   5. On video end → video freezes on last frame + buttons appear.
///   6. "I'll cook"    → WarningService.dismiss()
///      "I'm desperate" → WarningService.startCooldown()
class WarningScreen extends StatefulWidget {
  const WarningScreen({super.key});
  @override
  State<WarningScreen> createState() => _WarningScreenState();
}

class _WarningScreenState extends State<WarningScreen>
    with SingleTickerProviderStateMixin {
  late VideoPlayerController _video;
  late AudioPlayer _audio;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  String _appName = 'that food app';
  bool _videoReady  = false;
  bool _showButtons = false;
  bool _dismissed   = false;

  @override
  void initState() {
    super.initState();

    // Full immersion — hide status + nav bars
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _audio = AudioPlayer();

    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    _init();
  }

  Future<void> _init() async {
    // Fetch which app was intercepted
    final info = await WarningService.getInterceptedApp();
    if (mounted) setState(() => _appName = info['appName'] ?? 'that food app');

    // Set up video
    _video = VideoPlayerController.asset('assets/media/slap_video.mp4');
    await _video.initialize();

    _video.addListener(_onVideoUpdate);

    if (mounted) {
      setState(() => _videoReady = true);
      _video.play();

      // Fire SFX slightly after video starts (dramatic sync)
      Future.delayed(const Duration(milliseconds: 300), _playSfx);
    }
  }

  Future<void> _playSfx() async {
    try {
      await _audio.play(AssetSource('audio/slap_sfx.mp3'));
      _audio.onPlayerComplete.listen((_) => WarningService.notifySfxComplete());
    } catch (_) {
      // SFX failure is non-fatal — the video still plays
      await WarningService.notifySfxComplete();
    }
  }

  void _onVideoUpdate() {
    if (!mounted) return;
    final pos      = _video.value.position;
    final duration = _video.value.duration;

    // Show buttons when video is within 0.5s of the end
    if (!_showButtons &&
        duration.inMilliseconds > 0 &&
        (duration - pos).inMilliseconds < 500) {
      setState(() => _showButtons = true);
      _fadeCtrl.forward();
    }
  }

  Future<void> _dismiss() async {
    if (_dismissed) return;
    _dismissed = true;
    await WarningService.dismiss();
  }

  Future<void> _startCooldown() async {
    if (_dismissed) return;
    _dismissed = true;
    await WarningService.startCooldown();
  }

  @override
  void dispose() {
    _video.removeListener(_onVideoUpdate);
    _video.dispose();
    _audio.dispose();
    _fadeCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Video layer ─────────────────────────────────────────
          if (_videoReady)
            _VideoFill(controller: _video, size: size)
          else
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFE84B2B)),
            ),

          // ── Dark gradient overlay (bottom) ───────────────────────
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.4, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.92),
                  ],
                ),
              ),
            ),
          ),

          // ── Content overlay ──────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Intercepted app pill (top)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: _InterceptPill(appName: _appName),
                ),

                const Spacer(),

                // Main text + buttons (bottom)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Column(
                    children: [
                      // "Cook it yourself!" text
                      const Text(
                        'Cook it\nyourself!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.0,
                          letterSpacing: -1,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 20),
                            Shadow(color: Colors.black, blurRadius: 40),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Mom disapproves of $_appName',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xAAFFFFFF),
                          fontWeight: FontWeight.w400,
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Buttons — fade in at end of video
                      if (_showButtons)
                        FadeTransition(
                          opacity: _fadeAnim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.15),
                              end: Offset.zero,
                            ).animate(_fadeAnim),
                            child: Column(
                              children: [
                                // Primary CTA
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton(
                                    onPressed: _dismiss,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14)),
                                      textStyle: const TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.w700),
                                      elevation: 0,
                                    ),
                                    child: const Text('Okay, I\'ll cook 🍳'),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // Shame bypass
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: TextButton(
                                    onPressed: _startCooldown,
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFF888888),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: const BorderSide(
                                            color: Color(0xFF2A2A2A)),
                                      ),
                                    ),
                                    child: const Text(
                                      "I'm desperate 🥺  (15-min bypass)",
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // While video still playing — subtle hint
                      if (!_showButtons)
                        const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text('👆  Watch the whole thing.',
                              style: TextStyle(color: Color(0x66FFFFFF),
                                  fontSize: 13)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Video fill helper ──────────────────────────────────────────────────────
/// Fills the screen with the video, maintaining aspect ratio (cover crop).
class _VideoFill extends StatelessWidget {
  final VideoPlayerController controller;
  final Size size;

  const _VideoFill({required this.controller, required this.size});

  @override
  Widget build(BuildContext context) {
    final vAspect = controller.value.aspectRatio;
    final sAspect = size.width / size.height;

    double scale;
    if (vAspect > sAspect) {
      // Video wider than screen → scale by height
      scale = size.height / (size.width / vAspect);
    } else {
      // Video taller than screen → scale by width
      scale = size.width / (size.height * vAspect);
    }

    return Transform.scale(
      scale: scale,
      child: Center(child: AspectRatio(
          aspectRatio: vAspect, child: VideoPlayer(controller))),
    );
  }
}

// ─── Intercepted app pill ───────────────────────────────────────────────────
class _InterceptPill extends StatelessWidget {
  final String appName;
  const _InterceptPill({required this.appName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFE84B2B).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE84B2B).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.block_rounded, color: Color(0xFFE84B2B), size: 14),
          const SizedBox(width: 6),
          Text(
            'Intercepted: $appName',
            style: const TextStyle(
              color: Color(0xFFE84B2B),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
