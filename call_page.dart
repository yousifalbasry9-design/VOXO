import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

// للشبكات الصعبة أضف هنا سيرفر TURN مالتك
const iceServers = [
  {'urls': 'stun:stun.l.google.com:19302'},
  // {'urls': 'turn:HOST:3478', 'username': 'USER', 'credential': 'PASS'},
];

/// يضبط صوت Opus للنت الضعيف: معدل قليل وتصحيح للضياع
String lowData(String sdp) {
  final id = RegExp(r'a=rtpmap:(\d+) opus/48000').firstMatch(sdp)?.group(1);
  if (id == null) return sdp;
  return sdp.replaceFirstMapped(RegExp('a=fmtp:$id ([^\r\n]*)'),
      (m) => 'a=fmtp:$id ${m[1]};maxaveragebitrate=20000;useinbandfec=1;usedtx=1');
}

class CallPage extends StatefulWidget {
  const CallPage({super.key});
  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> with AutomaticKeepAliveClientMixin {
  final url = TextEditingController(text: 'ws://192.168.1.10:8080');
  final room = TextEditingController(text: 'room1');
  final myId = '${Random().nextInt(1 << 32)}';
  final local = RTCVideoRenderer(), remote = RTCVideoRenderer();
  late final Future<void> ready = Future.wait([local.initialize(), remote.initialize()]);

  WebSocket? ws;
  RTCPeerConnection? pc;
  MediaStream? mic;
  Timer? retry, watchdog;
  final pending = <RTCIceCandidate>[];
  bool active = false, connected = false, remoteSet = false, video = false;
  int call = 0; // يتغير مع كل مكالمة حتى نهمل الأحداث القديمة
  String? nid; // رقم جولة التفاوض الحالية
  String status = 'غير متصل';

  @override
  bool get wantKeepAlive => true;

  void show(String s) {
    if (mounted) setState(() => status = s);
  }

  void signal(Map<String, dynamic> m) {
    if (ws?.readyState == WebSocket.open) ws!.add(jsonEncode(m));
  }

  Future<void> start() async {
    if (active) return;
    active = true;
    final mine = ++call;
    try {
      show('جاري الاتصال...');
      await ready;
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': {'echoCancellation': true, 'noiseSuppression': true, 'autoGainControl': true},
        'video': video
            ? {'facingMode': 'user', 'width': 320, 'height': 240, 'frameRate': 15}
            : false,
      });
      if (mine != call) {
        await stream.dispose();
        return;
      }
      mic = stream;
      local.srcObject = stream;
      await connect(mine);
    } catch (e) {
      await hangUp();
      show('خطأ: $e');
    }
  }

  Future<void> connect(int mine) async {
    if (mine != call) return;
    try {
      final s = await WebSocket.connect(url.text.trim()).timeout(const Duration(seconds: 15));
      if (mine != call) {
        s.close();
        return;
      }
      ws = s;
      s.pingInterval = const Duration(seconds: 8);
      s.asyncMap((d) async {
        if (ws == s) await handle(jsonDecode(d as String), mine);
      }).listen(
        (_) {},
        onError: (e) => debugPrint('signal: $e'),
        onDone: () {
          if (ws == s) reconnect(mine);
        },
      );
      signal({'type': 'join', 'room': room.text.trim(), 'id': myId});
      if (!connected) show('بانتظار الطرف الثاني');
    } catch (_) {
      reconnect(mine);
    }
  }

  void reconnect(int mine) {
    if (mine != call) return;
    final old = ws;
    ws = null;
    old?.close();
    if (!connected) show('النت ضعيف، جاري إعادة الاتصال...');
    retry?.cancel();
    retry = Timer(const Duration(seconds: 3), () => connect(mine));
  }

  Future<void> newPeer(int mine, String id) async {
    watchdog?.cancel();
    final old = pc;
    pc = null;
    await old?.close();
    nid = id;
    connected = false;
    remoteSet = false;
    pending.clear();
    final p = await createPeerConnection({'iceServers': iceServers});
    if (mine != call) {
      await p.close();
      return;
    }
    pc = p;
    for (final t in mic!.getTracks()) {
      final sender = await p.addTrack(t, mic!);
      if (t.kind == 'video') {
        final params = sender.parameters;
        for (final e in params.encodings ?? <RTCRtpEncoding>[]) {
          e.maxBitrate = 150000;
          e.maxFramerate = 15;
        }
        await sender.setParameters(params);
      }
    }
    p.onTrack = (e) {
      if (pc == p && e.streams.isNotEmpty && mounted) {
        setState(() => remote.srcObject = e.streams.first);
      }
    };
    p.onIceCandidate = (c) {
      if (pc == p) signal({'type': 'ice', 'nid': id, 'candidate': c.toMap()});
    };
    p.onConnectionState = (s) {
      if (pc != p) return;
      if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        connected = true;
        watchdog?.cancel();
        show('المكالمة شغالة');
      } else if (s == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
          s == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        connected = false;
        show('انقطع النت، جاري إعادة الاتصال...');
        // ننتظر شوية، يمكن يرجع وحده
        watch(mine, 6);
      }
    };
    watch(mine, 25);
  }

  void watch(int mine, int seconds) {
    watchdog?.cancel();
    watchdog = Timer(Duration(seconds: seconds), () {
      if (!connected) reconnect(mine);
    });
  }

  Future<void> handle(dynamic m, int mine) async {
    if (mine != call) return;
    try {
      switch (m['type']) {
        case 'ready':
          if (connected) return;
          final id = '$myId-${DateTime.now().microsecondsSinceEpoch}';
          await newPeer(mine, id);
          final p = pc!;
          final offer = await p.createOffer();
          final sdp = lowData(offer.sdp!);
          signal({'type': 'offer', 'nid': id, 'sdp': sdp});
          await p.setLocalDescription(RTCSessionDescription(sdp, 'offer'));
        case 'offer':
          await newPeer(mine, m['nid']);
          final p = pc!;
          await setRemote(m['sdp'], 'offer');
          final answer = await p.createAnswer();
          final sdp = lowData(answer.sdp!);
          signal({'type': 'answer', 'nid': nid, 'sdp': sdp});
          await p.setLocalDescription(RTCSessionDescription(sdp, 'answer'));
        case 'answer':
          if (m['nid'] == nid) await setRemote(m['sdp'], 'answer');
        case 'ice':
          if (m['nid'] != nid) return;
          final c = m['candidate'];
          final ice = RTCIceCandidate(c['candidate'], c['sdpMid'], c['sdpMLineIndex']);
          remoteSet ? await pc?.addCandidate(ice) : pending.add(ice);
        case 'peer-lost':
          if (!connected) show('بانتظار رجوع الطرف الثاني...');
        case 'bye':
          await hangUp();
          show('الطرف الثاني أنهى المكالمة');
        case 'full':
          await hangUp();
          show('الغرفة ممتلئة');
      }
    } catch (e) {
      debugPrint('call: $e');
      reconnect(mine);
    }
  }

  Future<void> setRemote(String sdp, String type) async {
    await pc!.setRemoteDescription(RTCSessionDescription(sdp, type));
    remoteSet = true;
    for (final c in pending) {
      await pc!.addCandidate(c);
    }
    pending.clear();
  }

  Future<void> hangUp() async {
    call++;
    active = false;
    connected = false;
    retry?.cancel();
    watchdog?.cancel();
    final s = ws, p = pc, m = mic;
    ws = null;
    pc = null;
    mic = null;
    nid = null;
    pending.clear();
    s?.close();
    if (m != null) {
      local.srcObject = null;
      remote.srcObject = null;
      for (final t in m.getTracks()) {
        await t.stop();
      }
      await m.dispose();
    }
    await p?.close();
    show('غير متصل');
  }

  void endByUser() {
    signal({'type': 'bye'});
    hangUp();
  }

  @override
  void dispose() {
    signal({'type': 'bye'});
    hangUp().then((_) {
      local.dispose();
      remote.dispose();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        TextField(controller: url, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'عنوان السيرفر')),
        TextField(controller: room, decoration: const InputDecoration(labelText: 'اسم الغرفة (نفسه عند الطرفين)')),
        SwitchListTile(
          title: const Text('فيديو (للنت الضعيف خليه طافي)'),
          value: video,
          onChanged: (v) => setState(() => video = v),
        ),
        Text(status),
        if (video)
          Expanded(
            child: Row(children: [
              Expanded(child: RTCVideoView(local, mirror: true)),
              Expanded(child: RTCVideoView(remote)),
            ]),
          ),
        FilledButton.icon(onPressed: start, icon: const Icon(Icons.call), label: const Text('اتصال')),
        TextButton.icon(onPressed: endByUser, icon: const Icon(Icons.call_end, color: Colors.red), label: const Text('إنهاء')),
      ]),
    );
  }
}
