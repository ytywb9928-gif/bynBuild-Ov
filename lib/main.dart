import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// Flutter 3.50 marks the Material library deprecated in favor of a newer package.
// Keep the stable Flutter Material API for broad compatibility.
import 'package:http/http.dart' as http;

// The stable Flutter Material widgets remain the cross-version compatible API.
// ignore_for_file: deprecated_member_use

void main() => runApp(const AhmedAutoEditor());

class AhmedAutoEditor extends StatelessWidget {
  const AhmedAutoEditor({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AHMED AUTO EDITOR',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF090A0D),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE53935), brightness: Brightness.dark),
      fontFamily: 'Roboto'),
    home: const EditorHome(),
  );
}

class EditorHome extends StatefulWidget {
  const EditorHome({super.key});
  @override State<EditorHome> createState() => _EditorHomeState();
}

class _EditorHomeState extends State<EditorHome> {
  final _text = TextEditingController();
  final _api = TextEditingController(text: 'http://10.0.2.2:8000');
  String _language = 'العربية الفصحى';
  String _voice = 'رجالي عميق';
  String _format = 'عمودي 9:16';
  String _fps = '30 FPS';
  bool _noMusic = true;
  bool _approveSpend = false;
  PlatformFile? _reference;
  bool _busy = false;
  String _status = 'جاهز لإنشاء مشروع جديد';
  String? _jobId;
  String? _error;

