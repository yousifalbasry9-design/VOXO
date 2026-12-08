import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'store.dart';
import 'chats_page.dart';

class StatusPage extends StatelessWidget {
  const StatusPage({super.key});

  Future<void> publish(BuildContext context, {String text = '', List<int>? image}) async {
    final n = await store.postStatus(text: text, image: image);
    if (context.mounted) toast(context, 'انتشرت الحالة، ووصلت إلى $n');
  }

  Future<void> addText(BuildContext context) async {
    final t = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حالة نصية'),
        content: TextField(controller: t, maxLength: 200),
        actions: [TextButton(onPressed: () => Navigator.pop(c, t.text.trim()), child: const Text('نشر'))],
      ),
    );
    if (result != null && result.isNotEmpty && context.mounted) await publish(context, text: result);
  }

  Future<void> addImage(BuildContext context) async {
    final image = await store.pickImage(ImageSource.gallery);
    if (image != null && context.mounted) await publish(context, image: image);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [
        FloatingActionButton.small(heroTag: 'text', onPressed: () => addText(context), child: const Icon(Icons.edit)),
        const SizedBox(height: 8),
        FloatingActionButton(heroTag: 'image', onPressed: () => addImage(context), child: const Icon(Icons.add_photo_alternate)),
      ]),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(children: [
          for (final s in store.liveStatuses)
            Card(
              margin: const EdgeInsets.all(8),
              child: Column(children: [
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(s['name']),
                  subtitle: Text(TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(s['time'])).format(context)),
                ),
                if (s['image'] != null) Image.file(store.imageFile(s['image'])),
                if (s['text'] != '') Padding(padding: const EdgeInsets.all(16), child: Text(s['text'], style: const TextStyle(fontSize: 20))),
              ]),
            ),
        ]),
      ),
    );
  }
}
