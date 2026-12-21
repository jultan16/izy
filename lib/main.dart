import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const blue = Color(0xFF1769FF);
const violet = Color(0xFF6D35E8);
const ink = Color(0xFF152144);
const soft = Color(0xFFF5F7FF);
const green = Color(0xFF16AA75);

void main() => runApp(const IzyApp());

class Memory {
 String id, type, content;
 int due, intervalMs, endAt;
 Memory({required this.id, required this.type, required this.content,
  required this.due, this.intervalMs = 60000, this.endAt = 0});
 bool get ready => due <= DateTime.now().millisecondsSinceEpoch;
 bool get active => endAt > DateTime.now().millisecondsSinceEpoch;
 Map<String, dynamic> toJson() => {'id': id, 'type': type, 'content': content,
  'due': due, 'intervalMs': intervalMs, 'endAt': endAt};
 factory Memory.fromJson(Map<String, dynamic> j) => Memory(
  id: j['id'], type: j['type'], content: j['content'] ?? '', due: j['due'],
  intervalMs: j['intervalMs'] ?? 60000, endAt: j['endAt'] ?? 0);
}

class IzyApp extends StatefulWidget {
 const IzyApp({super.key});
 @override
 State<IzyApp> createState() => _IzyAppState();
}

class _IzyAppState extends State<IzyApp> {
 final memories = <Memory>[];
 String? reviewId;
 @override
 void initState() {
  super.initState();
  IzyBridge.init();
  IzyBridge.requestPermission();
  _load();
  IzyBridge.onOpenMemory = (id) => setState(() => reviewId = id);
 }
 Future<void> _load() async {
  final p = await SharedPreferences.getInstance();
  final saved = p.getStringList('memories');
  if (saved == null || saved.isEmpty) {
   final now = DateTime.now().millisecondsSinceEpoch;
   memories.addAll([
    Memory(id: 'hello', type: 'text', content: 'Hello = Bonjour, Thank you = Merci',
     due: now + 10000, intervalMs: 60000, endAt: now + 3600000),
    Memory(id: 'photo', type: 'photo', content: '',
     due: now + 20000, intervalMs: 120000, endAt: now + 3600000),
   ]);
   await _save();
  } else {
   memories.addAll(saved.map((x) => Memory.fromJson(jsonDecode(x))));
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final m in memories) {
   if (m.active) {
    if (m.due <= now) m.due = now + m.intervalMs;
    await IzyBridge.schedule(m);
   }
  }
  if (mounted) setState(() {});
 }
 Future<void> _save() async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList('memories', memories.map((m) => jsonEncode(m.toJson())).toList());
 }
 Future<void> _add(String type, String content, int intervalMs, int durationMs) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final m = Memory(
   id: DateTime.now().microsecondsSinceEpoch.toString(),
   type: type, content: content,
   due: now + intervalMs, intervalMs: intervalMs, endAt: now + durationMs);
  memories.add(m);
  await _save();
  await IzyBridge.schedule(m);
  setState(() {});
 }
 Future<void> _answer(bool know) async {
  reviewId = null;
  setState(() {});
 }
 @override
 Widget build(BuildContext context) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
   useMaterial3: true, scaffoldBackgroundColor: soft,
   colorScheme: ColorScheme.fromSeed(seedColor: blue), fontFamily: 'Arial'),
  home: HomePage(
   memories: memories, reviewId: reviewId, onAdd: _add,
   onDelete: (m) async {
    memories.remove(m);
    await _save();
    await IzyBridge.stop(m);
    setState(() {});
   },
   onReview: (m) => setState(() => reviewId = m.id),
   onAnswer: _answer));
}

