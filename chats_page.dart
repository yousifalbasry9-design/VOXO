import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'store.dart';
import 'wallpapers.dart';
import 'stickers.dart';

void toast(BuildContext c, String s) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s)));

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});

  Future<void> add(BuildContext context) async {
    final name = TextEditingController(), ip = TextEditingController();
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('جهة اتصال جديدة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
          TextField(controller: ip, decoration: const InputDecoration(labelText: 'عنوان IP')),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              if (ip.text.trim().isEmpty) return;
              store.contacts[ip.text.trim()] = name.text.trim().isEmpty ? ip.text.trim() : name.text.trim();
              store.changed();
              Navigator.pop(c);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(heroTag: 'add', onPressed: () => add(context), child: const Icon(Icons.person_add)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => store.contacts.isEmpty
            ? const Center(child: Text('أضف جهة اتصال حتى تبدي السوالف'))
            : ListView(children: [
                for (final e in store.contacts.entries)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(e.value),
                    subtitle: Text(store.blocked.contains(e.key) ? '🚫 محظور' : e.key),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(ip: e.key))),
                  ),
              ]),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String ip;
  const ChatScreen({super.key, required this.ip});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final text = TextEditingController();
  bool busy = false;

  void pickWallpaper() {
    showModalBottomSheet(
      context: context,
      builder: (c) => GridView.count(
        crossAxisCount: 4,
        padding: const EdgeInsets.all(12),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.7,
        children: [
          for (var i = 0; i < wallpaperCount; i++)
            GestureDetector(
              onTap: () {
                store.walls[widget.ip] = i;
                store.changed();
                Navigator.pop(c);
              },
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Wallpaper(index: i)),
            ),
        ],
      ),
    );
  }

  Future<void> pickSticker() async {
    final i = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(12),
        childAspectRatio: 0.85,
        children: [
          for (var i = 0; i < stickers.length; i++)
            GestureDetector(onTap: () => Navigator.pop(c, i), child: FittedBox(child: Sticker(i))),
        ],
      ),
    );
    if (i != null && !await store.sendMessage(widget.ip, text: stickerCode(i)) && mounted) {
      toast(context, 'ما وصل الملصق');
    }
  }

  Future<void> send({ImageSource? source}) async {
    if (busy) return;
    final body = text.text.trim();
    if (source == null && body.isEmpty) return;
    setState(() => busy = true);
    try {
      final image = source == null ? null : await store.pickImage(source);
      if (source != null && image == null) return;
      final ok = await store.sendMessage(widget.ip, text: source == null ? body : '', image: image);
      if (ok && source == null) text.clear();
      if (!ok && mounted) toast(context, 'ما وصلت، تأكد من الشبكة والعنوان');
    } catch (e) {
      if (mounted) toast(context, 'خطأ: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Widget bubble(Map<String, dynamic> m) {
    final bool mine = m['mine'];
    final sticker = m['image'] == null ? stickerIndex(m['text']) : null;
    final time = TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(m['time'])).format(context);
    final ink = mine && sticker == null ? Colors.white : Colors.black87;
    final Widget content = m['image'] != null
        ? ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(store.imageFile(m['image']), width: 220))
        : sticker != null
            ? Sticker(sticker)
            : Text(m['text'], style: TextStyle(color: ink, fontSize: 16));
    const r = Radius.circular(20), tail = Radius.circular(4);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      padding: const EdgeInsets.all(10),
      constraints: const BoxConstraints(maxWidth: 280),
      decoration: sticker != null
          ? null
          : BoxDecoration(
              color: mine ? null : Colors.white,
              gradient: mine ? const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2563EB)]) : null,
              borderRadius: BorderRadius.only(topLeft: r, topRight: r, bottomLeft: mine ? r : tail, bottomRight: mine ? tail : r),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
            ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        content,
        const SizedBox(height: 4),
        Container(
          padding: EdgeInsets.symmetric(horizontal: sticker != null ? 6 : 0),
          decoration: sticker != null ? BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(8)) : null,
          child: Text(time, style: TextStyle(color: ink.withAlpha(180), fontSize: 11)),
        ),
      ]),
    );
  }

  Widget inputBar() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(30),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.emoji_emotions), onPressed: pickSticker),
          Expanded(child: TextField(controller: text, decoration: const InputDecoration(hintText: 'اكتب رسالة', border: InputBorder.none))),
          IconButton(icon: const Icon(Icons.photo), onPressed: () => send(source: ImageSource.gallery)),
          IconButton(icon: const Icon(Icons.camera_alt), onPressed: () => send(source: ImageSource.camera)),
          IconButton.filled(icon: const Icon(Icons.send), onPressed: send),
          const SizedBox(width: 4),
        ]),
      ),
    );
  }

  Widget quickReplies() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final e in ['😂', '❤️', '🔥', '👍', '😍', '🌹', 'هلا بيك', 'شكو ماكو؟'])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ActionChip(
              label: Text(e),
              onPressed: () async {
                if (!await store.sendMessage(widget.ip, text: e) && mounted) toast(context, 'ما وصلت');
              },
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final blocked = store.blocked.contains(widget.ip);
        final list = store.messages.where((m) => m['peer'] == widget.ip).toList().reversed.toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(store.contacts[widget.ip] ?? widget.ip),
            actions: [
              IconButton(icon: const Icon(Icons.wallpaper), onPressed: pickWallpaper),
              IconButton(
                tooltip: blocked ? 'رفع الحظر' : 'حظر',
                icon: Icon(blocked ? Icons.lock_open : Icons.block, color: Colors.red),
                onPressed: () => store.toggleBlock(widget.ip),
              ),
            ],
          ),
          body: Wallpaper(
            index: store.walls[widget.ip] ?? 0,
            child: SafeArea(
              child: Column(children: [
                Expanded(
                  child: ListView.builder(
                    reverse: true,
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final m = list[i];
                      return TweenAnimationBuilder<double>(
                        key: ValueKey(m['time']),
                        tween: Tween(begin: 0.7, end: 1),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutBack,
                        builder: (_, v, child) => Transform.scale(scale: v, child: child),
                        child: Align(
                          alignment: m['mine'] ? Alignment.centerRight : Alignment.centerLeft,
                          child: bubble(m),
                        ),
                      );
                    },
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
                if (blocked)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.block, color: Colors.red),
                      title: const Text('هذا الشخص محظور'),
                      trailing: TextButton(onPressed: () => store.toggleBlock(widget.ip), child: const Text('رفع الحظر')),
                    ),
                  )
                else ...[
                  quickReplies(),
                  inputBar(),
                ],
              ]),
            ),
          ),
        );
      },
    );
  }
}
