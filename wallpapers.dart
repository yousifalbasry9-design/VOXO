import 'package:flutter/material.dart';

const _colors = [
  [Color(0xFFEDE9FE), Color(0xFFCFFAFE)], // بنفسجي وسماوي
  [Color(0xFFFFEDD5), Color(0xFFFCE7F3)], // غروب
  [Color(0xFFDCFCE7), Color(0xFFFEF9C3)], // ربيع
  [Color(0xFFDBEAFE), Color(0xFFE0E7FF)], // سما
  [Color(0xFFFFE4E6), Color(0xFFFAE8FF)], // ورد
  [Color(0xFFFEF3C7), Color(0xFFFED7AA)], // رمل
  [Color(0xFF0F172A), Color(0xFF312E81)], // ليل
  [Color(0xFF042F2E), Color(0xFF134E4A)], // غابة
  [Color(0xFF3B0764), Color(0xFF831843)], // مجرة
  [Color(0xFF111827), Color(0xFF374151)], // فحمي
];
const _icons = [null, Icons.star, Icons.favorite, Icons.circle_outlined, Icons.bolt, Icons.local_florist];

final wallpaperCount = _colors.length * _icons.length;

class Wallpaper extends StatelessWidget {
  final int index;
  final Widget? child;
  const Wallpaper({super.key, required this.index, this.child});

  @override
  Widget build(BuildContext context) {
    final c = _colors[index % _colors.length];
    final icon = _icons[(index ~/ _colors.length) % _icons.length];
    final tint = c.first.computeLuminance() < 0.3 ? Colors.white24 : Colors.black12;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(colors: c, begin: Alignment.topRight, end: Alignment.bottomLeft)),
      child: Stack(fit: StackFit.expand, children: [
        if (icon != null)
          LayoutBuilder(builder: (_, box) {
            return ClipRect(
              child: Stack(children: [
                for (var y = 0; y * 70 < box.maxHeight; y++)
                  for (var x = 0; x * 70 < box.maxWidth; x++)
                    Positioned(left: x * 70 + (y.isOdd ? 35 : 0), top: y * 70, child: Icon(icon, size: 22, color: tint)),
              ]),
            );
          }),
        if (child != null) child!,
      ]),
    );
  }
}
