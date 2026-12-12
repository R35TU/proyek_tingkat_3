import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class EditProfilScreen extends StatefulWidget {
  final bool isEmbedded;
  const EditProfilScreen({super.key, this.isEmbedded = false});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  late TextEditingController _namaLengkapController;
  late TextEditingController _usernameController;
  late TextEditingController _roleController;
  String? _temporaryImagePath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final profile = context.read<UserProfileProvider>();
    _namaLengkapController = TextEditingController(text: profile.namaLengkap);
    _usernameController = TextEditingController(text: profile.username);
    _roleController = TextEditingController(text: profile.role);
    _temporaryImagePath = profile.profileImagePath;
  }

  @override
  void dispose() {
    _namaLengkapController.dispose();
    _usernameController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() {
          _temporaryImagePath = pickedFile.path;
        });
      }
    } catch (e) {
      if (mounted) {
        final semantic = context.semantic;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tidak dapat memilih gambar: $e',
              style: TextStyle(color: semantic.onDanger),
            ),
            backgroundColor: semantic.danger,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    final outerColorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: outerColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: outerColorScheme.outline),
      ),
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    'Ubah Foto Profil',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.camera_alt, color: semantic.accent),
                  ),
                  title: Text(
                    'Ambil Foto Kamera',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.photo_library, color: semantic.accent),
                  ),
                  title: Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_temporaryImagePath != null)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: semantic.dangerContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.delete_outline, color: semantic.danger),
                    ),
                    title: Text(
                      'Hapus Foto Profil',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: semantic.danger,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _temporaryImagePath = null;
                      });
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _saveProfile() {
    final semantic = context.semantic;
    final newName = _namaLengkapController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nama Lengkap tidak boleh kosong.',
            style: TextStyle(color: semantic.onDanger),
          ),
          backgroundColor: semantic.danger,
        ),
      );
      return;
    }

    final provider = context.read<UserProfileProvider>();
    provider.updateNamaLengkap(newName);
    provider.updateProfileImage(_temporaryImagePath);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: semantic.onSuccess, size: 20),
            const SizedBox(width: 10),
            Text(
              'Profil berhasil diperbarui.',
              style: TextStyle(color: semantic.onSuccess),
            ),
          ],
        ),
        backgroundColor: semantic.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      goBackOrParent(context, '/akun');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final inWebShell = WebShellScope.isInside(context);
    final hideAppBar = widget.isEmbedded || inWebShell;

    return Scaffold(
      backgroundColor:
          hideAppBar ? Colors.transparent : colorScheme.surfaceContainerLowest,
      appBar: hideAppBar
          ? null
          : AppBar(
              backgroundColor: colorScheme.surface,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                onPressed: () => goBackOrParent(context, '/akun'),
              ),
              title: Text(
                'Edit Profil',
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.save_rounded,
                    color: semantic.accent,
                    size: 26,
                  ),
                  tooltip: 'Simpan Profil',
                  onPressed: _saveProfile,
                ),
                const SizedBox(width: 8),
              ],
            ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: SakaCenteredContent(
          maxWidth: 820,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inWebShell)
                SakaWebPageHeader(
                  subtitle: 'Perbarui foto profil dan nama lengkap akun Anda.',
                  padding: const EdgeInsets.only(bottom: 14),
                  actions: [
                    WebActionButton(
                      label: 'Simpan Profil',
                      icon: Icons.save_rounded,
                      variant: WebButtonVariant.primary,
                      size: WebButtonSize.toolbar,
                      onPressed: _saveProfile,
                    ),
                  ],
                ),
              SakaSurfaceCard(
                padding: const EdgeInsets.all(24),
                accentTopColor: colorScheme.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                const SizedBox(height: 6),

            // ─── 1. AVATAR PROFILE DENGAN BADGE KAMERA ───
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showImageSourceDialog,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            color: semantic.surfaceVariant,
                            shape: BoxShape.circle,
                            border: Border.all(color: colorScheme.outline, width: 1.5),
                          ),
                          child: ClipOval(
                            child: _temporaryImagePath != null
                                ? Image.file(
                                    File(_temporaryImagePath!),
                                    width: 110,
                                    height: 110,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Icon(
                                      Icons.person,
                                      size: 65,
                                      color: semantic.textSecondary,
                                    ),
                                  )
                                : Icon(
                                    Icons.person,
                                    size: 65,
                                    color: semantic.textSecondary,
                                  ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: colorScheme.surface, width: 2.5),
                            boxShadow: context.isDarkMode
                                ? const []
                                : [
                                    BoxShadow(
                                      color: semantic.scrim.withValues(alpha: 0.12),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                          child: Icon(
                            Icons.camera_alt,
                            color: colorScheme.onPrimary,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _showImageSourceDialog,
                    child: Column(
                      children: [
                        Text(
                          'Tap untuk ganti foto',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Format JPG/PNG. Maks. 2MB',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // ─── 2. INFORMASI PROFIL ───
            Text(
              'Informasi Profil',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 18),

            // Field Nama Lengkap (Editable)
            Text(
              'Nama Lengkap',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _namaLengkapController,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                filled: true,
                fillColor: semantic.surfaceVariant,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: semantic.accent, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: semantic.accent, width: 2.0),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Field Username (Read-Only)
            Text(
              'Username',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _usernameController,
              enabled: false,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: semantic.textSecondary,
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                filled: true,
                fillColor: semantic.surfaceVariant.withValues(alpha: 0.6),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Field Role (Read-Only)
            Text(
              'Role',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _roleController,
              enabled: false,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: semantic.textSecondary,
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                filled: true,
                fillColor: semantic.surfaceVariant.withValues(alpha: 0.6),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
