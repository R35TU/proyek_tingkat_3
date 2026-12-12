import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/services/auth_service.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

import 'login_screen.dart';
import 'panduan_faq_screen.dart';

/// Akun pengguna tersimpan di Firestore collection `users` (doc id = uid Auth).
/// Password TIDAK tersimpan di Firestore — dikelola Firebase Auth.
class UserAccount {
  final String id; // uid Firebase Auth
  String username;
  String namaLengkap;
  String email;
  String role; // 'Konsultan', 'Kontraktor', 'Dinas', 'Admin'
  String instansi; // Nama CV/PT/Dinas
  bool isActive;

  UserAccount({
    required this.id,
    required this.username,
    required this.namaLengkap,
    required this.email,
    required this.role,
    required this.instansi,
    this.isActive = true,
  });

  // Getter dan setter name untuk backward compatibility
  String get name => namaLengkap;
  set name(String val) => namaLengkap = val;

  factory UserAccount.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    final role = (d['role'] ?? 'Konsultan').toString();
    final instansi = role.toLowerCase() == 'konsultan'
        ? 'CV. Tata Saka Consultant'
        : (d['companyOrAgency'] ?? '-').toString();
    final email = (d['email'] ?? '-').toString();
    final fallbackUsername = email.contains('@') ? email.split('@').first : (email != '-' ? email : doc.id);
    final username = (d['username'] ?? fallbackUsername).toString().trim();
    final namaLengkap = (d['namaLengkap'] ?? d['full_name'] ?? d['name'] ?? username).toString().trim();
    return UserAccount(
      id: doc.id,
      username: username,
      namaLengkap: namaLengkap,
      email: email,
      role: role,
      instansi: instansi,
      isActive: d['isActive'] ?? true,
    );
  }
}

