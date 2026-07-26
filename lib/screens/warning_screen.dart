import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../services/warning_service.dart';

class WarningScreen extends StatefulWidget {
  const WarningScreen({super.key});

  @override
  State<WarningScreen> createState() => _WarningScreenState();
}

class _WarningScreenState extends State<WarningScreen> with SingleTickerProviderStateMixin {
  static const _buttonDelay = Duration(seconds: 3);

  VideoPlayerController? _video;
  late AudioPlayer _audio;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  Timer? _buttonTimer;

  String _appName = 'that food app';
  bool _videoReady = false;
  bool _showButtons = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _audio = AudioPlayer();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    // Buttons must appear even if the video never loads, otherwise the
    // trapped back button leaves the user with no way out.
    _buttonTimer = Timer(_buttonDelay, _revealButtons);

    _init();
  }

  Future<void> _init() async {
    final info = await WarningService.getInterceptedApp();
    if (mounted) {
      setState(() => _appName = info['appName'] ?? 'that food app');
    }

    final controller = VideoPlayerController.asset('assets/media/slap_video.mp4');
    try {
      await controller.initialize();
    } catch (_) {
      await controller.dispose();
      if (mounted) {
        _revealButtons();
      }
      unawaited(_playSfx());
      return;
    }

    if (!mounted) {
      await controller.dispose();
      return;
    }

    controller.addListener(_onVideoUpdate);
    setState(() {
      _video = controller;
      _videoReady = true;
    });
    controller.play();
    unawaited(_playSfx());
  }

  Future<void> _playSfx() async {
    try {
      // Alarm usage keeps the SFX loud without mutating the user's media
      // volume; transient focus pauses their music and lets it resume.
      await _audio.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            usageType: AndroidUsageType.alarm,
            contentType: AndroidContentType.sonification,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
        ),
      );
      _audio.onPlayerComplete.listen((_) => WarningService.notifySfxComplete());
      await _audio.play(AssetSource('audio/slap_sfx.mp3'));
    } catch (_) {
      await WarningService.notifySfxComplete();
    }
  }

  void _revealButtons() {
    if (_showButtons || !mounted) {
      return;
    }
    setState(() => _showButtons = true);
    _fadeCtrl.forward();
  }

  void _onVideoUpdate() {
    final controller = _video;
    if (!mounted || controller == null) {
      return;
    }
    final pos = controller.value.position;
    final duration = controller.value.duration;

    if (!_showButtons && duration.inMilliseconds > 0 && (duration - pos).inMilliseconds < 500) {
      _revealButtons();
    }
  }

  Future<void> _dismiss() async {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    await WarningService.dismiss();
  }

  Future<void> _startCooldown() async {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    await WarningService.startCooldown();
  }

  @override
  void dispose() {
    _buttonTimer?.cancel();
    _video?.removeListener(_onVideoUpdate);
    _video?.dispose();
    _audio.dispose();
    _fadeCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final video = _video;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_videoReady && video != null)
            _VideoFill(controller: video, size: size)
          else
            const _FallbackBackdrop(),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.4, 1.0],
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.92)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: _InterceptPill(appName: _appName),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Column(
                    children: [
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
                      if (_showButtons)
                        FadeTransition(
                          opacity: _fadeAnim,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(_fadeAnim),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton(
                                    onPressed: _dismiss,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                      elevation: 0,
                                    ),
                                    child: const Text('Okay, I\'ll cook 🍳'),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: TextButton(
                                    onPressed: _startCooldown,
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFF888888),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: const BorderSide(color: Color(0xFF2A2A2A)),
                                      ),
                                    ),
                                    child: const Text(
                                      'I\'m desperate 🥺  (15-min bypass)',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (!_showButtons)
                        const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text('👆  Take a breath.', style: TextStyle(color: Color(0x66FFFFFF), fontSize: 13)),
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

class _FallbackBackdrop extends StatelessWidget {
  const _FallbackBackdrop();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A0F0A), Color(0xFF0E0E0E)],
        ),
      ),
      child: Center(
        child: Text('🍳', style: TextStyle(fontSize: 120)),
      ),
    );
  }
}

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
      scale = size.height / (size.width / vAspect);
    } else {
      scale = size.width / (size.height * vAspect);
    }

    return Transform.scale(
      scale: scale,
      child: Center(
        child: AspectRatio(
          aspectRatio: vAspect,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }
}

class _InterceptPill extends StatelessWidget {
  final String appName;

  const _InterceptPill({required this.appName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFE84B2B).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE84B2B).withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.block_rounded, color: Color(0xFFE84B2B), size: 14),
          const SizedBox(width: 6),
          Text(
            'Intercepted: $appName',
            style: const TextStyle(color: Color(0xFFE84B2B), fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
