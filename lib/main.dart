import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Adireshin server ɗinku a Render
const String kServer = 'https://dn-store-submit.onrender.com';
const int kMaxBytes = 80 * 1024 * 1024;

void main() => runApp(const DnStoreDataApp());

class DnStoreDataApp extends StatelessWidget {
  const DnStoreDataApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DN STORE DATA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1A73E8), useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF1A73E8),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const SubmitPage(),
    );
  }
}

class SubmitPage extends StatefulWidget {
  const SubmitPage({super.key});

  @override
  State<SubmitPage> createState() => _SubmitPageState();
}

class _SubmitPageState extends State<SubmitPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _version = TextEditingController();
  final _package = TextEditingController();
  final _developer = TextEditingController();
  final _desc = TextEditingController();

  static const _categories = ['Kayan aiki', 'Wasanni', 'Ilimi', 'Sadarwa', 'Kiwon lafiya', 'Wasu'];
  String _category = 'Kayan aiki';
  String? _iconPath;
  String? _iconName;

  String? _apkPath;
  String? _apkName;
  int _apkSize = 0;
  bool _sending = false;
  String? _msg;
  bool _ok = false;

  @override
  void dispose() {
    for (final c in [_name, _version, _package, _developer, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any);
    if (r == null || r.files.single.path == null) return;
    final f = r.files.single;
    if (!f.name.toLowerCase().endsWith('.apk')) {
      setState(() { _msg = 'Ku zaɓi fayil mai ƙarewa da .apk'; _ok = false; });
      return;
    }
    if (f.size > kMaxBytes) {
      setState(() { _msg = 'APK ya wuce 80MB'; _ok = false; });
      return;
    }
    setState(() {
      _apkPath = f.path;
      _apkName = f.name;
      _apkSize = f.size;
      _msg = null;
    });
  }

  Future<void> _pickIcon() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    if (r == null || r.files.single.path == null) return;
    final f = r.files.single;
    if (!f.name.toLowerCase().endsWith('.png')) {
      setState(() { _msg = 'Icon dole ya zama PNG'; _ok = false; });
      return;
    }
    if (f.size > 1024 * 1024) {
      setState(() { _msg = 'Icon bai kamata ya wuce 1MB ba'; _ok = false; });
      return;
    }
    setState(() { _iconPath = f.path; _iconName = f.name; _msg = null; });
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    if (_apkPath == null) {
      setState(() { _msg = 'Ku zaɓi fayil ɗin APK tukuna'; _ok = false; });
      return;
    }
    setState(() { _sending = true; _msg = 'Ana tura... (na iya ɗaukar minti ɗaya)'; _ok = true; });
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$kServer/submit'))
        ..fields['name'] = _name.text.trim()
        ..fields['version'] = _version.text.trim()
        ..fields['packageName'] = _package.text.trim()
        ..fields['developer'] = _developer.text.trim()
        ..fields['description'] = _desc.text.trim()
        ..fields['category'] = _category
        ..files.add(await http.MultipartFile.fromPath('apk', _apkPath!));
      if (_iconPath != null) {
        req.files.add(await http.MultipartFile.fromPath('icon', _iconPath!));
      }
      final streamed = await req.send().timeout(const Duration(minutes: 5));
      final body = await http.Response.fromStream(streamed);
      if (streamed.statusCode == 200) {
        setState(() {
          _ok = true;
          _msg = 'An karɓa. Za a duba app ɗinku kafin ya bayyana a DN STORE.';
          _apkPath = null;
          _apkName = null;
          _iconPath = null;
          _iconName = null;
        });
        _form.currentState!.reset();
        for (final c in [_name, _version, _package, _developer, _desc]) {
          c.clear();
        }
      } else if (streamed.statusCode == 429) {
        setState(() { _ok = false; _msg = 'Kun tura da yawa. Ku jira awa ɗaya.'; });
      } else {
        setState(() { _ok = false; _msg = 'Ya gaza (${streamed.statusCode}). ${_short(body.body)}'; });
      }
    } on SocketException {
      setState(() { _ok = false; _msg = 'Babu intanet ko server bai amsa ba'; });
    } catch (e) {
      setState(() { _ok = false; _msg = 'An samu matsala, ku sake gwadawa'; });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _short(String s) => s.length > 120 ? s.substring(0, 120) : s;

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajibi ne' : null;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('DN STORE DATA')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Tura app ɗinku zuwa DN STORE',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Za a duba shi kafin ya bayyana a store.',
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            Form(
              key: _form,
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Sunan app', border: OutlineInputBorder()),
                  validator: _req,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _version,
                  decoration: const InputDecoration(labelText: 'Version (misali 1.0.0)', border: OutlineInputBorder()),
                  validator: _req,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _package,
                  autocorrect: false,
                  decoration: const InputDecoration(
                      labelText: 'Package name (misali com.suna.app)', border: OutlineInputBorder()),
                  validator: (v) {
                    if (_req(v) != null) return 'Wajibi ne';
                    final ok = RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$').hasMatch(v!.trim());
                    return ok ? null : 'Tsarin bai dace ba (misali com.suna.app)';
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _developer,
                  decoration: const InputDecoration(labelText: 'Sunan developer', border: OutlineInputBorder()),
                  validator: _req,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Rukuni (category)', border: OutlineInputBorder()),
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _desc,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Bayanin app', border: OutlineInputBorder()),
                  validator: _req,
                ),
              ]),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _sending ? null : _pick,
              icon: const Icon(Icons.attach_file),
              label: Text(_apkName == null
                  ? 'Zaɓi fayil ɗin APK'
                  : '$_apkName (${(_apkSize / 1048576).toStringAsFixed(1)} MB)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _sending ? null : _pickIcon,
              icon: const Icon(Icons.image_outlined),
              label: Text(_iconName == null ? 'Zaɓi icon (PNG, ba wajibi ba)' : _iconName!),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Tura'),
            ),
            if (_msg != null) ...[
              const SizedBox(height: 16),
              Text(_msg!, style: TextStyle(color: _ok ? cs.primary : cs.error)),
            ],
          ],
        ),
      ),
    );
  }
}
