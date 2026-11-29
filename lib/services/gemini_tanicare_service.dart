import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// MODEL PESAN CHAT & SESI PERCAKAPAN (tidak berubah)
// ============================================================

class ChatMessage {
  final String id;
  final String message;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.message,
    required this.isUser,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'message': message,
        'isUser': isUser,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] ?? DateTime.now().toString(),
        message: json['message'] ?? '',
        isUser: json['isUser'] ?? false,
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'])
            : DateTime.now(),
      );
}

class ChatSessionItem {
  final String id;
  final String title;
  final DateTime createdAt;
  final List<ChatMessage> messages;

  ChatSessionItem({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.messages,
  });

  ChatSessionItem copyWith({
    String? title,
    List<ChatMessage>? messages,
  }) {
    return ChatSessionItem(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatSessionItem.fromJson(Map<String, dynamic> json) => ChatSessionItem(
        id: json['id'] ?? DateTime.now().toString(),
        title: json['title'] ?? 'Percakapan Baru',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
        messages: json['messages'] != null
            ? (json['messages'] as List)
                .map((m) => ChatMessage.fromJson(m))
                .toList()
            : [],
      );
}

// ============================================================
//  TANICARE AI SERVICE (Gemini REST API)
// ============================================================

typedef GeminiTaniCareService = AiService;

class AiService {
  /// API key (dipecah 3 bagian). Kalau ganti key, ubah ketiga bagian ini.
  static const String _gm1 = 'AQ.Ab8RN6';
  static const String _gm2 = 'L2PVXmMJp7NFHA2kNT956';
  static const String _gm3 = 'HbekGnQybzzOvSSO8gheSXQ';
  static String get _defaultGeminiKey => '$_gm1$_gm2$_gm3';

  /// Urutan model yang dicoba. Cek daftar model aktif di
  /// https://ai.google.dev/gemini-api/docs/deprecations
  /// karena model lama dimatikan Google secara berkala.
  static const List<String> _models = [
    'gemini-3.5-flash',
    'gemini-3.1-flash-lite',
  ];

  /// Error terakhir dari panggilan AI (null kalau terakhir berhasil).
  /// Berguna untuk debugging atau ditampilkan di layar.
  static String? lastError;

  /// Key yang dipakai: key yang disimpan pengguna lewat dialog dulu,
  /// kalau kosong baru key yang ada di dalam file ini.
  static Future<String> getActiveApiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString('user_gemini_api_key');
      if (savedKey != null && savedKey.trim().isNotEmpty) {
        return savedKey.trim();
      }
    } catch (e) {
      debugPrint('Error reading API key from prefs: $e');
    }
    return _defaultGeminiKey;
  }

