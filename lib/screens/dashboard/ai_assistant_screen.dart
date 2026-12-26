import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/denoise_studio_widgets.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, dynamic>> _localMessages = [];
  bool _sending = false;

  static const List<String> _suggestions = [
    'Explain MSE',
    'Explain SSIM',
    'Why is reconstructed PSNR higher than noisy PSNR?',
    'Compare dcae_v1 vs dcae_v2 on my runs',
  ];

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<String> _buildFirebaseContext(String uid) async {
    final jobsSnap = await FirebaseFirestore.instance
        .collection('processing_jobs')
        .where('userId', isEqualTo: uid)
        .limit(10)
        .get();

    final expSnap = await FirebaseFirestore.instance
        .collection('experiments')
        .where('userId', isEqualTo: uid)
        .limit(10)
        .get();

    final jobLines = jobsSnap.docs.map((d) {
      final data = d.data();
      final m = data['metrics'] as Map<String, dynamic>?;
      return '- Job ${data['fileName'] ?? d.id}: model=${data['modelVersion']}, '
          'noise=${data['noiseType']} (${data['noiseLevel']}), status=${data['status']}, '
          'psnr=${m?['psnr']}, ssim=${m?['ssim']}, mse=${m?['mse']}, time=${data['processingTime']}s';
    }).join('\n');

    final expLines = expSnap.docs.map((d) {
      final data = d.data();
      return '- Exp ${data['name'] ?? d.id}: model=${data['modelVersion']}, '
          'latent=${data['latentDim']}, noise=${data['noiseType']} (${data['noiseIntensityLabel']}), '
          'status=${data['status']}, avgPsnr=${data['avgPsnr']}, avgSsim=${data['avgSsim']}, '
          'avgMse=${data['avgMse']}, summary=${data['summary'] ?? ''}';
    }).join('\n');

    return 'Recent Jobs:\n${jobLines.isEmpty ? 'None' : jobLines}\n\n'
        'Recent Experiments:\n${expLines.isEmpty ? 'None' : expLines}';
  }

  Future<String> _askBackendWithContext({
    required String question,
    required String contextText,
    required List<Map<String, dynamic>> history,
  }) async {
    final uri = Uri.parse('${DenoiseApiService.baseUrl}/chat');
    final resp = await http
        .post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'question': question,
        'context': contextText,
        'history': history,
        'mode': 'assistant',
      }),
    )
        .timeout(const Duration(seconds: 30));

    if (resp.statusCode >= 400) {
      throw Exception('Assistant endpoint returned ${resp.statusCode}: ${resp.body}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final reply = (data['reply'] ?? data['answer'] ?? data['response'] ?? '').toString().trim();
    if (reply.isEmpty) {
      throw Exception('Empty reply from /chat');
    }
    return reply;
  }

  Future<void> _scrollToBottom() async {
    if (!mounted || !_scrollCtrl.hasClients) return;
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted || !_scrollCtrl.hasClients) return;
    _scrollCtrl.animateTo(
      _scrollCtrl.position.maxScrollExtent + 180,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendMessage([String? preset]) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final text = (preset ?? _msgCtrl.text).trim();
    if (uid == null || text.isEmpty || _sending) return;

    if (preset == null) _msgCtrl.clear();
    final clientId = '${DateTime.now().microsecondsSinceEpoch}';
    final userMsg = <String, dynamic>{
      'clientId': clientId,
      'userId': uid,
      'role': 'user',
      'text': text,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
    };

    final recentHistory = _localMessages
        .skip(_localMessages.length > 6 ? _localMessages.length - 6 : 0)
        .map((m) => {
      'role': (m['role'] ?? 'user').toString(),
      'text': (m['text'] ?? '').toString(),
    })
        .toList();

    setState(() {
      _sending = true;
      _localMessages.add(userMsg);
    });

    final chatsRef = FirebaseFirestore.instance.collection('ai_chats');

    try {
      String contextText = '';
      try {
        contextText = await _buildFirebaseContext(uid);
      } catch (_) {
        contextText = 'Recent Jobs:\nUnavailable\n\nRecent Experiments:\nUnavailable';
      }

      String reply;
      try {
        reply = await _askBackendWithContext(
          question: text,
          contextText: contextText,
          history: recentHistory,
        );
      } catch (e) {
        reply = 'Assistant error: $e';
      }

      final assistantMsg = <String, dynamic>{
        'clientId': '${clientId}_reply',
        'userId': uid,
        'role': 'assistant',
        'text': reply,
        'createdAtMs': DateTime.now().millisecondsSinceEpoch + 1,
      };

      if (mounted) {
        setState(() => _localMessages.add(assistantMsg));
      }

      try {
        await chatsRef.add({
          'clientId': userMsg['clientId'],
          'userId': uid,
          'role': 'user',
          'text': text,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await chatsRef.add({
          'clientId': assistantMsg['clientId'],
          'userId': uid,
          'role': 'assistant',
          'text': reply,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Chat shown locally; Firestore save failed: $e')),
          );
        }
      }

      await _scrollToBottom();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  List<Map<String, dynamic>> _mergeMessages(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
  final merged = <Map<String, dynamic>>[];
  final seenClientIds = <String>{};

  for (final doc in docs) {
  final data = doc.data();
  final clientId = data['clientId'] as String?;
  if (clientId != null) seenClientIds.add(clientId);

  final ts = data['createdAt'];
  final ms = ts is Timestamp
  ? ts.millisecondsSinceEpoch
      : (data['createdAtMs'] as int?) ?? 0;

  merged.add({
  'role': data['role'],
  'text': data['text'],
  'createdAtMs': ms,
  });
  }

  for (final local in _localMessages) {
  final clientId = local['clientId'] as String?;
  if (clientId != null && seenClientIds.contains(clientId)) continue;
  merged.add(local);
  }

  merged.sort(
  (a, b) => ((a['createdAtMs'] as int?) ?? 0)
      .compareTo((b['createdAtMs'] as int?) ?? 0),
  );
  return merged;
  }

  @override
  Widget build(BuildContext context) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
  return const Scaffold(body: Center(child: Text('Sign in to use AI Assistant.')));
  }

  return Scaffold(
  appBar: AppBar(
  title: const Text('RePixel AI Assistant'),
  backgroundColor: RePixelTheme.darkTaupe,
  foregroundColor: Colors.white,
  ),
  body: Container(
  color: RePixelTheme.dashboardBodyTint,
  child: Column(
  children: [
  Expanded(
  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: FirebaseFirestore.instance
      .collection('ai_chats')
      .where('userId', isEqualTo: uid)
      .snapshots(),
  builder: (context, snap) {
  final messages = _mergeMessages(snap.data?.docs ?? const []);

  if (messages.isEmpty) {
  return const Center(
  child: Padding(
  padding: EdgeInsets.all(24),
  child: Text(
  'Hello! Ask about PSNR, SSIM, MSE, autoencoder layers, or your saved Firestore experiments.',
  textAlign: TextAlign.center,
  ),
  ),
  );
  }

  return ListView.builder(
  controller: _scrollCtrl,
  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
  itemCount: messages.length,
  itemBuilder: (_, i) {
  final d = messages[i];
  final isUser = d['role'] == 'user';
  final text = (d['text'] as String?) ?? '';

  if (isUser) {
  return Align(
  alignment: Alignment.centerRight,
  child: Container(
  constraints: BoxConstraints(
  maxWidth: MediaQuery.of(context).size.width * 0.8,
  ),
  margin: const EdgeInsets.only(bottom: 10),
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
  color: RePixelTheme.darkTaupe,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: RePixelTheme.subtleBorder),
  ),
  child: Text(
  text,
  style: const TextStyle(color: Colors.white, height: 1.4),
  ),
  ),
  );
  }

  return Align(
  alignment: Alignment.centerLeft,
  child: ConstrainedBox(
  constraints: BoxConstraints(
  maxWidth: MediaQuery.of(context).size.width * 0.92,
  ),
  child: _AssistantFormattedBubble(rawText: text),
  ),
  );
  },
  );
  },
  ),
  ),
  SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  child: Row(
  children: _suggestions.map((s) {
  return Padding(
  padding: const EdgeInsets.only(right: 8),
  child: ActionChip(
  label: Text(s, style: const TextStyle(fontSize: 12)),
  onPressed: _sending ? null : () => _sendMessage(s),
  ),
  );
  }).toList(),
  ),
  ),
  DenoiseStudioCard(
  margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  child: Row(
  children: [
  Expanded(
  child: TextField(
  controller: _msgCtrl,
  textInputAction: TextInputAction.send,
  onSubmitted: (_) => _sendMessage(),
  decoration: const InputDecoration(
  hintText: 'Ask about your runs or metrics...',
  border: InputBorder.none,
  ),
  ),
  ),
  IconButton(
  onPressed: _sending ? null : () => _sendMessage(),
  icon: _sending
  ? const SizedBox(
  width: 18,
  height: 18,
  child: CircularProgressIndicator(strokeWidth: 2),
  )
      : const Icon(Icons.send_rounded, color: RePixelTheme.darkTaupe),
  ),
  ],
  ),
  ),
  ],
  ),
  ),
  );
  }
}

