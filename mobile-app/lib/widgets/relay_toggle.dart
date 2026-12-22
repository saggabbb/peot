import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Kartu toggle ON/OFF untuk relay (LED & FAN) bergaya dark obsidian + aksen lime/amber.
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
    final cs = Theme.of(context).colorScheme;
    final statusColor = isOn ? activeColor : cs.onSurfaceVariant;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF191B18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOn
              ? activeColor.withValues(alpha: 0.45)
              : cs.outlineVariant,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isOn
                  ? activeColor.withValues(alpha: 0.16)
                  : const Color(0xFF1E211D),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isOn
                    ? activeColor.withValues(alpha: 0.35)
                    : cs.outlineVariant,
              ),
            ),
            child: Icon(
              icon,
              color: isOn ? activeColor : cs.onSurfaceVariant,
              size: 22,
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
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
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
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isOn ? 'ON' : 'OFF',
                        style: TextStyle(
                          fontSize: 10,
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
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isBusy)
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: activeColor,
              ),
            )
          else
            Switch(
              value: isOn,
              activeThumbColor: const Color(0xFF11140E),
              activeTrackColor: activeColor,
              inactiveThumbColor: const Color(0xFF8E958C),
              inactiveTrackColor: const Color(0xFF252924),
              trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}

/// Kartu kontrol pompa berbasis durasi (detik -> dikonversi ke ms) bergaya dark obsidian.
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
    final cs = Theme.of(context).colorScheme;
    final sliderValue = _seconds.clamp(1, widget.maxSeconds).toDouble();
    final durationMs = _seconds * 1000;
    final statusColor =
        widget.isActive ? widget.accentColor : cs.onSurfaceVariant;
    final statusText = widget.isActive
        ? (widget.remainingSeconds != null && widget.remainingSeconds! > 0
            ? 'AKTIF (${widget.remainingSeconds}d)'
            : 'AKTIF')
        : 'STANDBY';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF191B18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isActive
              ? widget.accentColor.withValues(alpha: 0.48)
              : cs.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: widget.accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(widget.icon, color: widget.accentColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 10,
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
                    trackHeight: 5,
                    activeTrackColor: widget.accentColor,
                    thumbColor: widget.accentColor,
                    inactiveTrackColor: const Color(0xFF282C27),
                    overlayColor: widget.accentColor.withValues(alpha: 0.16),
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
                width: 80,
                child: TextField(
                  controller: _controller,
                  enabled: !widget.isBusy,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onChanged: _updateFromInput,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF101210),
                    suffixText: 'dtk',
                    suffixStyle: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: cs.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.accentColor),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${widget.apiName} • $durationMs ms',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: widget.isBusy || _seconds <= 0
                    ? null
                    : () => widget.onRun(durationMs),
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: const Color(0xFF11140E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: widget.isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF11140E),
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text(
                  'Jalankan',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
