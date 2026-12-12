import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/admin/admin_login_screen.dart';
import 'package:tata_saka_app/screens/admin/user_management_page.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _selectedIndex = 0;
  final List<int> _adminHistory = [0];

  void _onNavSelected(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _adminHistory.add(index);
      _selectedIndex = index;
    });
  }

  // Daftar halaman konten
  final List<Widget> _pages = [
    const UserManagementPage(),
    const Center(child: Text('Halaman Proyek (Coming Soon)')),
    const Center(child: Text('Halaman Pengaturan (Coming Soon)')),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        if (_adminHistory.length > 1) {
          setState(() {
            _adminHistory.removeLast();
            _selectedIndex = _adminHistory.last;
          });
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        body: Row(
          children: [
            // SIDEBAR NAVIGATION
            Container(
              width: 250,
              color: colorScheme.surface,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings,
                          color: colorScheme.primary,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Web Admin',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: colorScheme.outline),
                  _buildNavItem(
                    context: context,
                    icon: Icons.people,
                    title: 'Manajemen Akun',
                    index: 0,
                  ),
                  _buildNavItem(
                    context: context,
                    icon: Icons.folder,
                    title: 'Data Proyek',
                    index: 1,
                  ),
                  _buildNavItem(
                    context: context,
                    icon: Icons.settings,
                    title: 'Pengaturan',
                    index: 2,
                  ),
                  const Spacer(),
                  Divider(height: 1, color: colorScheme.outline),
                  ListTile(
                    leading: Icon(Icons.logout, color: semantic.danger),
                    title: Text(
                      'Keluar',
                      style: TextStyle(color: semantic.danger),
                    ),
                    onTap: () {
                      // Route kembali ke halaman login admin yang benar
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AdminLoginScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: colorScheme.outline,
            ),
            // AREA KONTEN UTAMA
            Expanded(
              child: SakaWorkspaceBackdrop(child: _pages[_selectedIndex]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required int index,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? semantic.surfaceVariant : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected ? semantic.accent : semantic.textSecondary,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? colorScheme.onSurface : semantic.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () => _onNavSelected(index),
      ),
    );
  }
}