class _AssistantFormattedBubble extends StatefulWidget {
  final String rawText;
  const _AssistantFormattedBubble({required this.rawText});

  @override
  State<_AssistantFormattedBubble> createState() => _AssistantFormattedBubbleState();
}

class _AssistantFormattedBubbleState extends State<_AssistantFormattedBubble> {
  bool _showRaw = false;

  String _clean(String s) => s
      .replaceAll(RegExp(r'\*\*|__'), '')
      .replaceAll('`', '')
      .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
      .trim();

  List<List<String>> _parseMarkdownTable(List<String> lines) {
    final rows = <List<String>>[];
    for (final line in lines) {
      final t = line.trim();
      if (!t.startsWith('|') || !t.endsWith('|')) continue;
      final cells = t
          .substring(1, t.length - 1)
          .split('|')
          .map((c) => _clean(c))
          .toList();
      if (cells.every((c) => RegExp(r'^:?-+:?$').hasMatch(c))) continue;
      rows.add(cells);
    }
    return rows;
  }

  List<_ChatSection> _parseSections(String raw) {
    final lines = raw.split('\n').map((l) => l.trimRight()).toList();
    final sections = <_ChatSection>[];

    String? currentTitle;
    final paragraphs = <String>[];
    final tableBuffer = <String>[];

    void flushTable() {
      if (tableBuffer.isEmpty) return;
      final parsed = _parseMarkdownTable(tableBuffer);
      if (parsed.isNotEmpty) {
        sections.add(_ChatSection(title: 'Breakdown', rows: parsed));
      }
      tableBuffer.clear();
    }

    void flushBlock() {
      if (paragraphs.isEmpty && currentTitle == null) return;
      sections.add(_ChatSection(title: currentTitle, bullets: List.from(paragraphs)));
      paragraphs.clear();
      currentTitle = null;
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        flushTable();
        continue;
      }
      if (trimmed.startsWith('|')) {
        flushBlock();
        tableBuffer.add(trimmed);
        continue;
      }
      flushTable();

      final cleaned = _clean(trimmed);
      final headerMatch =
      RegExp(r'^([A-Za-z][A-Za-z0-9 /()-]{1,40}):\s*(.*)$').firstMatch(cleaned);
      if (headerMatch != null && cleaned.length < 85 && !cleaned.startsWith('http')) {
        flushBlock();
        currentTitle = headerMatch.group(1)!.trim();
        final rest = headerMatch.group(2)!.trim();
        if (rest.isNotEmpty) paragraphs.add(rest);
      } else {
        paragraphs.add(cleaned.replaceFirst(RegExp(r'^[-*•]\s*'), '').trim());
      }
    }

