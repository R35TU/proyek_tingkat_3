import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class UserAccount {
  String id;
  String name;
  String username;
  String role;

  UserAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
  });
}

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  // Dummy Data
  List<UserAccount> users = [
    UserAccount(
      id: '1',
      name: 'CV. Tata Saka',
      username: 'konsultan1',
      role: 'Konsultan',
    ),
    UserAccount(
      id: '2',
      name: 'Dinas PUPR',
      username: 'dinas_pupr',
      role: 'Dinas',
    ),
    UserAccount(
      id: '3',
      name: 'Budi Kontraktor',
      username: 'budi_kontrak',
      role: 'Kontraktor',
    ),
  ];

  void _showFormDialog({UserAccount? user}) {
    final isEdit = user != null;
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final userCtrl = TextEditingController(text: user?.username ?? '');
    String selectedRole = user?.role ?? 'Konsultan';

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
            isEdit ? 'Edit Akun' : 'Tambah Akun Baru',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Konsultan', 'Kontraktor', 'Dinas', 'Eksternal']
                      .map(
                        (role) =>
                            DropdownMenuItem(value: role, child: Text(role)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) selectedRole = val;
                  },
                ),
              ],
            ),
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
                  ? WebButtonStyles.primary(ctx, size: WebButtonSize.dialog)
                  : ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      elevation: 0,
                    ),
              onPressed: () {
                setState(() {
                  if (isEdit) {
                    user.name = nameCtrl.text;
                    user.username = userCtrl.text;
                    user.role = selectedRole;
                  } else {
                    users.add(
                      UserAccount(
                        id: DateTime.now().toString(),
                        name: nameCtrl.text,
                        username: userCtrl.text,
                        role: selectedRole,
                      ),
                    );
                  }
                });
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _deleteUser(UserAccount user) {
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
            'Apakah Anda yakin ingin menghapus akun ${user.name}?',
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
              onPressed: () {
                setState(() {
                  users.removeWhere((element) => element.id == user.id);
                });
                Navigator.pop(ctx);
              },
              child: const Text('Hapus'),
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

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Halaman
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manajemen Akun User',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kelola hak akses dan akun pengguna aplikasi.',
                    style: TextStyle(color: semantic.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showFormDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Akun'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Tabel Data Akun
          Expanded(
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outline, width: 1),
              ),
              color: colorScheme.surface,
              elevation: 0,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DataTable(
                    // Menggunakan WidgetStateProperty agar kompatibel dengan versi Flutter terbaru
                    headingRowColor: WidgetStateProperty.all(
                      semantic.tableHeader,
                    ),
                    headingTextStyle: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    dataTextStyle: TextStyle(
                      color: colorScheme.onSurface,
                    ),
                    columns: const [
                      DataColumn(
                        label: Text(
                          'Nama Lengkap',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Username',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Role',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Aksi',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                    rows: users.map((user) {
                      return DataRow(
                        cells: [
                          DataCell(Text(user.name)),
                          DataCell(Text(user.username)),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.accentContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                user.role,
                                style: TextStyle(
                                  color: semantic.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.edit,
                                    color: semantic.warning,
                                    size: 20,
                                  ),
                                  tooltip: 'Edit',
                                  onPressed: () => _showFormDialog(user: user),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete,
                                    color: semantic.danger,
                                    size: 20,
                                  ),
                                  tooltip: 'Hapus',
                                  onPressed: () => _deleteUser(user),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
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
