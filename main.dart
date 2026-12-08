import 'package:flutter/material.dart';
import 'store.dart';
import 'chats_page.dart';
import 'status_page.dart';
import 'call_page.dart';
import 'splash_page.dart';

Widget homeScreen() => const DefaultTabController(length: 3, child: Home());

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.init();
  runApp(const VoxoApp());
}

class VoxoApp extends StatelessWidget {
  const VoxoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voxo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5)),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const SplashPage(),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});

  Future<void> settings(BuildContext context) async {
    final name = TextEditingController(text: store.myName);
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إعداداتي'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسمك')),
          const SizedBox(height: 12),
          Text('رقمي: ${store.myPhone}'),
          SelectableText(store.error ?? store.myIp, textDirection: TextDirection.ltr),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty) {
                store.myName = name.text.trim();
                store.changed();
              }
              Navigator.pop(c);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voxo'),
        actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => settings(context))],
        bottom: const TabBar(tabs: [
          Tab(icon: Icon(Icons.chat), text: 'المحادثات'),
          Tab(icon: Icon(Icons.circle_outlined), text: 'الحالات'),
          Tab(icon: Icon(Icons.call), text: 'المكالمات'),
        ]),
      ),
      body: const TabBarView(children: [ChatsPage(), StatusPage(), CallPage()]),
    );
  }
}
