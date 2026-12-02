import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/app_store.dart';

class KeamananAkunScreen extends StatefulWidget {
  const KeamananAkunScreen({super.key});

  @override
  State<KeamananAkunScreen> createState() => _KeamananAkunScreenState();
}

class _KeamananAkunScreenState extends State<KeamananAkunScreen> {
  bool _biometricEnabled = true;
  bool _twoFactorEnabled = false;

  void _showChangePasswordDialog(BuildContext context) {
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: const [
                  Icon(Icons.lock_reset_rounded, color: Color(0xFF132E25)),
                  SizedBox(width: 8),
                  Text('Ubah Kata Sandi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kata Sandi Baru', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: newPasswordController,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        hintText: 'Minimal 6 karakter',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        suffixIcon: IconButton(
                          icon: Icon(obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Konfirmasi Kata Sandi Baru', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        hintText: 'Ulangi kata sandi baru',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final newPass = newPasswordController.text;
                          final confirmPass = confirmPasswordController.text;

                          if (newPass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Kata sandi baru minimal 6 karakter.')),
                            );
                            return;
                          }

                          if (newPass != confirmPass) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Konfirmasi kata sandi tidak cocok.')),
                            );
                            return;
                          }

                          setDialogState(() => isLoading = true);

                          try {
                            final user = FirebaseService.currentUser;
                            if (user != null) {
                              await user.updatePassword(newPass);
                            }

                            if (!context.mounted) return;
                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✨ Kata sandi berhasil diperbarui!'),
                                backgroundColor: Color(0xFF132E25),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => isLoading = false);
                            if (!context.mounted) return;

                            final userEmail = FirebaseService.currentUser?.email ?? AppStore.instance.profile.email;
                            if (userEmail.isNotEmpty) {
                              try {
                                await FirebaseService.auth.sendPasswordResetEmail(email: userEmail);
                                if (!context.mounted) return;
                                Navigator.pop(dialogContext);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('📧 Email pemulihan kata sandi telah dikirim ke $userEmail.'),
                                    backgroundColor: const Color(0xFF132E25),
                                  ),
                                );
                                return;
                              } catch (_) {}
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Pemberitahuan: $e')),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF132E25),
                    foregroundColor: Colors.white,
                  ),
                  child: isLoading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Simpan Sandi', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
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
          'Keamanan Akun',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline, color: Color(0xFF132E25)),
                  title: const Text('Ubah Kata Sandi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                  onTap: () => _showChangePasswordDialog(context),
                ),
                Divider(height: 1, color: Colors.grey.shade200),
                SwitchListTile(
                  value: _biometricEnabled,
                  activeTrackColor: const Color(0xFF132E25),
                  secondary: const Icon(Icons.fingerprint, color: Color(0xFF132E25)),
                  title: const Text('Masuk dengan Sidik Jari / Face ID', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onChanged: (val) {
                    setState(() {
                      _biometricEnabled = val;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(_biometricEnabled ? 'Biometrik diaktifkan.' : 'Biometrik dinonaktifkan.')),
                    );
                  },
                ),
                Divider(height: 1, color: Colors.grey.shade200),
                SwitchListTile(
                  value: _twoFactorEnabled,
                  activeTrackColor: const Color(0xFF132E25),
                  secondary: const Icon(Icons.phonelink_lock, color: Color(0xFF132E25)),
                  title: const Text('Verifikasi 2 Langkah (2FA)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onChanged: (val) {
                    setState(() {
                      _twoFactorEnabled = val;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(_twoFactorEnabled ? '2FA diaktifkan.' : '2FA dinonaktifkan.')),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
