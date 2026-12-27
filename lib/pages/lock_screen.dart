import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const LockScreen({super.key, required this.onUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _entered = '';
  String? _savedPin;
  bool _bioEnabled = false;
  bool _bioAvailable = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _savedPin = await AuthService.instance.getPin();
    _bioEnabled = await AuthService.instance.isBiometricEnabled();
    _bioAvailable = await AuthService.instance.isBiometricAvailable();
    if (mounted) setState(() {});
    if (_bioEnabled && _bioAvailable) {
      await _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await AuthService.instance.authenticateBiometric();
    if (ok) {
      widget.onUnlocked();
    } else if (mounted && (_savedPin == null || _savedPin!.isEmpty)) {
      setState(() => _error = 'Verifikasi sidik jari gagal. Coba lagi.');
    }
  }

  void _pressDigit(String d) {
    if (_savedPin == null || _savedPin!.isEmpty) return;
    setState(() {
      _error = '';
      if (_entered.length < _savedPin!.length) _entered += d;
    });
    if (_entered.length == _savedPin!.length) {
      if (_entered == _savedPin) {
        widget.onUnlocked();
      } else {
        setState(() {
          _entered = '';
          _error = 'PIN salah, coba lagi';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = _savedPin != null && _savedPin!.isNotEmpty;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/icon.png', width: 68, height: 68)),
                  const SizedBox(height: 16),
                  Text('DompetMe Terkunci', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(hasPin ? 'Masukkan PIN atau gunakan sidik jari' : 'Gunakan sidik jari untuk masuk',
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 24),
                  if (hasPin) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_savedPin!.length, (i) {
                        final filled = i < _entered.length;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_error.isNotEmpty) Text(_error, style: const TextStyle(color: Colors.red, fontSize: 12)),
                  const SizedBox(height: 16),
                  if (hasPin)
                    GridView.count(
                      shrinkWrap: true,
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.5,
                      children: [
                        for (final n in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                          FilledButton.tonal(onPressed: () => _pressDigit(n), child: Text(n, style: const TextStyle(fontSize: 20))),
                        if (_bioEnabled && _bioAvailable)
                          IconButton.filledTonal(onPressed: _tryBiometric, icon: const Icon(Icons.fingerprint, size: 28))
                        else
                          const SizedBox.shrink(),
                        FilledButton.tonal(onPressed: () => _pressDigit('0'), child: const Text('0', style: TextStyle(fontSize: 20))),
                        IconButton(
                          onPressed: () {
                            if (_entered.isNotEmpty) setState(() => _entered = _entered.substring(0, _entered.length - 1));
                          },
                          icon: const Icon(Icons.backspace_outlined),
                        ),
                      ],
                    )
                  else
                    FilledButton.icon(
                      onPressed: _tryBiometric,
                      icon: const Icon(Icons.fingerprint, size: 26),
                      label: const Text('Buka dengan Sidik Jari'),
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
