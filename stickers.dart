import 'package:flutter/material.dart';

const stickers = [
  // ترحيبية
  ('👋', 'هلا بيك عيني'),
  ('🌹', 'نورت الدنيا'),
  ('🤗', 'يا هلا بالغالي'),
  ('☀️', 'صباح القيمر'),
  ('🌙', 'تصبح على خير يابه'),
  ('❤️', 'تدلل عيوني'),
  // كوميدية وتحشيش
  ('😂', 'هاي شلون سالفة!'),
  ('🤨', 'ها شكو؟'),
  ('😴', 'نايم لو تتهرب؟'),
  ('🫖', 'الچاي جاهز'),
  ('🥙', 'عزيمة لو حچي؟'),
  ('🔌', 'طفت الوطنية'),
  ('📶', 'النت مالتي يلفظ أنفاسه'),
  ('🏃', 'جاي بالطريق (بعدني بالفراش)'),
  ('🤯', 'مخي صار تشريب'),
  ('🥵', 'الجو يشوي'),
  ('💸', 'الراتب خلص'),
  ('📚', 'باچر امتحان وآني صافن'),
  ('🚫', 'صلختك بلوك'),
];

const _colors = [Color(0xFF7C3AED), Color(0xFFDB2777), Color(0xFFEA580C), Color(0xFF059669), Color(0xFF2563EB)];

/// الملصق ينرسل كنص قصير بالشكل [s:رقم]
String stickerCode(int i) => '[s:$i]';

int? stickerIndex(String text) {
  final m = RegExp(r'^\[s:(\d{1,3})\]$').firstMatch(text);
  final i = m == null ? null : int.parse(m[1]!);
  return i != null && i < stickers.length ? i : null;
}

class Sticker extends StatelessWidget {
  final int index;
  const Sticker(this.index, {super.key});

  @override
  Widget build(BuildContext context) {
    final (face, words) = stickers[index];
    final color = _colors[index % _colors.length];
    return Transform.rotate(
      angle: index.isEven ? 0.04 : -0.04,
      child: Container(
        width: 130,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(face, style: const TextStyle(fontSize: 44)),
          Text(words, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
