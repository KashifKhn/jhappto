import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../services/currency_service.dart';
import '../services/permission_service.dart';
import '../services/stats_service.dart';

/// Renders the stats card locally, then hands a PNG to the Android share sheet.
/// Nothing is uploaded: the file lives in the app cache and is shared through a
/// FileProvider content URI.
class ShareCardScreen extends StatefulWidget {
  final StatsSnapshot stats;
  final Money money;

  const ShareCardScreen({super.key, required this.stats, required this.money});

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  final _cardKey = GlobalKey();
  bool _busy = false;

  Future<void> _shareImage() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card not ready');
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? data;
      try {
        data = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (data == null) {
        throw StateError('Could not encode image');
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/jhappto-stats.png');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );

      final shared = await PermissionService.shareFile(file.path);
      if (!shared) {
        await PermissionService.shareText(widget.stats.shareText(widget.money));
      }
    } catch (_) {
      if (mounted) {
        _snack('Could not render the card. Sharing text instead.');
      }
      await PermissionService.shareText(widget.stats.shareText(widget.money));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _copyText() async {
    await Clipboard.setData(
        ClipboardData(text: widget.stats.shareText(widget.money)));
    _snack('Stats copied to clipboard.');
  }

  void _snack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Share your stats'),
        backgroundColor: const Color(0xFF0E0E0E),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Semantics(
            label:
                '${widget.stats.count} interceptions, ${widget.stats.streak} day streak, '
                '${widget.money.format(widget.stats.count * widget.money.avgOrder)} saved',
            child: RepaintBoundary(
              key: _cardKey,
              child: _ShareCard(stats: widget.stats, money: widget.money),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _busy ? null : _shareImage,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.ios_share_rounded, size: 18),
            label: Text(_busy ? 'Rendering…' : 'Share image'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => PermissionService.shareText(
                widget.stats.shareText(widget.money)),
            icon: const Icon(Icons.text_fields_rounded, size: 18),
            label: const Text('Share text only'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _copyText,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy stats'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
          ),
          const SizedBox(height: 18),
          const Text(
            'The image is rendered on your phone and shared directly to the app '
            'you pick. jhappto uploads nothing.',
            textAlign: TextAlign.center,
            style:
                TextStyle(color: Color(0xFF555555), fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _ShareCard extends StatelessWidget {
  final StatsSnapshot stats;
  final Money money;

  const _ShareCard({required this.stats, required this.money});

  @override
  Widget build(BuildContext context) {
    final saved = money.format(stats.count * money.avgOrder);
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A0F0A), Color(0xFF0E0E0E)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: const Color(0xFFE84B2B).withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined,
                    color: Color(0xFFE84B2B), size: 22),
                const SizedBox(width: 8),
                const Text(
                  'jhappto',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${stats.streak} day streak',
                  style: const TextStyle(
                      color: Color(0xFFF5A623),
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const Spacer(),
            const Text(
              'I RESISTED',
              style: TextStyle(
                color: Color(0xFF888888),
                fontSize: 12,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${stats.count}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 92,
                      height: 0.95,
                      letterSpacing: -4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10, left: 8),
                    child: Text(
                      'delivery\norders',
                      style: TextStyle(
                          color: Color(0xFF888888), fontSize: 13, height: 1.1),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Row(
              children: [
                _CardStat(value: saved, label: 'estimated saved'),
                Container(width: 1, height: 38, color: const Color(0xFF2A2A2A)),
                _CardStat(
                    value: '${stats.bestStreak}', label: 'best streak (days)'),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              stats.title,
              style: const TextStyle(
                  color: Color(0xFFF5A623),
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'Mom is watching. 👁',
              style: TextStyle(color: Color(0xFF444444), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardStat extends StatelessWidget {
  final String value;
  final String label;

  const _CardStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: Color(0xFF666666), fontSize: 11)),
        ],
      ),
    );
  }
}
