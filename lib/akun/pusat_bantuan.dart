import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PusatBantuanScreen extends StatelessWidget {
  const PusatBantuanScreen({super.key});

  void _launchWhatsApp(BuildContext context) async {
    final Uri uri = Uri.parse('https://wa.me/6285856213541?text=Halo%20CS%20TaniYuk,%20saya%20butuh%20bantuan%20terkait%20aplikasi.');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
        );
      }
    } catch (e) {
      debugPrint('WhatsApp launch error: $e');
    }
  }

  void _launchEmail(BuildContext context) async {
    final Uri uri = Uri.parse('mailto:zuhrifalaja@gmail.com?subject=Dukungan%20TaniYuk&body=Halo%20Admin/Developer%20TaniYuk,');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka aplikasi email.')),
        );
      }
    } catch (e) {
      debugPrint('Email launch error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF4E1),
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pusat Bantuan',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pertanyaan Populer',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 14),

            _faqExpansionTile(
              question: 'Bagaimana cara AI mendiagnosis penyakit tanaman?',
              answer: 'AI TaniYuk menganalisis pola visual pada foto daun atau bagian tanaman yang bermasalah dan mencocokkannya dengan ribuan data penyakit pertanian.',
            ),
            _faqExpansionTile(
              question: 'Apakah data cuaca diperbarui secara realtime?',
              answer: 'Ya, TaniYuk terhubung dengan stasiun meteorologi lokal untuk memberikan estimasi dan peringatan cuaca yang akurat.',
            ),
            _faqExpansionTile(
              question: 'Bagaimana cara menambahkan transaksi di Uang Tani?',
              answer: 'Buka menu Uang Tani di Beranda atau Akun, lalu tekan tombol "Catat Transaksi" di bagian bawah layar.',
            ),
            const SizedBox(height: 24),

            const Text(
              'Hubungi Kami',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 14),

            _contactTile(
              icon: Icons.chat,
              title: 'Layanan WhatsApp CS TaniYuk',
              subtitle: '+62 858-5621-3541 (Respon cepat)',
              onTap: () => _launchWhatsApp(context),
            ),
            const SizedBox(height: 10),
            _contactTile(
              icon: Icons.email_outlined,
              title: 'Email Dukungan Admin',
              subtitle: 'zuhrifalaja@gmail.com',
              onTap: () => _launchEmail(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _faqExpansionTile({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              answer,
              style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Color(0xFF89D7B7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF132E25), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}
