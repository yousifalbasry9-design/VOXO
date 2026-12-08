import 'dart:math';
import 'package:flutter/material.dart';
import 'store.dart';
import 'wallpapers.dart';
import 'main.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with SingleTickerProviderStateMixin {
  late final AnimationController spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  final name = TextEditingController();
  final phone = TextEditingController();
  String face = '😎';

  void enter() {
    final number = phone.text.replaceAll(' ', '');
    if (name.text.trim().isEmpty || !RegExp(r'^07\d{9}$').hasMatch(number)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسمك ورقم صحيح يبدي بـ 07 (11 رقم)')));
      return;
    }
    store.myPhone = number;
    store.myName = '$face ${name.text.trim()}';
    store.welcomed = true;
    store.changed();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => homeScreen()));
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    spin.dispose();
    super.dispose();
  }

  /// شعار ثلاثي الأبعاد: طبقات فوك بعض تدور بمنظور
  Widget logo3d() {
    return AnimatedBuilder(
      animation: spin,
      builder: (_, __) {
        final a = sin(spin.value * 2 * pi);
        return SizedBox(
          height: 190,
          child: Stack(alignment: Alignment.center, children: [
            for (var i = 12; i >= 0; i--)
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateX(0.15 * cos(spin.value * 2 * pi))
                  ..rotateY(a * 0.7),
                child: Transform.translate(
                  offset: Offset(-a * i * 1.4, i * 1.2),
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      color: i == 0 ? null : const Color(0xFF312E81),
                      image: i == 0 ? const DecorationImage(image: AssetImage('assets/icon.png')) : null,
                    ),
                  ),
                ),
              ),
          ]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Wallpaper(
        index: 10,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  logo3d(),
                  Text(face, style: const TextStyle(fontSize: 40)),
                  const Text('هلا بيك بـ Voxo', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    for (final f in ['😎', '🤩', '😄', '🦁', '🦅', '🌸', '⚡', '🎮'])
                      ChoiceChip(label: Text(f), selected: face == f, onSelected: (_) => setState(() => face = f)),
                  ]),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'شسمك؟'), onSubmitted: (_) => enter()),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'رقم موبايلك', hintText: '07XXXXXXXXX'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: enter, child: const Text('يلا نبدي')),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