class HomePage extends StatefulWidget {
 final List<Memory> memories;
 final String? reviewId;
 final Future<void> Function(String, String, int, int) onAdd;
 final Future<void> Function(Memory) onDelete;
 final void Function(Memory) onReview;
 final Future<void> Function(bool) onAnswer;
 const HomePage({super.key, required this.memories, required this.reviewId,
  required this.onAdd, required this.onDelete, required this.onReview, required this.onAnswer});
 @override
 State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
 @override
 Widget build(BuildContext context) {
  final ready = widget.memories.where((m) => m.ready && m.active).toList();
  final List<Widget> content = [
   Row(children: [
    ClipRRect(
     borderRadius: BorderRadius.circular(15),
     child: Image.asset('assets/izy-logo.jpeg', width: 50, height: 50,
      fit: BoxFit.cover, alignment: const Alignment(0, -.55))),
    const SizedBox(width: 11),
    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
     Text('izy', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -1.5)),
     Text('MÉMORISATION SIMPLE', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: .8)),
    ])),
    _AddButton(onTap: () => _openAdd(context)),
   ]),
   const SizedBox(height: 27),
   const Text('APPRENDRE AUTREMENT', style: TextStyle(color: blue, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
   const SizedBox(height: 8),
   const Text('Les bonnes idées\nreviennent au bon moment.',
    style: TextStyle(color: ink, fontSize: 35, height: .98, fontWeight: FontWeight.w900, letterSpacing: -2)),
   const SizedBox(height: 14),
   const Text('Programme une information. Quand elle est prête, izy la fait apparaître dans une bulle à revoir.',
    style: TextStyle(color: Colors.grey, fontSize: 16, height: 1.5)),
   const SizedBox(height: 16),
   SizedBox(height: 50, child: _AddButton(full: true, onTap: () => _openAdd(context))),
   const SizedBox(height: 13),
   const Row(children: [
    Icon(Icons.check_circle, color: green, size: 20),
    SizedBox(width: 7),
    Text('Tes contenus restent dans ton téléphone',
     style: TextStyle(color: green, fontWeight: FontWeight.bold, fontSize: 12))
   ]),
   const SizedBox(height: 22),
   _Phone(memories: ready, onTap: widget.onReview),
   const SizedBox(height: 24),
   Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    const Text('Mes informations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
    Text('${ready.length} prête${ready.length > 1 ? 's' : ''}',
     style: const TextStyle(color: blue, fontWeight: FontWeight.bold, fontSize: 12)),
   ]),
   const SizedBox(height: 10),
   ...widget.memories.map((m) => _MemoryTile(memory: m, onDelete: () => widget.onDelete(m))),
  ];
  return Scaffold(body: SafeArea(child: Stack(children: [
   ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 34), children: content),
   if (widget.reviewId != null)
    _ReviewOverlay(
     memory: widget.memories.firstWhere((m) => m.id == widget.reviewId),
     onAnswer: widget.onAnswer),
  ])));
 }
 void _openAdd(BuildContext context) => showModalBottomSheet(
  context: context, isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => AddSheet(onAdd: widget.onAdd));
}

class _AddButton extends StatelessWidget {
 final VoidCallback onTap;
 final bool full;
 const _AddButton({required this.onTap, this.full = false});
 @override
 Widget build(BuildContext context) => SizedBox(
  width: full ? double.infinity : null, height: full ? 50 : 46,
  child: FilledButton(
   onPressed: onTap,
   style: FilledButton.styleFrom(backgroundColor: blue,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    padding: const EdgeInsets.symmetric(horizontal: 16)),
   child: const Text('+ Ajouter', style: TextStyle(fontWeight: FontWeight.w900))));
}

class _Phone extends StatelessWidget {
 final List<Memory> memories;
 final void Function(Memory) onTap;
 const _Phone({required this.memories, required this.onTap});
 @override
 Widget build(BuildContext context) {
  final lefts = [35.0, 192.0, 95.0, 170.0];
  final tops = [190.0, 250.0, 350.0, 405.0];
  return Center(child: Container(
   width: 320, height: 520, padding: const EdgeInsets.all(10),
   decoration: BoxDecoration(color: const Color(0xFF253B70),
    borderRadius: BorderRadius.circular(36),
    boxShadow: const [BoxShadow(color: Color(0x44253970), blurRadius: 28, offset: Offset(0, 16))]),
   child: ClipRRect(borderRadius: BorderRadius.circular(27),
    child: Container(color: const Color(0xFFEAF0FF), child: Stack(children: [
     Positioned(top: 0, left: 104, child: Container(width: 110, height: 25,
      decoration: const BoxDecoration(color: Color(0xFF253B70),
       borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))))),
     const Positioned(top: 44, left: 20, child: Text('izy •',
      style: TextStyle(color: blue, fontWeight: FontWeight.w900, fontSize: 12))),
     const Positioned(top: 43, right: 20, child: Text('Android',
      style: TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 11))),
     const Positioned(top: 88, left: 20, child: Text('À revoir',
      style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900))),
     Positioned(top: 123, left: 20,
      child: Text('${memories.length} bulle${memories.length > 1 ? 's' : ''} prête${memories.length > 1 ? 's' : ''}',
       style: const TextStyle(color: Colors.grey, fontSize: 12))),
     if (memories.isEmpty)
      const Center(child: Text('Ton espace de rappel\nTouche une bulle quand elle apparaît.',
       textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
     ...memories.asMap().entries.map((entry) => Positioned(
      left: lefts[entry.key % 4], top: tops[entry.key % 4],
      child: GestureDetector(onTap: () => onTap(entry.value), child: _Bubble(memory: entry.value)))),
    ])))));
 }
}

