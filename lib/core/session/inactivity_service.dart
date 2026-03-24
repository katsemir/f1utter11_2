import 'dart:async';

import 'package:flutter/widgets.dart';

class InactivityService {
  InactivityService({
    this.timeout = const Duration(minutes: 15),
  });

  final Duration timeout;
  Timer? _timer;
  VoidCallback? _onTimeout;

  void start(VoidCallback onTimeout) {
    _onTimeout = onTimeout;
    reset();
  }

  void reset() {
    _timer?.cancel();
    _timer = Timer(timeout, () => _onTimeout?.call());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
