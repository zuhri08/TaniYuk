import 'package:flutter/material.dart';

/// Kategori pemberitahuan. Pengguna bisa mematikan tiap kategori.
enum NotifKategori { cuaca, harga, komunitas, pengingat }

class NotifikasiItem {
  final String title;
  final String desc;
  final String time;
  final IconData icon;
  final Color color;
  final NotifKategori kategori;
  bool isNew;

  NotifikasiItem({
    required this.title,
    required this.desc,
    required this.time,
    required this.icon,
    required this.color,
    required this.kategori,
    this.isNew = true,
  });
}

/// Sumber tunggal pemberitahuan di dalam aplikasi (dipakai Beranda dan layar
/// Notifikasi). Semuanya hanya tampil di dalam aplikasi: tidak ada pop-up,
/// dering, atau notifikasi sistem yang muncul tiba-tiba.
///
/// Catatan: isi awal di bawah adalah contoh data, bukan data nyata dari server.
class NotifStore extends ChangeNotifier {
  NotifStore._();
  static final NotifStore instance = NotifStore._();

  final List<NotifikasiItem> _items = [
    NotifikasiItem(
      title: 'Peringatan Cuaca',
      desc: 'Prakiraan hujan deras sore ini di wilayahmu. Siapkan drainase lahanmu.',
      time: '10 menit lalu',
      icon: Icons.thunderstorm_outlined,
      color: Colors.blue,
      kategori: NotifKategori.cuaca,
    ),
    NotifikasiItem(
      title: 'Peluang Tanam Baru',
      desc: 'Harga tomat naik 12% di pasar terdekat. Waktu yang bagus untuk panen!',
      time: '2 jam lalu',
      icon: Icons.trending_up_rounded,
      color: Colors.green,
      kategori: NotifKategori.harga,
    ),
    NotifikasiItem(
      title: 'Komentar Baru',
      desc: 'Pak Joko mengomentari postinganmu di Ruang Tani.',
      time: 'Kemarin',
      icon: Icons.chat_bubble_outline_rounded,
      color: Colors.orange,
      kategori: NotifKategori.komunitas,
      isNew: false,
    ),
    NotifikasiItem(
      title: 'Pengingat Catatan',
      desc: 'Jangan lupa catat penyiraman dan pemupukan minggu ini.',
      time: '2 hari lalu',
      icon: Icons.edit_note_rounded,
      color: const Color(0xFF2C5E4A),
      kategori: NotifKategori.pengingat,
      isNew: false,
    ),
  ];

  final Map<NotifKategori, bool> _aktif = {
    for (final k in NotifKategori.values) k: true,
  };

  bool isAktif(NotifKategori k) => _aktif[k] ?? true;

  void setAktif(NotifKategori k, bool value) {
    _aktif[k] = value;
    notifyListeners();
  }

  void addNotification({
    required String title,
    required String desc,
    required NotifKategori kategori,
    IconData icon = Icons.notifications_active_outlined,
    Color color = const Color(0xFF132E25),
  }) {
    _items.insert(
      0,
      NotifikasiItem(
        title: title,
        desc: desc,
        time: 'Baru saja',
        icon: icon,
        color: color,
        kategori: kategori,
        isNew: true,
      ),
    );
    notifyListeners();
  }

  /// Hanya kategori yang diaktifkan pengguna.
  List<NotifikasiItem> get visibleItems =>
      _items.where((e) => isAktif(e.kategori)).toList();

  int get unreadCount => visibleItems.where((e) => e.isNew).length;

  void markRead(NotifikasiItem item) {
    if (!item.isNew) return;
    item.isNew = false;
    notifyListeners();
  }

  void markAllRead() {
    for (final e in _items) {
      e.isNew = false;
    }
    notifyListeners();
  }

  void remove(NotifikasiItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void restore(NotifikasiItem item, int index) {
    final i = index.clamp(0, _items.length).toInt();
    _items.insert(i, item);
    notifyListeners();
  }

  int indexOf(NotifikasiItem item) => _items.indexOf(item);
}
