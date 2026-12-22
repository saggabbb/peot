import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Kartu toggle ON/OFF untuk relay seperti LED dan FAN.
class RelayToggleCard extends StatelessWidget {
  const RelayToggleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isOn,
    required this.activeColor,
    required this.onChanged,
    this.isBusy = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isOn;
  final Color activeColor;
  final ValueChanged<bool> onChanged;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final statusColor = isOn ? activeColor : Colors.grey.shade600;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isOn
              ? activeColor.withValues(alpha: 0.45)
              : Colors.grey.shade200,
          width: isOn ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: isOn
                    ? activeColor.withValues(alpha: 0.14)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isOn ? activeColor : Colors.grey.shade500,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A2421),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isOn ? 'ON' : 'OFF',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isBusy)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            else
              Switch.adaptive(
                value: isOn,
                activeThumbColor: activeColor,
                activeTrackColor: activeColor.withValues(alpha: 0.35),
                onChanged: onChanged,
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu kontrol pompa berbasis durasi (detik di UI -> dikonversi ke ms saat kirim).
class PumpControlCard extends StatefulWidget {
  const PumpControlCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.apiName,
    required this.icon,
    required this.accentColor,
    required this.isActive,
    required this.onRun,
    this.isBusy = false,
    this.remainingSeconds,
    this.initialSeconds = 5,
    this.maxSeconds = 60,
  });

  final String title;
  final String subtitle;
  final String apiName;
  final IconData icon;
  final Color accentColor;
  final bool isActive;
  final ValueChanged<int> onRun;
  final bool isBusy;
  final int? remainingSeconds;
  final int initialSeconds;
  final int maxSeconds;

  @override
  State<PumpControlCard> createState() => _PumpControlCardState();
}

class _PumpControlCardState extends State<PumpControlCard> {
  late int _seconds;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _seconds = widget.initialSeconds.clamp(1, widget.maxSeconds);
    _controller = TextEditingController(text: _seconds.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateFromSlider(double value) {
    final rounded = value.round().clamp(1, widget.maxSeconds);
    setState(() {
      _seconds = rounded;
      _controller.text = rounded.toString();
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  void _updateFromInput(String raw) {
    final parsed = int.tryParse(raw);
    if (parsed == null) return;
    setState(() {
      _seconds = parsed.clamp(1, 300);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sliderValue = _seconds.clamp(1, widget.maxSeconds).toDouble();
    final durationMs = _seconds * 1000;
    final statusColor =
        widget.isActive ? widget.accentColor : Colors.grey.shade600;
    final statusText = widget.isActive
        ? (widget.remainingSeconds != null && widget.remainingSeconds! > 0
            ? 'AKTIF (${widget.remainingSeconds}d)'
            : 'AKTIF')
        : 'STANDBY';

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: widget.isActive
              ? widget.accentColor.withValues(alpha: 0.5)
              : Colors.grey.shade200,
          width: widget.isActive ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(widget.icon, color: widget.accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A2421),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: widget.accentColor,
                      thumbColor: widget.accentColor,
                      inactiveTrackColor:
                          widget.accentColor.withValues(alpha: 0.2),
                    ),
                    child: Slider(
                      value: sliderValue,
                      min: 1,
                      max: widget.maxSeconds.toDouble(),
                      divisions: widget.maxSeconds - 1,
                      label: '$_seconds detik',
                      onChanged: widget.isBusy ? null : _updateFromSlider,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 78,
                  child: TextField(
                    controller: _controller,
                    enabled: !widget.isBusy,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    onChanged: _updateFromInput,
                    decoration: InputDecoration(
                      isDense: true,
                      suffixText: 'dtk',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Payload: ${widget.apiName} • $durationMs ms',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: widget.isBusy || _seconds <= 0
                      ? null
                      : () => widget.onRun(durationMs),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: widget.isBusy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Jalankan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