class _Bubble extends StatelessWidget {
 final Memory memory;
 const _Bubble({required this.memory});
 @override
 Widget build(BuildContext context) {
  Widget child;
  if (memory.type == 'text')
   child = const Text('abc', style: TextStyle(color: Colors.white, fontStyle: FontStyle.italic, fontWeight: FontWeight.w900, fontSize: 20));
  else if (memory.type == 'audio')
   child = const Text('♫', style: TextStyle(color: Colors.white, fontSize: 31));
  else if (memory.type == 'photo' && memory.content.isNotEmpty && File(memory.content).existsSync())
   child = Image.file(File(memory.content), fit: BoxFit.cover, width: 76, height: 76);
  else
   child = Text(memory.type == 'video' ? '▶' : memory.type == 'photo' ? '☀' : '♫',
    style: const TextStyle(color: Colors.white, fontSize: 25));
  return Container(width: 76, height: 76, alignment: Alignment.center,
   decoration: BoxDecoration(shape: BoxShape.circle,
    color: memory.type == 'text' ? blue : memory.type == 'audio' ? Colors.black
     : memory.type == 'video' ? violet : const Color(0xFFF3AE65),
    border: Border.all(color: Colors.white, width: 4),
    boxShadow: const [BoxShadow(color: Color(0x33253970), blurRadius: 12, offset: Offset(0, 5))]),
   child: ClipOval(child: child));
 }
}

