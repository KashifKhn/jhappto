import 'dart:async';

import 'package:flutter/foundation.dart';

import 'target_apps_service.dart';

class CooldownModel extends ChangeNotifier {
  DateTime? _expiry;
  Timer? _ticker;

  DateTime? get expiry => _expiry;
  bool get isActive => _expiry != null && _expiry!.isAfter(DateTime.now());

  Duration get remaining {
    if (_expiry == null) {
      return Duration.zero;
    }
    final r = _expiry!.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  String get remainingLabel {
    final r = remaining;
    final m = r.inMinutes.toString().padLeft(2, '0');
    final s = (r.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> start() async {
    _expiry = await TargetAppsService.getCooldownExpiry();
    if (_expiry != null) {
      _startTicker();
    }
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isActive) {
        _ticker?.cancel();
        _expiry = null;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
