import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../services/settings_service.dart';
import '../services/warning_service.dart';

class WarningScreen extends StatefulWidget {
  const WarningScreen({super.key});

  @override
  State<WarningScreen> createState() => _WarningScreenState();
}

class _WarningScreenState extends State<WarningScreen>
    with TickerProviderStateMixin {
  static const _videos = [
    'assets/media/slap_video_1.mp4',
    'assets/media/slap_video_2.mp4',
    'assets/media/slap_video_3.mp4',
  ];

  static const _sfx = [
    'audio/slap_sfx_1.mp3',
    'audio/slap_sfx_2.mp3',
    'audio/slap_sfx_3.mp3',
  ];

  static const _roasts = <String, String>{
    'com.global.foodpanda.android': 'The panda called. Mom hung up.',
    'com.ubercab.eats': 'Uber Eats can wait. The stove cannot.',
    'com.dd.doordash': 'DoorDash? More like DoorClosed.',
    'com.talabat': 'Talabat is not a food group.',
    'in.swiggy.android': 'Swiggy will survive without your order.',
    'com.grabtaxi.passenger': 'Grab a pan instead.',
    'com.mcdonalds.app': 'The fries are not going anywhere.',
    'com.deliveroo.orderapp': 'Deliveroo is not your personal chef.',
  };

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;
  late final AnimationController _shakeCtrl;
  late final Animation<Offset> _shakeAnim;

  VideoPlayerController? _video;
  late AudioPlayer _audio;
  Timer? _buttonTimer;
  Timer? _impactTimer;

  AppSettings _settings = const AppSettings();
  String _appName = 'that food app';
  String _momLine = 'Mom disapproves of that food app';
  bool _videoReady = false;
  bool _showButtons = false;
  bool _dismissed = false;
  bool _isTest = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _reduceMotion =
        ui.PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
    _audio = AudioPlayer();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    _shakeAnim = TweenSequence<Offset>([
      TweenSequenceItem(
          tween: Tween(begin: Offset.zero, end: const Offset(-14, 0)),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: const Offset(-14, 0), end: const Offset(11, 0)),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: const Offset(11, 0), end: const Offset(-7, 0)),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: const Offset(-7, 0), end: Offset.zero),
          weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeOut));

    // Buttons must appear even if the video never loads, otherwise the
    // trapped back button leaves the user with no way out.
    _buttonTimer = Timer(
      _reduceMotion
          ? const Duration(milliseconds: 1500)
          : const Duration(seconds: 3),
      _revealButtons,
    );

    _init();
  }

  Future<void> _init() async {
    final settings = await SettingsService.load();
    final info = await WarningService.getInterceptedApp();
    final appName = info['appName']?.trim();
    final packageName = info['packageName'] ?? '';
    final isTest = info['isTest'] == 'true';
    final random = Random();
    final video = _videos[random.nextInt(_videos.length)];
    final sfx = _sfx[random.nextInt(_sfx.length)];

    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _appName =
          (appName == null || appName.isEmpty) ? 'that food app' : appName;
      _isTest = isTest;
      _momLine = _lineFor(packageName, _appName, settings.roastPack);
    });

    unawaited(_scheduleImpact());
    if (settings.soundEnabled) {
      unawaited(_playSfx(sfx));
    }
    if (settings.videoEnabled &&
        settings.intensity == DeterrentIntensity.fullScreen &&
        !_reduceMotion) {
      await _initVideo(video);
    }
  }

  String _lineFor(String packageName, String appName, RoastPack pack) {
    final roast = _roasts[packageName];
    if (roast != null) {
      return roast;
    }
    if (pack == RoastPack.spicy) {
      final spicy = [
        'Put the phone down. The kitchen is right there.',
        '$appName is a subscription to disappointment.',
        'Your card is crying. Cook something.',
        'Mom did not raise a delivery-app gremlin.',
        'The only thing you should be opening is the fridge.',
      ];
      return spicy[Random().nextInt(spicy.length)];
    }
    final lines = [
      'Mom disapproves of $appName',
      '$appName can wait. The stove cannot.',
      'You do not need $appName. You need a pan.',
      'Mom saw you open $appName.',
      'That $appName order costs more than groceries.',
      'The delivery rider is not your mom. Cook it yourself.',
    ];
    return lines[Random().nextInt(lines.length)];
  }

  Future<void> _scheduleImpact() async {
    if (_reduceMotion) {
      return;
    }
    _impactTimer = Timer(const Duration(milliseconds: 700), () {
      unawaited(HapticFeedback.heavyImpact());
      if (mounted) {
        _shakeCtrl.forward(from: 0);
      }
    });
  }

  Future<void> _initVideo(String asset) async {
    final controller = VideoPlayerController.asset(asset);
    try {
      await controller.initialize();
    } catch (_) {
      await controller.dispose();
      if (mounted) {
        _revealButtons();
      }
      return;
    }

    if (!mounted) {
      await controller.dispose();
      return;
    }

    // The impact sound is played separately; keep the video silent so the two
    // tracks never overlap.
    try {
      await controller.setVolume(0);
      controller.addListener(_onVideoUpdate);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _video = controller;
        _videoReady = true;
      });
      await controller.play();
    } catch (_) {
      controller.removeListener(_onVideoUpdate);
      await controller.dispose();
      if (mounted) {
        setState(() {
          if (identical(_video, controller)) {
            _video = null;
            _videoReady = false;
          }
        });
        _revealButtons();
      }
    }
  }

  Future<void> _playSfx(String asset) async {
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
      await _audio.play(AssetSource(asset));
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
    unawaited(HapticFeedback.selectionClick());
  }

  void _onVideoUpdate() {
    final controller = _video;
    if (!mounted || controller == null) {
      return;
    }
    final pos = controller.value.position;
    final duration = controller.value.duration;

    if (!_showButtons &&
        duration.inMilliseconds > 0 &&
        (duration - pos).inMilliseconds < 500) {
      _revealButtons();
    }
  }

  Future<void> _dismiss() async {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    unawaited(HapticFeedback.mediumImpact());
    await WarningService.dismiss();
  }

  Future<void> _startCooldown() async {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    unawaited(HapticFeedback.mediumImpact());
    await WarningService.startCooldown(minutes: _settings.cooldownMinutes);
  }

  @override
  void dispose() {
    _buttonTimer?.cancel();
    _impactTimer?.cancel();
    _video?.removeListener(_onVideoUpdate);
    _video?.dispose();
    _audio.dispose();
    _fadeCtrl.dispose();
    _shakeCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final video = _video;
    final showVideo = _videoReady &&
        video != null &&
        _settings.videoEnabled &&
        _settings.intensity == DeterrentIntensity.fullScreen &&
        !_reduceMotion;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (showVideo)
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
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.92)
                  ],
                ),
              ),
            ),
          ),
          if (!_reduceMotion)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _shakeCtrl,
                  builder: (context, _) => ColoredBox(
                    color: const Color(0xFFE84B2B).withValues(
                      alpha: _shakeCtrl.isAnimating
                          ? (1 - _shakeCtrl.value) * 0.16
                          : 0,
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Semantics(
                    label: 'Intercepted $_appName',
                    child: _InterceptPill(appName: _appName, isTest: _isTest),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _shakeAnim,
                        builder: (context, child) => Transform.translate(
                          offset:
                              _reduceMotion ? Offset.zero : _shakeAnim.value,
                          child: child,
                        ),
                        child: const Text(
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
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _momLine,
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
                            position: Tween<Offset>(
                                    begin: const Offset(0, 0.15),
                                    end: Offset.zero)
                                .animate(_fadeAnim),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: Semantics(
                                    button: true,
                                    label: 'Dismiss and go home to cook',
                                    child: ElevatedButton(
                                      onPressed: _dismiss,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        elevation: 0,
                                      ),
                                      child: const Text("Okay, I'll cook 🍳"),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: Semantics(
                                    button: true,
                                    label:
                                        'Start a ${_settings.cooldownMinutes} minute bypass cooldown',
                                    child: TextButton(
                                      onPressed: _startCooldown,
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            const Color(0xFF888888),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          side: const BorderSide(
                                              color: Color(0xFF2A2A2A)),
                                        ),
                                      ),
                                      child: Text(
                                        "I'm desperate 🥺  (${_settings.cooldownMinutes}-min bypass)",
                                        style: const TextStyle(fontSize: 13),
                                      ),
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
                          child: Text(
                            '👆  Take a breath.',
                            style: TextStyle(
                                color: Color(0x66FFFFFF), fontSize: 13),
                          ),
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
  final bool isTest;

  const _InterceptPill({required this.appName, required this.isTest});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFE84B2B).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: const Color(0xFFE84B2B).withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.block_rounded, color: Color(0xFFE84B2B), size: 14),
          const SizedBox(width: 6),
          Text(
            '${isTest ? 'Preview' : 'Intercepted'}: $appName',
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
