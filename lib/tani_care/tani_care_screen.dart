import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'identifikasi_tanaman_screen.dart';
import '../services/gemini_tanicare_service.dart';
import '../util/media_picker_service.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class TaniCareScreen extends StatefulWidget {
  const TaniCareScreen({super.key});

  @override
  State<TaniCareScreen> createState() => _TaniCareScreenState();
}

class _TaniCareScreenState extends State<TaniCareScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _chatMessages = [
    {
      'sender': 'ai',
      'text': 'Halo Pak Budi! Saya TaniCare AI, asisten pintar kecerdasan buatan TaniYuk.\n\nAda yang bisa saya bantu hari ini? Anda bisa menanyakan seputar penyakit tanaman, rekomendasi pupuk, cuaca, atau fitur aplikasi TaniYuk.',
      'time': 'Sekarang',
    },
  ];

  bool _isLoading = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({String? customText, Uint8List? imageBytes, String? imageName}) async {
    final text = customText ?? _messageController.text.trim();
    if (text.isEmpty && imageBytes == null) return;

    final userMsgText = imageBytes != null ? '[Foto Tanaman] $text' : text;

    setState(() {
      _chatMessages.add({
        'sender': 'user',
        'text': userMsgText,
        'imageBytes': imageBytes,
        'time': '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
      });
      _isLoading = true;
    });

    if (customText == null) _messageController.clear();
    _scrollToBottom();

    // Call Gemini AI Service
    final aiResponse = await GeminiTaniCareService.askTaniCareAi(
      text,
      base64Image: imageBytes != null ? base64Encode(imageBytes) : null,
    );

    if (mounted) {
      setState(() {
        _chatMessages.add({
          'sender': 'ai',
          'text': aiResponse,
          'time': '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        });
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.delete_outline_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Obrolan?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text('Seluruh riwayat percakapan TaniCare AI saat ini akan dibersihkan.', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _chatMessages.clear();
                _chatMessages.add({
                  'sender': 'ai',
                  'text': 'Obrolan telah dibersihkan. Silakan tanyakan hal lain seputar pertanian atau tanaman Anda.',
                  'time': 'Sekarang',
                });
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Riwayat percakapan berhasil dihapus.')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImageAndDiagnose() async {
    final media = await MediaPickerService.pickImageFromGallery();
    if (media != null && media.bytes != null) {
      _sendMessage(
        customText: 'Tolong analisa foto tanaman ini dan sebutkan diagnosa penyakit atau kondisi perawatannya.',
        imageBytes: media.bytes,
        imageName: media.fileName,
      );
    } else {
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const IdentifikasiTanamanScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(child: _buildMessages()),
            if (_isLoading) const _TypingBubble(),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  HEADER
  // ------------------------------------------------------------

  Widget _glassIcon(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        scale: 0.88,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
          ),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final bool offline = GeminiTaniCareService.lastError != null;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(intensity: 0.9)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 16),
              child: Row(
                children: [
                  GlowPulse(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(23),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.lime, AppColors.mint],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Icon(
                        Icons.smart_toy_rounded,
                        color: AppColors.forest,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TaniCare AI',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Row(
                          children: [
                            PulseDot(
                              color: offline ? AppColors.sun : AppColors.lime,
                              size: 4,
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                offline ? 'Mode offline' : 'Online • Asisten TaniYuk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.mint,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _glassIcon(Icons.camera_alt_outlined, 'Kenali Penyakit Tanaman', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const IdentifikasiTanamanScreen()),
                    );
                  }),
                  const SizedBox(width: 6),
                  _glassIcon(Icons.history_rounded, 'Riwayat Pemindaian', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const IdentifikasiTanamanScreen()),
                    );
                  }),
                  const SizedBox(width: 6),
                  _glassIcon(Icons.delete_outline_rounded, 'Hapus Obrolan', _clearChat),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  //  DAFTAR PESAN
  // ------------------------------------------------------------

  Widget _avatar(bool isUser) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: isUser
              ? const [AppColors.mint, AppColors.lime]
              : const [AppColors.moss, AppColors.forestMid],
        ),
      ),
      child: Icon(
        isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
        color: isUser ? AppColors.forest : AppColors.mint,
        size: 17,
      ),
    );
  }

  Widget _buildMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _chatMessages.length,
      itemBuilder: (context, index) {
        final msg = _chatMessages[index];
        final isUser = msg['sender'] == 'user';
        final Uint8List? imgBytes = msg['imageBytes'];

        return _MessageEntrance(
          isUser: isUser,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isUser) ...[
                      _avatar(false),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                        decoration: BoxDecoration(
                          color: isUser ? null : Colors.white,
                          gradient: isUser
                              ? const LinearGradient(
                                  colors: [AppColors.forestMid, AppColors.moss],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isUser ? 20 : 5),
                            bottomRight: Radius.circular(isUser ? 5 : 20),
                          ),
                          boxShadow: AppShadows.card,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (imgBytes != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  imgBytes,
                                  height: 140,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              msg['text'],
                              style: TextStyle(
                                fontSize: 13.5,
                                color: isUser ? Colors.white : const Color(0xFF1F2937),
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Text(
                                msg['time'] ?? '',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isUser ? Colors.white60 : Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isUser) ...[
                      const SizedBox(width: 8),
                      _avatar(true),
                    ],
                  ],
                ),
                // Pertanyaan contoh di bawah pesan pembuka
                if (index == 0 && _chatMessages.length == 1) ...[
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(left: 38),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Coba pertanyaan ini:',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _inChatChip('Apa saja fitur utama di aplikasi TaniYuk?', 0),
                            _inChatChip('Bagaimana cara mencari toko pupuk di Surabaya?', 1),
                            _inChatChip('Penyebab daun tomat menguning?', 2),
                            _inChatChip('Cara mengatasi patek cabai?', 3),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _inChatChip(String label, int i) {
    return Reveal(
      delay: Duration(milliseconds: 350 + i * 110),
      from: const Offset(0, 0.4),
      child: Pressable(
        onTap: () => _sendMessage(customText: label),
        scale: 0.94,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mint),
            boxShadow: [
              BoxShadow(
                color: AppColors.moss.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.moss),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.forestMid,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  INPUT
  // ------------------------------------------------------------

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: AppShadows.card,
            border: Border.all(color: AppColors.moss.withValues(alpha: 0.10)),
          ),
          child: Row(
            children: [
              Pressable(
                onTap: _pickImageAndDiagnose,
                scale: 0.9,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.mint.withValues(alpha: 0.30),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppColors.moss, size: 21),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _messageController,
                  onSubmitted: (_) => _sendMessage(),
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                  decoration: const InputDecoration(
                    hintText: 'Tanyakan sesuatu pada TaniCare AI...',
                    hintStyle: TextStyle(fontSize: 12.5, color: Colors.grey),
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _messageController,
                builder: (context, value, _) {
                  final bool active = value.text.trim().isNotEmpty;
                  return Pressable(
                    onTap: () => _sendMessage(),
                    scale: 0.88,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: active
                              ? const [AppColors.lime, AppColors.mint]
                              : const [AppColors.forestMid, AppColors.moss],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: AppColors.lime.withValues(alpha: 0.55),
                                  blurRadius: 14,
                                ),
                              ]
                            : <BoxShadow>[],
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        color: active ? AppColors.forest : Colors.white,
                        size: 20,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gelembung pesan masuk dengan efek muncul dari sisi pengirimnya.
class _MessageEntrance extends StatelessWidget {
  final bool isUser;
  final Widget child;

  const _MessageEntrance({required this.isUser, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, v, child) {
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset((isUser ? 24 : -24) * (1 - v), 12 * (1 - v)),
            child: Transform.scale(
              scale: 0.92 + 0.08 * v,
              alignment: isUser ? Alignment.bottomRight : Alignment.bottomLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Tiga titik memantul saat AI sedang menyusun jawaban.
class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < 3; i++) ...[
                        Transform.translate(
                          offset: Offset(0, -6 * _bump(i)),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.moss.withValues(alpha: 0.45 + 0.55 * _bump(i)),
                            ),
                          ),
                        ),
                        if (i != 2) const SizedBox(width: 5),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(width: 12),
              const Text(
                'TaniCare AI sedang berpikir...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _bump(int i) {
    final t = (_c.value - i * 0.15) % 1.0;
    return t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
  }
}
