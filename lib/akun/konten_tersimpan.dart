import 'package:flutter/material.dart';

class KontenTersimpanScreen extends StatelessWidget {
  const KontenTersimpanScreen({super.key});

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
          'Konten Tersimpan',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF89D7B7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bookmark_border_rounded, size: 44, color: Color(0xFF132E25)),
              ),
              const SizedBox(height: 18),
              const Text(
                'Belum Ada Konten Tersimpan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Simpan artikel, tips, atau diskusi menarik dari Ruang Tani untuk dibaca lagi nanti.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