  Future<void> _pickReference() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video, withData: true);
    if (result != null && result.files.isNotEmpty) setState(() => _reference = result.files.first);
  }

  Future<void> _createProject() async {
    if (_reference == null) { _notice('أضف فيديو مرجعي أولاً'); return; }
    if (_text.text.trim().isEmpty) { _notice('اكتب النص الذي تريد تحويله إلى فيديو'); return; }
    setState(() { _busy = true; _error = null; _status = 'جاري إرسال المشروع إلى محرك الإنتاج...'; });
    try {
      final uri = Uri.parse('${_api.text.trim().replaceAll(RegExp(r'/$'), '')}/v1/projects');
      final request = http.MultipartRequest('POST', uri)
        ..fields['script'] = _text.text.trim()
        ..fields['language'] = _language
        ..fields['voice_style'] = _voice
        ..fields['format'] = _format
        ..fields['fps'] = _fps
        ..fields['no_music'] = _noMusic.toString()
        ..fields['approve_paid_generation'] = _approveSpend.toString()
        ..files.add(http.MultipartFile.fromBytes('reference_video', _reference!.bytes!,
          filename: _reference!.name));
      final response = await request.send().timeout(const Duration(minutes: 3));
      final body = await response.stream.bytesToString();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('الخادم أعاد ${response.statusCode}: $body');
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      setState(() { _jobId = data['project_id']?.toString(); _status = data['message']?.toString() ?? 'تم إنشاء المشروع'; });
    } catch (e) {
      setState(() { _error = e.toString(); _status = 'تعذر الاتصال بمحرك الإنتاج'; });
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _notice(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  Widget _panel({required Widget child}) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(color: const Color(0xFF15171D), borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: .07))), child: child);
  Widget _label(String s) => Padding(padding: const EdgeInsets.only(bottom: 9), child: Text(s,
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)));
  Widget _dropdown(String value, List<String> options, ValueChanged<String?> onChanged) =>
    DropdownButtonFormField<String>(initialValue: value, isExpanded: true, items: options.map((e) =>
      DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: onChanged,
      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12)));

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    appBar: AppBar(title: const Text('AHMED AUTO EDITOR', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
      centerTitle: true, backgroundColor: const Color(0xFF101116)),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF8E1717), Color(0xFF241216)])),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('من الفكرة إلى فيديو جاهز', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          SizedBox(height: 8), Text('ارفع مرجع المونتاج، اكتب النص، واختر اللهجة. محرك الإنتاج يتولى تحليل الأسلوب وتجهيز المشاهد والصوت والمونتاج.'),
          SizedBox(height: 12), Text('بدون موسيقى • مؤثرات صوتية فقط • MP4', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold))
        ])),
      const SizedBox(height: 16),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('1 — فيديو المونتاج المرجعي'),
        OutlinedButton.icon(onPressed: _busy ? null : _pickReference, icon: const Icon(Icons.video_file),
          label: Text(_reference?.name ?? 'اختيار فيديو من الهاتف'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52))),
        if (_reference != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('تم اختيار: ${_reference!.name}  •  ${(_reference!.size / 1024 / 1024).toStringAsFixed(1)} MB', style: const TextStyle(color: Colors.greenAccent)))
      ])),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('2 — النص الذي سيتحول إلى تعليق صوتي'),
        TextField(controller: _text, minLines: 5, maxLines: 10, textDirection: TextDirection.rtl,
          decoration: const InputDecoration(hintText: 'اكتب النص هنا...', border: OutlineInputBorder(), alignLabelWithHint: true))
      ])),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('3 — إعدادات الصوت والإخراج'),
        const Text('اللغة / اللهجة'), const SizedBox(height: 6),
        _dropdown(_language, ['العربية الفصحى','الجزائرية','المصرية','الخليجية','المغربية','الإنجليزية','الفرنسية'], (v)=>setState(()=>_language=v!)),
        const SizedBox(height: 12), const Text('طابع الصوت'), const SizedBox(height: 6),
        _dropdown(_voice, ['رجالي عميق','رجالي حماسي','رجالي هادئ','نسائي واضح','وثائقي سينمائي'], (v)=>setState(()=>_voice=v!)),
        const SizedBox(height: 12), const Text('صيغة الفيديو'), const SizedBox(height: 6),
        _dropdown(_format, ['عمودي 9:16','أفقي 16:9','مربع 1:1'], (v)=>setState(()=>_format=v!)),
        const SizedBox(height: 12), const Text('معدل الإطارات'), const SizedBox(height: 6),
        _dropdown(_fps, ['30 FPS','60 FPS'], (v)=>setState(()=>_fps=v!)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('منع الموسيقى نهائياً'), subtitle: const Text('السماح بالمؤثرات الصوتية المناسبة فقط'), value: _noMusic, onChanged: (v)=>setState(()=>_noMusic=v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('أوافق على استخدام رصيد مدفوع'), subtitle: const Text('لا يتم تفعيل التوليد المدفوع إلا عند الموافقة'), value: _approveSpend, onChanged: (v)=>setState(()=>_approveSpend=v))
      ])),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('4 — الاتصال بمحرك الإنتاج'),
        TextField(controller: _api, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'عنوان الخادم Backend URL', hintText: 'http://10.0.2.2:8000', border: OutlineInputBorder())),
        const SizedBox(height: 8), const Text('على المحاكي استخدم 10.0.2.2. على الهاتف الحقيقي استخدم عنوان الخادم الذي تستضيفه.', style: TextStyle(color: Colors.white60, fontSize: 12))
      ])),
      FilledButton.icon(onPressed: _busy ? null : _createProject, icon: _busy ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.auto_awesome),
        label: Text(_busy ? 'جاري إنشاء المشروع...' : 'اصنع الفيديو تلقائياً'),
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56), textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
      const SizedBox(height: 14),
      _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('حالة المشروع'), Text(_status),
        if (_jobId != null) SelectableText('معرّف المشروع: $_jobId', style: const TextStyle(color: Colors.greenAccent)),
        if (_error != null) Padding(padding: const EdgeInsets.only(top:8), child: SelectableText(_error!, style: const TextStyle(color: Colors.redAccent)))
      ])),
      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('ملاحظة: التطبيق جاهز لإرسال المشاريع إلى Backend. التوليد الفعلي للصوت والصور والفيديو يحتاج إعداد مفاتيح الخدمات في الخادم، ولا تُحفظ المفاتيح داخل APK.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)))
    ]))));
}
