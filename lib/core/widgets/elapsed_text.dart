import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/workout/set_format.dart';

/// Time since [since], updated every second (h:mm:ss / m:ss).
class ElapsedText extends StatefulWidget {
  const ElapsedText({super.key, required this.since, this.now, this.style});

  final DateTime since;
  final DateTime Function()? now;
  final TextStyle? style;

  @override
  State<ElapsedText> createState() => _ElapsedTextState();
}

class _ElapsedTextState extends State<ElapsedText> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = (widget.now ?? DateTime.now)();
    return Text(
      formatDuration(now.difference(widget.since).inSeconds),
      style: widget.style,
    );
  }
}
