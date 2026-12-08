import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

const port = 4040;
const maxBytes = 8 * 1024 * 1024;

/// البيانات والشبكة المحلية بمكان واحد
class Store extends ChangeNotifier {
  late Directory dir;
  String myName = 'مستخدم';
  String myIp = '';
  String? error;
  Map<String, String> contacts = {}; // IP -> الاسم
  Map<String, int> walls = {}; // IP -> رقم الخلفية
  bool welcomed = false;
  Set<String> blocked = {}; // عناوين المحظورين
  String myPhone = '';
  List<Map<String, dynamic>> messages = [];
  List<Map<String, dynamic>> statuses = [];
  Future<void> _saving = Future.value();

  Future<void> init() async {
    try {
      dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/data.json');
      if (await f.exists()) {
        final d = jsonDecode(await f.readAsString());
        myName = d['name'];
        walls = Map<String, int>.from(d['walls'] ?? {});
        welcomed = d['welcomed'] ?? false;
        blocked = Set<String>.from(d['blocked'] ?? []);
        myPhone = d['phone'] ?? '';
        contacts = Map<String, String>.from(d['contacts']);
        messages = List<Map<String, dynamic>>.from(d['messages']);
        statuses = List<Map<String, dynamic>>.from(d['statuses']);
      }
      final nets = await NetworkInterface.list(type: InternetAddressType.IPv4);
      myIp = [for (final n in nets) for (final a in n.addresses) '${n.name}: ${a.address}'].join('\n');
      final server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      server.listen(_receive);
    } catch (e) {
      error = '$e';
    }
    notifyListeners();
  }

  void changed() {
    notifyListeners();
    final data = jsonEncode({'name': myName, 'walls': walls, 'welcomed': welcomed, 'blocked': blocked.toList(), 'phone': myPhone, 'contacts': contacts, 'messages': messages, 'statuses': statuses});
    _saving = _saving.then((_) async {
      await File('${dir.path}/data.json').writeAsString(data);
    }).catchError((e) => debugPrint('save: $e'));
  }

  List<Map<String, dynamic>> get liveStatuses {
    final limit = DateTime.now().subtract(const Duration(hours: 24)).millisecondsSinceEpoch;
    return statuses.where((s) => s['time'] > limit && !blocked.contains(s['peer'])).toList().reversed.toList();
  }

  void toggleBlock(String ip) {
    if (!blocked.remove(ip)) blocked.add(ip);
    changed();
  }

  File imageFile(String name) => File('${dir.path}/$name');

  Future<String> _saveImage(List<int> bytes) async {
    final name = 'img_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await imageFile(name).writeAsBytes(bytes);
    return name;
  }

  Future<List<int>?> pickImage(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 70);
    return x?.readAsBytes();
  }

  Future<void> _receive(Socket s) async {
    try {
      final from = s.remoteAddress.address;
      if (blocked.contains(from)) return; // المحظور ما نستلم منه شي
      final buffer = BytesBuilder();
      await for (final chunk in s.timeout(const Duration(seconds: 30))) {
        buffer.add(chunk);
        if (buffer.length > maxBytes) return;
      }
      final m = jsonDecode(utf8.decode(buffer.takeBytes()));
      if (blocked.contains(from)) return;
      final name = m['name'] as String;
      final text = m['text'] as String? ?? '';
      final image = m['image'] == null ? null : await _saveImage(base64Decode(m['image']));
      contacts[from] = name;
      final item = <String, dynamic>{'text': text, 'image': image, 'time': DateTime.now().millisecondsSinceEpoch};
      if (m['type'] == 'status') {
        statuses.add({...item, 'name': name, 'peer': from});
      } else {
        messages.add({...item, 'peer': from, 'mine': false});
      }
      changed();
    } catch (e) {
      debugPrint('receive: $e');
    } finally {
      s.destroy();
    }
  }

  Future<bool> _deliver(String ip, Map<String, dynamic> m) async {
    Socket? s;
    try {
      s = await Socket.connect(ip, port, timeout: const Duration(seconds: 5));
      s.add(utf8.encode(jsonEncode({...m, 'name': myName})));
      await s.flush();
      await s.close();
      return true;
    } catch (_) {
      return false;
    } finally {
      s?.destroy();
    }
  }

  Future<bool> sendMessage(String ip, {String text = '', List<int>? image}) async {
    if (blocked.contains(ip)) return false;
    final ok = await _deliver(ip, {'type': 'msg', 'text': text, 'image': image == null ? null : base64Encode(image)});
    if (!ok) return false;
    messages.add({
      'peer': ip,
      'mine': true,
      'text': text,
      'image': image == null ? null : await _saveImage(image),
      'time': DateTime.now().millisecondsSinceEpoch,
    });
    changed();
    return true;
  }

  /// ينشر الحالة لكل جهات الاتصال المتاحة على الشبكة، ويرجع عدد اللي وصلتهم
  Future<int> postStatus({String text = '', List<int>? image}) async {
    statuses.add({
      'name': myName,
      'text': text,
      'image': image == null ? null : await _saveImage(image),
      'time': DateTime.now().millisecondsSinceEpoch,
    });
    changed();
    final data = {'type': 'status', 'text': text, 'image': image == null ? null : base64Encode(image)};
    final results = await Future.wait(contacts.keys.where((ip) => !blocked.contains(ip)).map((ip) => _deliver(ip, data)));
    return results.where((r) => r).length;
  }
}

final store = Store();