class AdminPage extends StatefulWidget {
  final bool bypassAuthCheck;
  const AdminPage({super.key, this.bypassAuthCheck = false});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  String _selectedRoleFilter = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Daftar akun langsung dari Firestore `users` (real-time).
  final List<UserAccount> _accounts = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSub;
  bool _loadingAccounts = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.bypassAuthCheck) return;
      try {
        final userProf = Provider.of<UserProfileProvider>(context, listen: false);
        if (!userProf.isInitialized) return;
        if (!userProf.isAuthenticated) {
          Router.neglect(context, () => context.go('/login'));
          return;
        }
        if (userProf.role.toLowerCase() != 'admin') {
          Router.neglect(context, () => context.go('/dashboard'));
        }
      } catch (_) {}
    });
    try {
      _usersSub = FirebaseFirestore.instance
          .collection('users')
          .orderBy('createdAt')
          .snapshots()
          .listen((snap) {
        if (!mounted) return;
        setState(() {
          _accounts
            ..clear()
            ..addAll(snap.docs.map(UserAccount.fromDoc));
          _loadingAccounts = false;
        });
      }, onError: (_) {
        if (mounted) setState(() => _loadingAccounts = false);
      });
    } catch (_) {
      // Firestore tidak tersedia (mis. lingkungan test) → daftar kosong.
      _loadingAccounts = false;
    }
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<UserAccount> get _filteredAccounts {
    return _accounts.where((acc) {
      final matchesRole =
          _selectedRoleFilter == 'Semua' || acc.role == _selectedRoleFilter;
      final matchesSearch =
          acc.namaLengkap.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          acc.username.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          acc.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          acc.instansi.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesRole && matchesSearch;
    }).toList();
  }

  int _countByRole(String role) =>
      _accounts.where((acc) => acc.role == role).length;

  Color _getRoleColor(BuildContext context, String role) {
    final semantic = context.semantic;
    switch (role) {
      case 'Konsultan':
        return semantic.accent;
      case 'Kontraktor':
        return semantic.warning;
      case 'Dinas':
        return semantic.success;
      default:
        return semantic.textSecondary;
    }
  }

  Color _getRoleContainerColor(BuildContext context, String role) {
    final semantic = context.semantic;
    switch (role) {
      case 'Konsultan':
        return semantic.accentContainer;
      case 'Kontraktor':
        return semantic.warningContainer;
      case 'Dinas':
        return semantic.successContainer;
      default:
        return semantic.surfaceVariant;
    }
  }

  void _showAccountFormDialog({UserAccount? existingAccount}) {
    final isEdit = existingAccount != null;
    final usernameCtrl = TextEditingController(text: existingAccount?.username ?? '');
    final nameCtrl = TextEditingController(text: existingAccount?.namaLengkap ?? '');
    final emailCtrl = TextEditingController(text: existingAccount?.email ?? '');
    final passCtrl = TextEditingController();
    String selectedRole = existingAccount?.role ?? 'Konsultan';
    final instansiCtrl = TextEditingController(
      text: selectedRole == 'Konsultan'
          ? 'CV. Tata Saka Consultant'
          : (existingAccount?.instansi ?? ''),
    );
    bool isActive = existingAccount?.isActive ?? true;
    bool isSaving = false;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colorScheme = context.colorScheme;
            final semantic = context.semantic;
            return AlertDialog(
              backgroundColor: colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outline),
              ),
              title: Text(
                isEdit ? 'Edit Akun Pengguna' : 'Tambah Akun Baru',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              content: SizedBox(
                width: MediaQuery.sizeOf(context).width < 500
                    ? MediaQuery.sizeOf(context).width - 64
                    : 450,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          value: selectedRole,
                          decoration: const InputDecoration(
                            labelText: 'Role / Peran Akun',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          items: ['Konsultan', 'Kontraktor', 'Dinas']
                              .map(
                                (role) => DropdownMenuItem(
                                  value: role,
                                  child: Text(role),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                selectedRole = val;
                                if (selectedRole == 'Konsultan') {
                                  instansiCtrl.text = 'CV. Tata Saka Consultant';
                                } else if (instansiCtrl.text == 'CV. Tata Saka Consultant') {
                                  instansiCtrl.clear();
                                }
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        // ─── FIELD USERNAME (IDENTITAS LOGIN) ───
                        TextFormField(
                          controller: usernameCtrl,
                          enabled: !isEdit,
                          decoration: InputDecoration(
                            labelText: isEdit
                                ? 'Username (Identitas Login)'
                                : 'Username (Identitas Login)',
                            hintText: 'Contoh: kontraktor_andi',
                            helperText: isEdit
                                ? 'Username tidak dapat diubah setelah dibuat'
                                : null,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.alternate_email),
                            filled: isEdit,
                            fillColor: isEdit ? semantic.surfaceVariant : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Username wajib diisi';
                            }
                            final clean = v.trim();
                            if (clean.length < 3) {
                              return 'Username minimal 3 karakter';
                            }
                            if (clean.contains(' ')) {
                              return 'Username tidak boleh mengandung spasi';
                            }
                            if (clean.contains('@')) {
                              return 'Username tidak boleh mengandung karakter @';
                            }
                            if (!RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(clean)) {
                              return 'Username hanya boleh huruf, angka, titik, atau underscore';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        // ─── FIELD NAMA LENGKAP (IDENTITAS PERSONAL / PROFIL) ───
                        TextFormField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap & Gelar',
                            hintText: 'Contoh: Budi Santoso, S.T.',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Nama lengkap wajib diisi'
                              : null,
                        ),
                        // Field instansi/perusahaan hanya muncul untuk Kontraktor dan Dinas.
                        // Khusus Konsultan, identitas perusahaan ditetapkan secara otomatis sebagai CV. Tata Saka Consultant.
                        if (selectedRole != 'Konsultan') ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: instansiCtrl,
                            decoration: InputDecoration(
                              labelText: selectedRole == 'Dinas'
                                  ? 'Nama Dinas / Instansi Terkait'
                                  : 'Nama Perusahaan Kontraktor (CV/PT)',
                              border: const OutlineInputBorder(),
                              prefixIcon: const Icon(Icons.business_outlined),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Instansi / Perusahaan wajib diisi'
                                : null,
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: emailCtrl,
                          enabled: !isEdit,
                          decoration: InputDecoration(
                            labelText: isEdit
                                ? 'Email'
                                : 'Email Login (Opsional)',
                            hintText: 'nama@domain.com (Kosongkan jika otomatis)',
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.email_outlined),
                            filled: isEdit,
                            fillColor: isEdit ? semantic.surfaceVariant : null,
                          ),
                          validator: (v) {
                            if (v != null && v.trim().isNotEmpty && !v.contains('@')) {
                              return 'Masukkan email yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        if (isEdit)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Password diubah oleh pengguna sendiri lewat menu Keamanan.',
                              style: TextStyle(
                                fontSize: 12,
                                color: semantic.textSecondary,
                              ),
                            ),
                          )
                        else
                          TextFormField(
                            controller: passCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (v) => v == null || v.length < 6
                                ? 'Password minimal 6 karakter (ketentuan Firebase)'
                                : null,
                          ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Status Akun Aktif'),
                          subtitle: Text(
                            isActive
                                ? 'Pengguna dapat login ke aplikasi'
                                : 'Akses login ditangguhkan',
                            style: const TextStyle(fontSize: 12),
                          ),
                          value: isActive,
                          onChanged: (val) {
                            setDialogState(() => isActive = val);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ResponsiveBreakpoints.isDesktop(ctx)
                      ? WebButtonStyles.secondary(
                          ctx,
                          size: WebButtonSize.dialog,
                        )
                      : null,
                  child: Text(
                    'Batal',
                    style: TextStyle(
                      color: ResponsiveBreakpoints.isDesktop(ctx)
                          ? null
                          : semantic.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ResponsiveBreakpoints.isDesktop(ctx)
                      ? WebButtonStyles.primary(
                          ctx,
                          size: WebButtonSize.dialog,
                        )
                      : ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          elevation: 0,
                        ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);
                          try {
                            final String effectiveInstansi = selectedRole == 'Konsultan'
                                ? 'CV. Tata Saka Consultant'
                                : instansiCtrl.text.trim();
                            final cleanUsername = usernameCtrl.text.trim().toLowerCase();
                            final cleanName = nameCtrl.text.trim();
                            final inputEmail = emailCtrl.text.trim().toLowerCase();
                            final effectiveEmail = inputEmail.isNotEmpty
                                ? inputEmail
                                : '$cleanUsername@tatasakaconsultant.id';

                            if (isEdit) {
                              await AuthService.updateUserDoc(
                                existingAccount.id,
                                {
                                  'namaLengkap': cleanName,
                                  'role': selectedRole,
                                  'companyOrAgency': effectiveInstansi,
                                  'isActive': isActive,
                                },
                              );
                            } else {
                              // Validasi keunikan username di database Firestore
                              final isTaken = await AuthService.isUsernameTaken(cleanUsername);
                              if (isTaken) {
                                setDialogState(() => isSaving = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Username "$cleanUsername" sudah digunakan. Silakan gunakan username lain.',
                                        style: TextStyle(color: semantic.onDanger),
                                      ),
                                      backgroundColor: semantic.danger,
                                    ),
                                  );
                                }
                                return;
                              }

                              await AuthService.createAccount(
                                username: cleanUsername,
                                namaLengkap: cleanName,
                                email: effectiveEmail,
                                password: passCtrl.text.trim(),
                                role: selectedRole,
                                instansi: effectiveInstansi,
                                isActive: isActive,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEdit
                                      ? 'Akun berhasil diperbarui'
                                      : 'Akun baru berhasil ditambahkan ke Firebase',
                                  style: TextStyle(color: semantic.onSuccess),
                                ),
                                backgroundColor: semantic.success,
                              ),
                            );
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() => isSaving = false);
                              String errorMsg = 'Gagal menyimpan: $e';
                              if (e is FirebaseAuthException) {
                                if (e.code == 'email-already-in-use') {
                                  errorMsg = 'Email atau username sudah dipakai akun lain.';
                                } else if (e.code == 'weak-password') {
                                  errorMsg = 'Password terlalu lemah.';
                                } else {
                                  errorMsg = e.message ?? e.toString();
                                }
                              } else if (e is Exception) {
                                errorMsg = e.toString().replaceAll('Exception: ', '');
                              }
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    errorMsg,
                                    style: TextStyle(color: semantic.onDanger),
                                  ),
                                  backgroundColor: semantic.danger,
                                ),
                              );
                            }
                          }
                        },
                  child: Text(isEdit ? 'Simpan Perubahan' : 'Buat Akun'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDelete(UserAccount account) {
    final outerSemantic = context.semantic;
    // Tanpa paket Blaze, akun Auth tidak bisa dihapus dari aplikasi; menghapus
    // dokumen sendiri berarti terkunci permanen dari panel Admin.
    if (account.id == (AuthService.currentUser?.uid ?? '')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akun yang sedang Anda pakai tidak bisa dihapus. Masuk dengan akun '
            'admin lain bila ingin menghapusnya.',
            style: TextStyle(color: outerSemantic.onWarning),
          ),
          backgroundColor: outerSemantic.warning,
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outline),
          ),
          title: Text(
            'Hapus Akun?',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus akun "${account.name}" (${account.role})?\n\n'
            'Profil akun di Firestore akan dihapus, sehingga akun ini langsung '
            'tidak bisa login lagi.\n\n'
            'Akun di Firebase Authentication tetap ada karena paket gratis tidak '
            'mengizinkan aplikasi menghapus akun pengguna lain. Hapus manual di '
            'Firebase Console → Authentication bila ingin menghilangkannya juga.',
            style: TextStyle(color: semantic.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.secondary(ctx, size: WebButtonSize.dialog)
                  : null,
              child: Text(
                'Batal',
                style: TextStyle(
                  color: ResponsiveBreakpoints.isDesktop(ctx)
                      ? null
                      : semantic.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.danger(ctx, size: WebButtonSize.dialog)
                  : ElevatedButton.styleFrom(
                      backgroundColor: semantic.danger,
                      foregroundColor: semantic.onDanger,
                      elevation: 0,
                    ),
              onPressed: () async {
                Navigator.pop(ctx);
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await AuthService.deleteUserDoc(account.id);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Akun dihapus dari Firestore. Login akun ini kini ditolak.',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'Gagal menghapus akun: '
                        '${e.toString().replaceAll('Exception: ', '')}',
                        style: TextStyle(color: semantic.onDanger),
                      ),
                      backgroundColor: semantic.danger,
                    ),
                  );
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outline),
          ),
          title: Row(
            children: [
              Icon(Icons.logout, color: semantic.danger),
              const SizedBox(width: 8),
              Text(
                'Konfirmasi Keluar',
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun Admin?',
            style: TextStyle(color: semantic.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.secondary(ctx, size: WebButtonSize.dialog)
                  : null,
              child: Text(
                'Batal',
                style: TextStyle(
                  color: ResponsiveBreakpoints.isDesktop(ctx)
                      ? null
                      : semantic.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.danger(ctx, size: WebButtonSize.dialog)
                  : ElevatedButton.styleFrom(
                      backgroundColor: semantic.danger,
                      foregroundColor: semantic.onDanger,
                      elevation: 0,
                    ),
              onPressed: () async {
                Navigator.pop(ctx);
                if (!mounted) return;
                final userProf =
                    Provider.of<UserProfileProvider>(context, listen: false);
                // Harus lewat provider: signOut() saja tidak mengosongkan state
                // profil, sehingga router menganggap sesi Admin masih aktif dan
                // mengalihkan /login kembali ke /admin.
                await userProf.logout();
                if (!mounted) return;
                Router.neglect(context, () => context.go('/login'));
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    if (!widget.bypassAuthCheck) {
      try {
        final userProf = Provider.of<UserProfileProvider>(context);
        if (!userProf.isInitialized ||
            !userProf.isAuthenticated ||
            userProf.role.toLowerCase() != 'admin') {
          return Scaffold(
            backgroundColor: colorScheme.surfaceContainerLowest,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
      } catch (_) {}
    }

    final isCompact = MediaQuery.sizeOf(context).width < 700;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                color: context.isDarkMode
                    ? semantic.glassSurface.withValues(alpha: 0.88)
                    : semantic.glassSurface.withValues(alpha: 0.92),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 2.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          semantic.brandRed,
                          semantic.brandBlue,
                          colorScheme.primary,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: colorScheme.outline,
            ),
          ),
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: semantic.documentPaper,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Image.asset(
                  'assets/images/logoRev.png',
                  fit: BoxFit.contain,
                  cacheWidth: 120,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.admin_panel_settings,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Dashboard Admin',
                      style: TextStyle(
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isCompact)
                      Text(
                        'Manajemen akun',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: semantic.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            // Panduan & FAQ khusus peran Admin.
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: 8,
                horizontal: isCompact ? 4 : 6,
              ),
              child: Tooltip(
                message: 'Panduan & FAQ Admin',
                child: IconButton(
                  onPressed: () {
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.go('/admin/panduan');
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PanduanFaqScreen(role: 'admin'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.help_outline_rounded, size: 22),
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: 8,
                horizontal: isCompact ? 8 : 16,
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: semantic.danger,
                  foregroundColor: semantic.onDanger,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 10 : 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout, size: 18),
                label: isCompact
                    ? const SizedBox.shrink()
                    : const Text(
                        'Logout',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
        body: SakaWorkspaceBackdrop(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompact = constraints.maxWidth < 700;
                    final compactStats = isCompact || constraints.maxHeight < 680;
                    final horizontalPadding = isCompact ? 12.0 : 24.0;

                    return Center(
                      child: SizedBox(
                        width: constraints.maxWidth > 1400
                            ? 1400
                            : constraints.maxWidth,
                        child: Padding(
                          padding: EdgeInsets.all(horizontalPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LayoutBuilder(
                                builder: (context, statsConstraints) {
                                  final columns =
                                      statsConstraints.maxWidth >= 1000 ? 4 : 2;
                                  final spacing = isCompact ? 12.0 : 16.0;
                                  final cardWidth =
                                      (statsConstraints.maxWidth -
                                          spacing * (columns - 1)) /
                                      columns;

                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    children: [
                                      _buildStatCard(
                                        context,
                                        'Total Akun',
                                        _accounts.length.toString(),
                                        Icons.people_outline_rounded,
                                        colorScheme.primary,
                                        colorScheme.primaryContainer,
                                        width: cardWidth,
                                        compact: compactStats,
                                      ),
                                      _buildStatCard(
                                        context,
                                        'Konsultan',
                                        _countByRole('Konsultan').toString(),
                                        Icons.engineering_outlined,
                                        semantic.accent,
                                        semantic.accentContainer,
                                        width: cardWidth,
                                        compact: compactStats,
                                      ),
                                      _buildStatCard(
                                        context,
                                        'Kontraktor',
                                        _countByRole('Kontraktor').toString(),
                                        Icons.construction_outlined,
                                        semantic.warning,
                                        semantic.warningContainer,
                                        width: cardWidth,
                                        compact: compactStats,
                                      ),
                                      _buildStatCard(
                                        context,
                                        'Dinas',
                                        _countByRole('Dinas').toString(),
                                        Icons.account_balance_outlined,
                                        semantic.success,
                                        semantic.successContainer,
                                        width: cardWidth,
                                        compact: compactStats,
                                      ),
                                    ],
                                  );
                                },
                              ),
                              SizedBox(height: isCompact ? 16 : 22),
                              if (isCompact)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildSearchField(context),
                                    const SizedBox(height: 10),
                                    _buildAddAccountButton(
                                      context,
                                      compact: true,
                                    ),
                                  ],
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildSearchField(context),
                                    ),
                                    const SizedBox(width: 12),
                                    _buildAddAccountButton(context),
                                  ],
                                ),
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    'Semua',
                                    'Konsultan',
                                    'Kontraktor',
                                    'Dinas',
                                  ].map((role) {
                                    final isSelected =
                                        _selectedRoleFilter == role;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(role),
                                        selected: isSelected,
                                        backgroundColor: semantic.surfaceVariant,
                                        selectedColor: colorScheme.primary,
                                        checkmarkColor: colorScheme.onPrimary,
                                        side: BorderSide(
                                          color: isSelected
                                              ? colorScheme.primary
                                              : colorScheme.outline,
                                        ),
                                        labelStyle: TextStyle(
                                          color: isSelected
                                              ? colorScheme.onPrimary
                                              : colorScheme.onSurface,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                        onSelected: (_) {
                                          setState(
                                            () => _selectedRoleFilter = role,
                                          );
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _loadingAccounts
                                    ? const SakaLoadingState(
                                        message: 'Memuat daftar akun...',
                                      )
                                    : _filteredAccounts.isEmpty
                                    ? const Center(
                                        child: SakaEmptyState(
                                          icon: Icons.person_search_outlined,
                                          title:
                                              'Tidak ada akun yang ditemukan.',
                                          description:
                                              'Coba ubah kata kunci pencarian atau filter peran.',
                                        ),
                                      )
                                    : ListView.builder(
                                        itemCount: _filteredAccounts.length,
                                        itemBuilder: (context, index) =>
                                            _buildAccountCard(
                                              context,
                                              _filteredAccounts[index],
                                              compact: isCompact,
                                            ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (ResponsiveBreakpoints.isDesktop(context))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.9),
                    border: Border(
                      top: BorderSide(color: colorScheme.outline),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '© 2026 CV. Tata Saka Consultant — Sistem Pengelolaan Data Proyek dan Pelaporan Konstruksi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        'SAKA-REP — CV. Tata Saka Consultant',
                        style: TextStyle(
                          color: colorScheme.onSurface.withValues(alpha: 0.8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return TextField(
      controller: _searchController,
      onChanged: (val) => setState(() => _searchQuery = val),
      style: TextStyle(color: colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: 'Cari nama, email, atau instansi...',
        hintStyle: TextStyle(color: semantic.textSecondary),
        prefixIcon: Icon(Icons.search, color: semantic.textSecondary),
        filled: true,
        fillColor: semantic.surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildAddAccountButton(BuildContext context, {bool compact = false}) {
    final colorScheme = context.colorScheme;
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 20,
          vertical: 16,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: () => _showAccountFormDialog(),
      icon: const Icon(Icons.person_add),
      label: const Text('Tambah Akun'),
    );
  }

  Widget _buildAccountCard(
    BuildContext context,
    UserAccount acc, {
    required bool compact,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final roleColor = _getRoleColor(context, acc.role);
    final roleBg = _getRoleContainerColor(context, acc.role);
    final avatar = CircleAvatar(
      backgroundColor: roleBg,
      child: Text(
        acc.namaLengkap.isNotEmpty ? acc.namaLengkap[0].toUpperCase() : '?',
        style: TextStyle(color: roleColor, fontWeight: FontWeight.bold),
      ),
    );
    final badges = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _buildAccountBadge(acc.role, roleColor, roleBg),
        if (!acc.isActive)
          _buildAccountBadge(
            'Nonaktif',
            semantic.danger,
            semantic.dangerContainer,
          ),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.alternate_email, size: 14, color: semantic.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Username: ${acc.username}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          acc.instansi,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: semantic.textSecondary),
        ),
        Text(
          acc.email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: semantic.textSecondary),
        ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit Akun',
          icon: Icon(Icons.edit_outlined, color: semantic.accent),
          onPressed: () => _showAccountFormDialog(existingAccount: acc),
        ),
        IconButton(
          tooltip: 'Hapus Akun',
          icon: Icon(Icons.delete_outline, color: semantic.danger),
          onPressed: () => _confirmDelete(acc),
        ),
      ],
    );

    return SakaSurfaceCard(
      enableHover: !compact,
      margin: const EdgeInsets.only(bottom: 12),
      borderRadius: 16,
      child: compact
          ? Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              acc.namaLengkap,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            badges,
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: details,
                  ),
                  Align(alignment: Alignment.centerRight, child: actions),
                ],
              ),
            )
          : ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              leading: avatar,
              title: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    acc.namaLengkap,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  badges,
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: details,
              ),
              trailing: actions,
            ),
    );
  }

  Widget _buildAccountBadge(String label, Color color, Color backgroundColor) {
    return SakaStatusBadge(
      label: label,
      foregroundColor: color,
      backgroundColor: backgroundColor,
      fontSize: 11.5,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String count,
    IconData icon,
    Color color,
    Color backgroundColor, {
    required double width,
    required bool compact,
  }) {
    return SakaStatCard(
      title: title,
      value: count,
      icon: icon,
      iconColor: color,
      iconBgColor: backgroundColor,
      width: width,
      compact: compact,
    );
  }
}
