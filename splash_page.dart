import 'dart:math';
import 'package:flutter/material.dart';
import 'store.dart';
import 'welcome_page.dart';
import 'main.dart';

/// الدخولية: موجة صوت ← شبكة ناس ثلاثية الأبعاد ← شعار Voxo
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 5000));
  bool done = false;

  @override
  void initState() {
    super.initState();
    c.forward().whenComplete(() => Future.delayed(const Duration(milliseconds: 600), enter));
  }

  void enter() {
    if (done || !mounted) return;
    done = true;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => store.welcomed ? homeScreen() : const WelcomePage(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070418),
      body: GestureDetector(
        onTap: enter, // ضغطة تتخطى الدخولية
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) {
            final name = part(c.value, 0.82, 0.95);
            return Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: IntroPainter(c.value)),
              Align(
                alignment: const Alignment(0, 0.55),
                child: Opacity(
                  opacity: name,
                  child: Transform.translate(
                    offset: Offset(0, 30 * (1 - name)),
                    child: const Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('Voxo', style: TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: 6)),
                      Text('سولف.. حتى بلا نت', style: TextStyle(color: Colors.white70, fontSize: 20)),
                    ]),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// تقدم المشهد من 0 إلى 1 بين وقتين
double part(double t, double a, double b) {
  final x = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

const barHeights = [115.0, 235.0, 350.0, 235.0, 115.0];
const barColors = [Color(0xFF7C3AED), Color(0xFF6340E8), Color(0xFF4154E8), Color(0xFF256EE6), Color(0xFF0AA0D7)];

class IntroPainter extends CustomPainter {
  final double t;
  IntroPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final unit = size.width * 0.6 / 1024; // وحدة رسم الشعار
    final gather = part(t, 0.52, 0.70);
    final logo = part(t, 0.68, 0.82);

    // 1) خط الصوت
    final wave = 1 - gather;
    if (wave > 0) {
      final reach = size.width * part(t, 0.0, 0.18);
      for (var k = 0; k < 3; k++) {
        final path = Path();
        for (var x = 0.0; x <= reach; x += 4) {
          final env = pow(sin(pi * x / size.width), 2);
          final y = center.dy + sin(x * 0.045 - t * 40 + k * 2) * 45 * env * (1 - k * 0.25);
          x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
        canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = barColors[k * 2].withOpacity(wave * (1 - part(t, 0.18, 0.4) * 0.7)));
      }
    }

    // 2) كرة من الناس تدور بمنظور ثلاثي الأبعاد، وبعدها تنسحب للمركز
    final net = part(t, 0.16, 0.34) * (1 - part(t, 0.62, 0.72));
    if (net > 0) {
      const n = 46;
      final radius = size.width * 0.42 * (0.3 + 0.7 * part(t, 0.16, 0.42)) * (1 - gather);
      final points = <(Offset, double)>[];
      for (var i = 0; i < n; i++) {
        final y = 1 - 2 * (i + 0.5) / n;
        final r = sqrt(1 - y * y);
        final a = i * 2.39996 + t * 5;
        final z = r * sin(a);
        final depth = 1 / (1.6 - z * 0.6);
        points.add((center + Offset(r * cos(a), y) * radius * depth * 1.4, depth));
      }
      for (var i = 0; i < n; i++) {
        final (p, d) = points[i];
        final (q, _) = points[(i + 8) % n];
        canvas.drawLine(p, q, Paint()..color = const Color(0xFF6D5DF6).withOpacity(net * 0.3 * min(d, 1.0)));
        if (i % 4 == 0) {
          // نبضة اتصال تمشي على الخط
          canvas.drawCircle(Offset.lerp(p, q, (t * 6 + i * 0.13) % 1)!, 3, Paint()..color = Colors.white.withOpacity(net));
        }
        final color = i.isEven ? const Color(0xFFA78BFA) : const Color(0xFF22D3EE);
        canvas.drawCircle(p, 9 * d, Paint()..color = color.withOpacity(net * 0.2));
        canvas.drawCircle(p, 3.5 * d, Paint()..color = color.withOpacity(net));
      }
    }

    // 3) انفجار حلقات عند تكوّن الشعار
    final burst = part(t, 0.70, 0.95);
    if (burst > 0 && burst < 1) {
      for (var k = 0; k < 3; k++) {
        canvas.drawCircle(
            center,
            size.width * (0.2 + burst * (0.5 + k * 0.2)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = barColors[k * 2].withOpacity(1 - burst));
      }
    }

    // 4) الشعار، بنفس مقاسات الأيقونة
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(unit);
    canvas.translate(-512, -512);
    if (logo > 0) {
      final square = Rect.fromCenter(center: const Offset(512, 512), width: 1024 * logo, height: 1024 * logo);
      canvas.drawRRect(
          RRect.fromRectAndRadius(square, Radius.circular(230 * logo)),
          Paint()
            ..shader = const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7C3AED), Color(0xFF3B55EA), Color(0xFF06B6D4)])
                .createShader(square));
      canvas.save();
      canvas.translate(512, 512);
      canvas.scale(logo);
      canvas.translate(-512, -512);
      final white = Paint()..color = Colors.white;
      canvas.drawOval(const Rect.fromLTRB(165, 180, 859, 790), white);
      canvas.drawPath(
          Path()
            ..moveTo(260, 665)
            ..lineTo(195, 880)
            ..lineTo(430, 765)
            ..close(),
          white);
      canvas.restore();
    }
    final bars = part(t, 0.54, 0.68);
    if (bars > 0) {
      for (var i = 0; i < 5; i++) {
        final bounce = 1 + 0.45 * sin(t * 60 + i * 1.3) * (1 - part(t, 0.78, 0.96));
        final h = barHeights[i] * bars * bounce;
        final color = Color.lerp(Colors.white, barColors[i], logo)!;
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(512 + (i - 2) * 100, 485), width: 60, height: max(h, 60 * bars)),
                const Radius.circular(30)),
            Paint()..color = color);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(IntroPainter old) => old.t != t;
}
