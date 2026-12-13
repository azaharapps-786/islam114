import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/maintenance_time.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({
    super.key,
    required this.message,
    this.until,
    required this.onElapsed,
  });
  final String message;
  final DateTime? until;
  final VoidCallback onElapsed;

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _elapsed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(MaintenanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.until != widget.until) {
      _elapsed = false;
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    if (widget.until != null)
      _timer = Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => _tick(),
      );
  }

  void _tick() {
    if (!mounted) return;
    if (widget.until != null &&
        !widget.until!.isAfter(DateTime.now()) &&
        !_elapsed) {
      _elapsed = true;
      _timer?.cancel();
      widget.onElapsed();
    } else {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
      _tick();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.until?.difference(DateTime.now());
    return Scaffold(
      backgroundColor: const Color(0xFF671320),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 64,
                    color: Color(0xFFFFDE69),
                  ),
                  const SizedBox(height: 16),
                  const AppText(
                    'Maintenance',
                    style: TextStyle(
                      fontSize: 28,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 28),
                  const AppText(
                    'Estimated time remaining',
                    style: TextStyle(color: Color(0xFFFFDE69)),
                  ),
                  const SizedBox(height: 10),
                  if (remaining != null)
                    Semantics(
                      label: context.tr('About {minutes} minutes remaining', {
                        'minutes': remaining.isNegative
                            ? 0
                            : (remaining.inMilliseconds + 59999) ~/ 60000,
                      }),
                      excludeSemantics: true,
                      child: FittedBox(
                        child: Text(
                          maintenanceCountdown(remaining),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  else
                    const AppText(
                      'The team has not provided an end time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  const SizedBox(height: 8),
                  const AppText(
                    'Hours : Minutes : Seconds : Milliseconds',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFFFDE69)),
                  ),
                  const SizedBox(height: 20),
                  const AppText(
                    'The estimate may change. Access returns when maintenance ends.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
