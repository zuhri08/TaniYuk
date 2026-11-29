import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/gemini_tanicare_service.dart';
import '../util/live_camera_dialog.dart';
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



  void _showMediaPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lampirkan Foto Tanaman',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forestMid,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih sumber foto untuk dianalisis oleh TaniCare AI',
                style: TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        final media = await showModalBottomSheet<PickedMediaResult>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => const LiveCameraDialog(),
                        );
                        if (media != null && media.bytes != null) {
                          _sendMessage(
                            customText: 'Tolong analisa foto tanaman ini dan sebutkan diagnosa penyakit atau cara perawatannya.',
                            imageBytes: media.bytes,
                            imageName: media.fileName,
                          );
                        }
                      },
                      icon: const Icon(Icons.camera_alt_rounded, size: 20),
                      label: const Text('Kamera'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forestMid,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        final media = await MediaPickerService.pickImageFromGallery();
                        if (media != null && media.bytes != null) {
                          _sendMessage(
                            customText: 'Tolong analisa foto tanaman ini dan sebutkan diagnosa penyakit atau cara perawatannya.',
                            imageBytes: media.bytes,
                            imageName: media.fileName,
                          );
                        }
                      },
                      icon: const Icon(Icons.photo_library_rounded, size: 20),
                      label: const Text('Galeri'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.moss,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showHistoryModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        color: AppColors.forestMid,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat Pemindaian Tanaman',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          Text(
                            'Catatan diagnosa & kesehatan tanaman',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.moss,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    _historyCard(
                      title: 'Bercak Daun Alternaria (Tomat)',
                      date: '2 hari lalu',
                      severity: 'Sedang',
                      isHealthy: false,
                      accuracy: '96.4%',
                    ),
                    const SizedBox(height: 12),
                    _historyCard(
                      title: 'Tanaman Kondisi Optimal (Cabai)',
                      date: '7 hari lalu',
                      severity: 'Sehat',
                      isHealthy: true,
                      accuracy: '98.2%',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _historyCard({
    required String title,
    required String date,
    required String severity,
    required bool isHealthy,
    required String accuracy,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isHealthy ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isHealthy ? Icons.eco_rounded : Icons.warning_amber_rounded,
              color: isHealthy ? const Color(0xFF047857) : const Color(0xFFB91C1C),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestMid,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isHealthy ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        severity,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isHealthy ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• Akurasi $accuracy',
                      style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ],
      ),
    );
  }

  void _showInfoModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.80,
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.info_rounded,
                        color: AppColors.forestMid,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tentang TaniCare AI',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          Text(
                            'Asisten Pintar Pertanian Modern',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.moss,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.forestMid, AppColors.moss],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: AppShadows.card,
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.smart_toy_rounded, color: AppColors.lime, size: 36),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TaniCare AI v2.5',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Didukung oleh Google Gemini AI untuk membantu petani Indonesia meningkatkan hasil panen.',
                                  style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Fitur Unggulan TaniCare AI',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forestMid,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _infoFeatureCard(
                      icon: Icons.camera_enhance_rounded,
                      title: 'Diagnosa Penyakit via Foto',
                      desc: 'Unggah foto tanaman atau daun untuk mendeteksi penyakit (seperti patek, bercak daun) dan rekomendasi obat.',
                    ),
                    const SizedBox(height: 12),
                    _infoFeatureCard(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Konsultasi 24 Jam',
                      desc: 'Tanyakan seputar jadwal pemupukan, takaran dosis, pengolahan tanah, dan cuaca BMKG realtime.',
                    ),
                    const SizedBox(height: 12),
                    _infoFeatureCard(
                      icon: Icons.storefront_rounded,
                      title: 'Informasi Toko & Pasar',
                      desc: 'Terhubung dengan 49+ kios pupuk resmi di Jawa Timur serta harga komoditas pasar harian.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoFeatureCard({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.forestMid, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestMid,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4B5563),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
                  _glassIcon(Icons.info_outline_rounded, 'Tentang TaniCare AI', _showInfoModal),
                  const SizedBox(width: 6),
                  _glassIcon(Icons.history_rounded, 'Riwayat Pemindaian', _showHistoryModal),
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
                onTap: _showMediaPickerOptions,
                scale: 0.9,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.mint.withValues(alpha: 0.30),
                  ),
                  child: const Icon(Icons.add_rounded, color: AppColors.moss, size: 24),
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
