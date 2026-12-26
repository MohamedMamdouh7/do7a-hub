import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';

/// 4-digit PIN app lock screen (works identically on Android and Web).
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key, required this.store, required this.onUnlocked});
  final HubStore store;
  final VoidCallback onUnlocked;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _pin = '';
  String? _error;

  void _tap(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length == 4) {
      if (widget.store.verifyPin(_pin)) {
        widget.onUnlocked();
      } else {
        setState(() {
          _error = widget.store.tr('رمز PIN غير صحيح', 'Incorrect PIN');
          _pin = '';
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.scaffoldBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: p.tealAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.tealAccent.withValues(alpha: 0.5)),
                  ),
                  child: Icon(Icons.lock_rounded, color: p.tealAccent, size: 32),
                ),
                const SizedBox(height: 16),
                Text(
                  'Do7a Hub',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.store.tr('أدخل رمز PIN لفتح التطبيق', 'Enter your 4-digit PIN'),
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _pin.length;
                    return Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? p.tealAccent : Colors.transparent,
                        border: Border.all(color: filled ? p.tealAccent : p.textMuted, width: 2),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 20,
                  child: _error != null
                      ? Text(_error!, style: TextStyle(color: p.danger, fontSize: 12, fontWeight: FontWeight.w600))
                      : null,
                ),
                const SizedBox(height: 16),
                for (final row in [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                  ['', '0', '<'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: row.map((key) {
                        if (key.isEmpty) return const SizedBox(width: 72, height: 64);
                        if (key == '<') {
                          return SizedBox(
                            width: 72,
                            height: 64,
                            child: IconButton(
                              onPressed: _backspace,
                              icon: Icon(Icons.backspace_outlined, color: p.textSecondary),
                            ),
                          );
                        }
                        return SizedBox(
                          width: 72,
                          height: 64,
                          child: FilledButton.tonal(
                            onPressed: () => _tap(key),
                            style: FilledButton.styleFrom(
                              backgroundColor: p.cardBg,
                              foregroundColor: p.textPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                            child: Text(key, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