    flushTable();
    flushBlock();
    return sections.isEmpty ? [_ChatSection(bullets: [_clean(raw)])] : sections;
  }

  List<InlineSpan> _buildRichSpans(String line) {
    final match = RegExp(r'^([A-Za-z0-9_ -]{2,24}:)\s*(.+)$').firstMatch(line);
    if (match == null) return [TextSpan(text: line)];
    return [
      TextSpan(
        text: '${match.group(1)} ',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: RePixelTheme.charcoalBackground,
        ),
      ),
      TextSpan(text: match.group(2)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sections = _parseSections(widget.rawText);

    return DenoiseStudioCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 17, color: RePixelTheme.darkTaupe),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'AI Assistant',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _showRaw = !_showRaw),
                child: Text(_showRaw ? 'Formatted' : 'Raw', style: const TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_showRaw)
            SelectableText(widget.rawText, style: const TextStyle(fontSize: 12.5, height: 1.45))
          else
            ...sections.map(
                  (sec) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RePixelTheme.subtleBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sec.title != null) ...[
                      Text(
                        sec.title!,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: RePixelTheme.charcoalBackground,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (sec.rows != null && sec.rows!.isNotEmpty)
                      ...sec.rows!.skip(1).map(
                            (r) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: RePixelTheme.dashboardBodyTint.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: RePixelTheme.subtleBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.isNotEmpty ? r[0] : ''}  •  ${r.length > 1 ? r[1] : ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              if (r.length > 2) ...[
                                const SizedBox(height: 2),
                                Text(
                                  r[2],
                                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ...sec.bullets.map(
                          (line) => Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Icon(Icons.circle, size: 5.5, color: RePixelTheme.darkTaupe),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    height: 1.4,
                                    fontSize: 12.5,
                                    color: Colors.black87,
                                  ),
                                  children: _buildRichSpans(line),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatSection {
  final String? title;
  final List<String> bullets;
  final List<List<String>>? rows;
  _ChatSection({this.title, this.bullets = const [], this.rows});
}