class _MemoryTile extends StatelessWidget {
 final Memory memory;
 final VoidCallback onDelete;
 const _MemoryTile({required this.memory, required this.onDelete});
 @override
 Widget build(BuildContext context) => Card(
  margin: const EdgeInsets.only(bottom: 9), elevation: 0,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
  child: ListTile(
   contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
   leading: _Icon(type: memory.type),
   title: Text(_name(memory.type),
    style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
   subtitle: Text(
    '${memory.type == 'text' ? memory.content : (memory.content.isEmpty ? 'Exemple' : 'Fichier')}'
    ' · ${memory.active ? 'toutes les ${_every(memory.intervalMs)}' : 'terminée'}',
    maxLines: 1, overflow: TextOverflow.ellipsis,
    style: const TextStyle(color: ink, fontWeight: FontWeight.bold)),
   trailing: IconButton(onPressed: onDelete, icon: const Icon(Icons.close, color: Colors.grey))));
}

class _Icon extends StatelessWidget {
 final String type;
 const _Icon({required this.type});
 @override
 Widget build(BuildContext context) => Container(
  width: 43, height: 43, alignment: Alignment.center,
  decoration: BoxDecoration(
   color: type == 'audio' ? Colors.black : type == 'video' ? violet
    : type == 'photo' ? const Color(0xFFFFE2A4) : blue,
   borderRadius: BorderRadius.circular(13)),
  child: Text(type == 'text' ? 'abc' : type == 'photo' ? '▧' : type == 'video' ? '▶' : '♫',
   style: TextStyle(color: type == 'photo' ? ink : Colors.white, fontWeight: FontWeight.w900,
    fontStyle: type == 'text' ? FontStyle.italic : FontStyle.normal,
    fontSize: type == 'audio' ? 22 : 14)));
}

String _name(String type) =>
 {'text': 'TEXTE', 'photo': 'PHOTO', 'video': 'VIDÉO', 'audio': 'AUDIO'}[type]!;

String _every(int ms) {
 if (ms < 60000) return '${ms ~/ 1000} sec';
 if (ms < 3600000) return '${ms ~/ 60000} min';
 return '${ms ~/ 3600000} h';
}

class AddSheet extends StatefulWidget {
 final Future<void> Function(String, String, int, int) onAdd;
 const AddSheet({super.key, required this.onAdd});
 @override
 State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
 String type = 'text';
 final text = TextEditingController();
 final intervalValue = TextEditingController(text: '10');
 final durationValue = TextEditingController(text: '1');
 int intervalUnit = 1000;
 int durationUnit = 3600000;
 String path = '';
 Future<void> pick() async {
  final result = await FilePicker.platform.pickFiles(type: FileType.any);
  if (result != null && mounted) setState(() => path = result.files.single.path ?? '');
 }
 Widget _timeRow(String label, TextEditingController controller,
  List<(int, String)> units, int selected, void Function(int) onUnit) =>
  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
   Text(label, style: const TextStyle(fontWeight: FontWeight.w900, color: ink)),
   const SizedBox(height: 7),
   Row(children: [
    SizedBox(width: 80, child: TextField(
     controller: controller, keyboardType: TextInputType.number,
     textAlign: TextAlign.center,
     decoration: const InputDecoration(border: OutlineInputBorder(),
      contentPadding: EdgeInsets.symmetric(vertical: 10)))),
    const SizedBox(width: 8),
    ...units.map((u) => Padding(
     padding: const EdgeInsets.only(right: 7),
     child: ChoiceChip(label: Text(u.$2), selected: selected == u.$1,
      onSelected: (_) => setState(() => onUnit(u.$1))))),
   ]),
  ]);
 @override
 Widget build(BuildContext context) => Padding(
  padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
  child: Container(
   padding: const EdgeInsets.fromLTRB(18, 20, 18, 26),
   decoration: const BoxDecoration(color: Colors.white,
    borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
   child: SingleChildScrollView(child: Column(
    mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
    children: [
     const Text('Nouvelle bulle', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
     const SizedBox(height: 15),
     Wrap(spacing: 7, children: ['text', 'photo', 'video', 'audio']
      .map((x) => ChoiceChip(label: Text(_name(x)), selected: type == x,
       onSelected: (_) => setState(() => type = x))).toList()),
     const SizedBox(height: 13),
     type == 'text'
      ? TextField(controller: text, maxLines: 3,
       decoration: const InputDecoration(
        hintText: 'Ex. Paris = capitale de la France', border: OutlineInputBorder()))
      : OutlinedButton.icon(onPressed: pick, icon: const Icon(Icons.attach_file),
       label: Text(path.isEmpty ? 'Choisir le fichier du téléphone' : path.split('/').last)),
     const SizedBox(height: 16),
     _timeRow('Réapparaît toutes les', intervalValue,
      [(1000, 'sec'), (60000, 'min'), (3600000, 'heures')],
      intervalUnit, (v) => intervalUnit = v),
     const SizedBox(height: 14),
     _timeRow('Pendant', durationValue,
      [(60000, 'min'), (3600000, 'heures'), (86400000, 'jours')],
      durationUnit, (v) => durationUnit = v),
     const SizedBox(height: 16),
     SizedBox(width: double.infinity, child: FilledButton(
      onPressed: () async {
       final interval = (int.tryParse(intervalValue.text) ?? 10) * intervalUnit;
       var duration = (int.tryParse(durationValue.text) ?? 1) * durationUnit;
       if (duration < interval) duration = interval;
       Navigator.pop(context);
       await widget.onAdd(type, type == 'text' ? text.text : path, interval, duration);
      },
      child: const Text('Créer la bulle', style: TextStyle(fontWeight: FontWeight.bold)))),
    ])),
  ),
 );
}

class _ReviewOverlay extends StatelessWidget {
 final Memory memory;
 final Future<void> Function(bool) onAnswer;
 const _ReviewOverlay({required this.memory, required this.onAnswer});
 @override
 Widget build(BuildContext context) => Positioned.fill(
  child: ColoredBox(color: const Color(0x880D1A3F),
   child: Center(child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Material(borderRadius: BorderRadius.circular(25),
     child: Padding(padding: const EdgeInsets.all(18),
      child: SizedBox(width: double.infinity,
       child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${_name(memory.type)} · À REVOIR',
         style: const TextStyle(color: blue, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
        const SizedBox(height: 15),
        if (memory.type == 'text')
         Text(memory.content, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900,color: Colors.white, fontSize: 31));
  else if (memory.type == 'photo' && memory.content.isNotEmpty && File(memory.content).existsSync())
   child = Image.file(File(memory.content), fit: BoxFit.cover, width: 76, height: 76);
  else
   child = Text(memory.type == 'video' ? '▶' : memory.type == 'photo' ? '☀' : '♫', style: const TextStyle(color: Colors.white, fontSize: 25));
  return Container(
   width: 76,
   height: 76,
   alignment: Alignment.center,
   decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: memory.type == 'text' ? blue : memory.type == 'audio' ? Colors.black : memory.type == 'video' ? violet : const Color(0xFFF3AE65),
    border: Border.all(color: Colors.white, width: 4),
    boxShadow: const [BoxShadow(color: Color(0x33253970), blurRadius: 12, offset: Offset(0, 5))]),
   child: ClipOval(child: child));
 }
}

class _MemoryTile extends StatelessWidget {
 final Memory memory;
 final VoidCallback onDelete;
 const _MemoryTile({required this.memory, required this.onDelete});
 @override
 Widget build(BuildContext context) => Card(
  margin: const EdgeInsets.only(bottom: 9),
  elevation: 0,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
  child: ListTile(
   contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
   leading: _Icon(type: memory.type),
   title: Text(_name(memory.type), style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
   subtitle: Text(
    memory.type == 'text' ? memory.content : '${memory.content.isEmpty ? 'Exemple' : 'Fichier'} · ${memory.ready ? 'Prête maintenant' : _due(memory.due)}',
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(color: ink, fontWeight: FontWeight.bold)),
   trailing: IconButton(onPressed: onDelete, icon: const Icon(Icons.close, color: Colors.grey))));
}

class _Icon extends StatelessWidget {
 final String type;
 const _Icon({required this.type});
 @override
 Widget build(BuildContext context) => Container(
  width: 43,
  height: 43,
  alignment: Alignment.center,
  decoration: BoxDecoration(
   color: type == 'audio' ? Colors.black : type == 'video' ? violet : type == 'photo' ? const Color(0xFFFFE2A4) : blue,
   borderRadius: BorderRadius.circular(13)),
  child: Text(
   type == 'text' ? 'abc' : type == 'photo' ? '▧' : type == 'video' ? '▶' : '♫',
   style: TextStyle(
    color: type == 'photo' ? ink : Colors.white,
    fontWeight: FontWeight.w900,
    fontStyle: type == 'text' ? FontStyle.italic : FontStyle.normal,
    fontSize: type == 'audio' ? 22 : 14)));
}

String _name(String type) => {'text': 'TEXTE', 'photo': 'PHOTO', 'video': 'VIDÉO', 'audio': 'AUDIO'}[type]!;

String _due(int t) {
 final d = t - DateTime.now().millisecondsSinceEpoch;
 if (d < 60000) return 'dans ${d ~/ 1000}s';
 if (d < 3600000) return 'dans ${d ~/ 60000} min';
 return 'demain';
}

class AddSheet extends StatefulWidget {
 final Future<void> Function(String, String, int) onAdd;
 const AddSheet({super.key, required this.onAdd});
 @override
 State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
 String type = 'text';
 int delay = 10;
 final text = TextEditingController();
 String path = '';
 Future<void> pick() async {
  final result = await FilePicker.platform.pickFiles(type: FileType.any);
  if (result != null && mounted) setState(() => path = result.files.single.path ?? '');
 }
 @override
 Widget build(BuildContext context) => Padding(
  padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
  child: Container(
   padding: const EdgeInsets.fromLTRB(18, 20, 18, 26),
   decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
   child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
     const Text('Nouvelle bulle', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
     const SizedBox(height: 15),
     Wrap(
      spacing: 7,
      children: ['text', 'photo', 'video', 'audio']
       .map((x) => ChoiceChip(label: Text(_name(x)), selected: type == x, onSelected: (_) => setState(() => type = x)))
       .toList()),
     const SizedBox(height: 13),
     type == 'text'
      ? TextField(controller: text, maxLines: 3, decoration: const InputDecoration(hintText: 'Ex. Paris = capitale de la France', border: OutlineInputBorder()))
      : OutlinedButton.icon(onPressed: pick, icon: const Icon(Icons.attach_file), label: Text(path.isEmpty ? 'Choisir le fichier du téléphone' : path.split('/').last)),
     const SizedBox(height: 13),
     Wrap(
      spacing: 7,
      children: [(10, '10 sec'), (60, '1 min'), (3600, '1 heure'), (86400, 'Demain')]
       .map((x) => ChoiceChip(label: Text(x.$2), selected: delay == x.$1, onSelected: (_) => setState(() => delay = x.$1)))
       .toList()),
     const SizedBox(height: 15),
     SizedBox(
      width: double.infinity,
      child: FilledButton(
       onPressed: () async {
        Navigator.pop(context);
        await widget.onAdd(type, type == 'text' ? text.text : path, delay == 86400 ? 86400000 : delay * 1000);
       },
       child: const Text('Créer la bulle', style: TextStyle(fontWeight: FontWeight.bold)))),
    ]),
  ),
 );
}

class _ReviewOverlay extends StatelessWidget {
 final Memory memory;
 final Future<void> Function(bool) onAnswer;
 const _ReviewOverlay({required this.memory, required this.onAnswer});
 @override
 Widget build(BuildContext context) => Positioned.fill(
  child: ColoredBox(
   color: const Color(0x880D1A3F),
   child: Center(
    child: Padding(
     padding: const EdgeInsets.symmetric(horizontal: 12),
     child: Material(
      borderRadius: BorderRadius.circular(25),
      child: Padding(
       padding: const EdgeInsets.all(18),
       child: SizedBox(
        width: double.infinity,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
         Text('${_name(memory.type)} · À REVOIR',
          style: const TextStyle(color: blue, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
         const SizedBox(height: 15),
         if (memory.type == 'text')
          Text(memory.content, textAlign: TextAlign.center,
           style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: ink))
         else if (memory.type == 'audio')
          const Icon(Icons.music_note, size: 82, color: Colors.black)
         else if (memory.type == 'video')
          const Icon(Icons.play_circle_fill, size: 86, color: violet)
         else if (memory.content.isNotEmpty && File(memory.content).existsSync())
          InteractiveViewer(
           minScale: 1,
           maxScale: 4,
           child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.file(File(memory.content),
             width: double.infinity, height: 340, fit: BoxFit.cover)))
         else
          const Icon(Icons.photo, size: 86, color: blue),
         const SizedBox(height: 18),
         Row(children: [
          Expanded(child: FilledButton(
           style: FilledButton.styleFrom(backgroundColor: green),
           onPressed: () => onAnswer(true),
           child: const Text('Je sais'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(
           onPressed: () => onAnswer(false),
           child: const Text('Je ne sais pas encore'))),
         ]),
        ]),
       ),
      ),
     ),
    ),
   ),
  ),
 );
}

class IzyBridge {
 static Function(String)? onOpenMemory;
 static const channel = MethodChannel('izy.overlay');
 static void init() {
  channel.setMethodCallHandler((call) async {
   if (call.method == 'openMemory' && call.arguments is String)
    onOpenMemory?.call(call.arguments as String);
  });
  channel.invokeMethod<String>('getPendingMemoryId').then((id) {
   if (id != null) onOpenMemory?.call(id);
  });
 }
 static Future<void> requestPermission() async {
  try { await channel.invokeMethod('requestOverlayPermission'); } catch (_) {}
 }
 static Future<void> schedule(Memory m) async {
  try {
   await channel.invokeMethod('scheduleBubble',
    {'id': m.id, 'type': m.type, 'content': m.content, 'due': m.due});
  } catch (_) {}
 }
 static Future<void> show(Memory m) async {
  try {
   await channel.invokeMethod('showBubble',
    {'id': m.id, 'type': m.type, 'content': m.content});
  } catch (_) {}
 }
 static Future<void> stop(Memory m) async {
  try { await channel.invokeMethod('stopBubble', {'id': m.id}); } catch (_) {}
 }
}