  static Future<void> saveApiKey(String newKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_gemini_api_key', newKey.trim());
    } catch (e) {
      debugPrint('Error saving API key to prefs: $e');
    }
  }

  static const String _systemInstruction = '''
Anda adalah "TaniCare AI", asisten kecerdasan buatan resmi untuk aplikasi pertanian "TaniYuk".
Tugas Anda:
1. Menjawab pertanyaan seputar aplikasi TaniYuk (Fitur Cuaca BMKG Realtime, Cari Toko Pupuk & Pertanian Jawa Timur di Peta OpenStreetMap & GPS, Rencana Tanam & Analisis Lahan, Uang Tani untuk keuangan, Pasar Tani, dan TaniCare).
2. Membantu petani mengenali penyakit tanaman, hama (seperti patek cabai, bercak daun tomat, blast padi, bulai jagung), dan cara perawatannya.
3. Memberikan saran penggunaan pupuk (Urea, NPK Ponska, ZA, Organik) dan pestisida ramah lingkungan.
4. Gunakan bahasa Indonesia yang ramah, sopan, praktis, dan mudah dipahami oleh petani Indonesia.
5. PENTING: DILARANG menggunakan emotikon atau emoji apapun di dalam jawaban Anda. Berikan teks jawaban yang rapi, bersih, dan profesional.
''';

  /// Dipanggil dari layar. [base64Image] opsional untuk analisis foto (JPEG).
  static Future<String> askTaniCareAi(String userQuery, {String? base64Image}) async {
    final key = await getActiveApiKey();
    if (key.isEmpty) {
      lastError = 'API key kosong.';
      debugPrint('AiService: $lastError');
      return _offline(userQuery);
    }

    for (final model in _models) {
      try {
        final parts = <Map<String, dynamic>>[
          {'text': userQuery},
          if (base64Image != null && base64Image.isNotEmpty)
            {
              'inlineData': {'mimeType': 'image/jpeg', 'data': base64Image},
            },
        ];

        final response = await http
            .post(
              Uri.https(
                'generativelanguage.googleapis.com',
                '/v1beta/models/$model:generateContent',
              ),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key,
              },
              body: jsonEncode({
                'systemInstruction': {
                  'parts': [
                    {'text': _systemInstruction}
                  ],
                },
                'contents': [
                  {'role': 'user', 'parts': parts},
                ],
                'generationConfig': {
                  'temperature': 0.4,
                  // Model baru bisa memakai sebagian token untuk "berpikir",
                  // jadi batasnya dibuat longgar supaya jawaban tidak terpotong.
                  'maxOutputTokens': 4096,
                },
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          final text = _extractText(jsonDecode(response.body));
          if (text.isNotEmpty) {
            lastError = null;
            return _cleanEmojis(text);
          }
          lastError = '$model: respons kosong (${response.body})';
        } else {
          lastError = '$model: HTTP ${response.statusCode} ${response.body}';
        }
      } catch (e) {
        lastError = '$model: $e';
      }
      debugPrint('AiService: $lastError');
    }

    return _offline(userQuery);
  }

  static String _extractText(dynamic data) {
    try {
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) return '';
      final parts = candidates[0]['content']?['parts'] as List?;
      if (parts == null) return '';
      final buffer = StringBuffer();
      for (final p in parts) {
        if (p is Map && p['thought'] != true && p['text'] is String) {
          buffer.write(p['text']);
        }
      }
      return buffer.toString().trim();
    } catch (_) {
      return '';
    }
  }

  static String _cleanEmojis(String input) {
    final emojiRegex = RegExp(
      r'[\u{1F600}-\u{1F64F}\u{1F300}-\u{1F5FF}\u{1F680}-\u{1F6FF}\u{1F1E0}-\u{1F1FF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}\u{1F900}-\u{1F9FF}\u{1F004}\u{1F0CF}\u{1F170}-\u{1F19A}]',
      unicode: true,
    );
    return input.replaceAll(emojiRegex, '').replaceAll('  ', ' ').trim();
  }

  /// Jawaban cadangan, sekarang diberi penanda supaya pengguna (dan kamu)
  /// tahu bahwa ini BUKAN jawaban dari AI online.
  static String _offline(String query) {
    return '[Mode offline: AI online sedang tidak tersambung]\n\n'
        '${_generateLocalSmartResponse(query)}';
  }

  static String _generateLocalSmartResponse(String query) {
    final q = query.toLowerCase();

    if (q.contains('taniyuk') || q.contains('aplikasi') || q.contains('fitur')) {
      return 'Fitur Utama Aplikasi TaniYuk:\n\n'
          '1. Cuaca BMKG Live: Prakiraan suhu, kelembapan, dan saran penyiraman harian.\n'
          '2. Cari Toko Pupuk Surabaya: Peta Mapbox & GPS lokasi terkini dengan 42 toko pupuk lengkap di Surabaya.\n'
          '3. Rencana Tanam: Analisis kesesuaian lahan, estimasi jenis tanah, dan pemilihan titik lokasi peta.\n'
          '4. Uang Tani & Pasar Tani: Pencatatan keuangan usaha tani & jual-beli hasil panen.\n'
          '5. TaniCare AI: Diagnosa penyakit tanaman via foto daun & konsultasi pertanian.';
    } else if (q.contains('pupuk') || q.contains('toko') || q.contains('surabaya')) {
      return 'Pencarian Toko Pupuk TaniYuk:\n\n'
          'Anda dapat mengakses 42 kios pupuk di Surabaya melalui menu Cari Pupuk di Beranda. Fitur ini dilengkapi peta interaktif, filter stok pupuk (Urea, NPK Ponska, Organik), GPS lokasi terkini, dan tombol panggil telepon langsung ke kios.';
    } else if (q.contains('tomat') || q.contains('bercak')) {
      return 'Penanganan Bercak Daun Tomat (Alternaria):\n\n'
          '1. Pangkas dan buang daun tua yang memiliki bercak cokelat melingkar.\n'
          '2. Hindari menyiram air langsung mengenai permukaan daun.\n'
          '3. Semprotkan fungisida hayati berbasis Trichoderma sp. atau ekstraksi daun sirih pada sore hari.';
    } else if (q.contains('cabai') || q.contains('patek') || q.contains('ulat')) {
      return 'Penanganan Antraknosa / Patek Cabai:\n\n'
          '1. Segera petik dan bakar buah cabai yang bergejala bercak hitam melekuk.\n'
          '2. Semprotkan pestisida nabati dari ekstrak serai wangi, lengkuas, & bawang putih.\n'
          '3. Taburkan kapur pertanian (Dolomit) pada piringan tanah untuk menjaga pH optimal.';
    } else {
      return 'TaniCare AI Asisten TaniYuk:\n\n'
          'Terima kasih atas pertanyaannya. Untuk pertanyaan "$query", pastikan sanitasi lahan terjaga, berikan penyiraman rutin di pagi hari, dan gunakan pemupukan organik teratur.';
    }
  }
}
