import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/services/storage_service.dart';
import 'package:tata_saka_app/services/file_downloader.dart';
import 'package:tata_saka_app/screens/detail_kegiatan_screen.dart';
import 'package:tata_saka_app/screens/tambah_kontrak_screen.dart';
import 'package:tata_saka_app/screens/form_kegiatan_screen.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/utils/progress_calculator.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/utils/web_navigation.dart';

class _DocumentData {
  String id;
  String name;
  String type;
  int sizeBytes;
  String sizeFormatted;
  DateTime uploadDate;
  String? localPath;
  String? remoteUrl;

  _DocumentData({
    String? id,
    required this.name,
    required this.type,
    this.sizeBytes = 0,
    this.sizeFormatted = '',
    DateTime? uploadDate,
    this.localPath,
    this.remoteUrl,
  })  : id = id ?? 'doc_${DateTime.now().millisecondsSinceEpoch}',
        uploadDate = uploadDate ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'sizeBytes': sizeBytes,
        'sizeFormatted': sizeFormatted,
        'uploadDate': uploadDate.toIso8601String(),
        'localPath': localPath,
        'remoteUrl': remoteUrl,
      };

  factory _DocumentData.fromJson(Map<String, dynamic> json) => _DocumentData(
        id: json['id']?.toString(),
        name: json['name']?.toString() ?? '',
        type: json['type']?.toString() ?? 'PDF',
        sizeBytes: json['sizeBytes'] is int ? json['sizeBytes'] : 0,
        sizeFormatted: json['sizeFormatted']?.toString() ?? '',
        uploadDate: json['uploadDate'] != null
            ? (DateTime.tryParse(json['uploadDate']) ?? DateTime.now())
            : DateTime.now(),
        localPath: json['localPath']?.toString(),
        remoteUrl: json['remoteUrl']?.toString(),
      );
}

class _FolderData {
  String name;
  bool isExpanded;
  List<_DocumentData> documents;
  _FolderData({required this.name, this.isExpanded = false, List<_DocumentData>? documents}) 
    : documents = documents ?? [];
}

class _KegiatanData {
  Map<String, dynamic> data;

  _KegiatanData({required this.data});

  String get name => data['namaKegiatan'] ?? '';
  set name(String val) => data['namaKegiatan'] = val;

  String get lokasi => data['lokasi'] ?? '';
  set lokasi(String val) => data['lokasi'] = val;

  String get kontraktor => data['kontraktor'] ?? '';
  set kontraktor(String val) => data['kontraktor'] = val;

  String get nilaiKontrak => data['nilaiKontrak'] ?? '';
  set nilaiKontrak(String val) => data['nilaiKontrak'] = val;

  dynamic get foldersRaw => data['folders'];
  set foldersRaw(dynamic val) {
    if (val != null) {
      data['folders'] = val;
    } else {
      data.remove('folders');
    }
  }
}

class DetailKontrakScreen extends StatefulWidget {
  final ContractModel? contract;
  final String? contractId;
  final int initialTabIndex;
  final bool isEmbedded;

  const DetailKontrakScreen({
    super.key,
    this.contract,
    this.contractId,
    this.initialTabIndex = 0,
    this.isEmbedded = false,
  });

  @override
  State<DetailKontrakScreen> createState() => _DetailKontrakScreenState();
}

class _DetailKontrakScreenState extends State<DetailKontrakScreen> with SingleTickerProviderStateMixin {
  /// Nama & peran pelaku dibaca saat build supaya callback async
  /// tidak perlu memakai `context` setelah `await`.
  String _actorName = 'CV. Tata Saka Consultant';
  String _actorRole = 'Konsultan';
  ContractModel? _contract;
  ContractModel get contract => _contract ?? widget.contract!;
  bool get _isContractAvailable => _contract != null || widget.contract != null;

  late TabController _tabController;
  List<_FolderData> _folders = [];
  List<_KegiatanData> _kegiatans = [];
  ContractModel? _syncedContractRef;

  ContractModel? _resolveLiveContract({bool listen = false}) {
    final fallback = _contract ?? widget.contract;
    final targetId = fallback?.id ?? widget.contractId;
    if (targetId == null) return fallback;
    try {
      final prov = Provider.of<ContractProvider>(context, listen: listen);
      return prov.contracts.cast<ContractModel?>().firstWhere(
            (c) => c != null && c.id == targetId,
            orElse: () => fallback,
          );
    } catch (_) {
      return fallback;
    }
  }

  void _reloadFromContract(ContractModel c) {
    _contract = c;
    _syncedContractRef = c;
    _folders = c.folders.map((f) {
      return _FolderData(
        name: f['name'] ?? '',
        isExpanded: f['isExpanded'] ?? false,
        documents: (f['documents'] as List<dynamic>?)?.map((d) {
          return _DocumentData.fromJson(Map<String, dynamic>.from(d));
        }).toList() ?? [],
      );
    }).toList();

    _kegiatans = c.kegiatans.map((k) {
      return _KegiatanData(data: Map<String, dynamic>.from(k));
    }).toList();
  }

  @override
  void initState() {
    super.initState();

    if (widget.contract != null) {
      _contract = widget.contract;
      _reloadFromContract(_resolveLiveContract(listen: false) ?? widget.contract!);
    }

    final initTab = (widget.initialTabIndex >= 0 && widget.initialTabIndex < 2)
        ? widget.initialTabIndex
        : 0;
    _tabController = TabController(length: 2, vsync: this, initialIndex: initTab);
    _tabController.addListener(() {
      setState(() {}); // Rebuild to update FAB visibility
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_contract == null && widget.contractId != null) {
      final provider = Provider.of<ContractProvider>(context);
      final found = provider.contracts.cast<ContractModel?>().firstWhere(
            (c) => c != null && c.id == widget.contractId,
            orElse: () => null,
          );
      if (found != null) {
        setState(() {
          _reloadFromContract(found);
        });
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _saveToProvider() {
    final live = _resolveLiveContract(listen: false) ?? contract;
    live.folders = _folders.map((f) => {
      'name': f.name,
      'isExpanded': f.isExpanded,
      'documents': f.documents.map((d) => d.toJson()).toList(),
    }).toList();

    live.kegiatans = _kegiatans.map((k) => Map<String, dynamic>.from(k.data)).toList();
    _contract = live;
    _syncedContractRef = live;

    Provider.of<ContractProvider>(context, listen: false).updateContract(live);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _addFolder() {
    showDialog(
      context: context,
      builder: (context) {
        final colorScheme = context.colorScheme;
        final semantic = context.semantic;
        String newName = '';
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          title: const Text('Tambah Folder Baru', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            onChanged: (val) => newName = val,
            style: TextStyle(color: colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: 'Nama Folder',
              filled: true,
              fillColor: semantic.surfaceVariant,
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.outline)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.primary)),
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outline),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                if (newName.isNotEmpty) {
                  setState(() {
                    _folders.add(_FolderData(name: newName));
                    _saveToProvider();
                  });
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _editFolder(int index) {
    showDialog(
      context: context,
      builder: (context) {
        final colorScheme = context.colorScheme;
        final semantic = context.semantic;
        String newName = _folders[index].name;
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          title: const Text('Ubah Nama Folder', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextFormField(
            initialValue: newName,
            onChanged: (val) => newName = val,
            style: TextStyle(color: colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: 'Nama Folder',
              filled: true,
              fillColor: semantic.surfaceVariant,
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.outline)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.primary)),
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outline),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                if (newName.isNotEmpty) {
                  setState(() {
                    _folders[index].name = newName;
                    _saveToProvider();
                  });
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _deleteFolder(int index) {
    if (index < 0 || index >= _folders.length) return;
    final folder = _folders[index];
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Hapus Folder?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Apakah Anda yakin ingin menghapus folder "${folder.name}" beserta ${folder.documents.length} dokumen di dalamnya? File fisik akan dihapus dari penyimpanan.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: semantic.onDanger,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final timeline = Provider.of<TimelineProvider>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);
              for (final doc in folder.documents) {
                if (doc.localPath != null) {
                  try {
                    final f = File(doc.localPath!);
                    if (await f.exists()) await f.delete();
                  } catch (_) {}
                }
              }
              final deletedName = folder.name;
              setState(() {
                _folders.removeAt(index);
                _saveToProvider();
              });
              try {
                timeline.logEvent(
                  actorName: _actorName,
                  actorRole: _actorRole,
                  actionType: 'DELETE',
                  entityType: 'DOKUMEN',
                  contractId: contract.id,
                  contractName: contract.namaKontrak,
                  dinasName: contract.instansiDinas.isNotEmpty
                      ? contract.instansiDinas.first
                      : 'DPU-PR Kab. Purbalingga',
                  title: 'Penghapusan Folder Kontrak: $deletedName',
                  description: 'Folder administrasi kontrak "$deletedName" telah dihapus.',
                );
              } catch (_) {}
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    'Folder "$deletedName" berhasil dihapus.',
                    style: TextStyle(color: semantic.onDanger),
                  ),
                  backgroundColor: semantic.danger,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadDocument([int? initialFolderIndex]) async {
    if (_folders.isEmpty) {
      _showNeedFolderDialog();
      return;
    }

    int selectedFolderIdx = initialFolderIndex != null && initialFolderIndex >= 0 && initialFolderIndex < _folders.length
        ? initialFolderIndex
        : 0;

    String? pickedFilePath;
    String pickedFileName = '';
    int pickedFileBytes = 0;
    Uint8List? pickedFileBytesData;
    String detectedType = 'PDF';

    final sheetColorScheme = context.colorScheme;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: sheetColorScheme.outline),
      ),
      builder: (ctx) {
        final nameController = TextEditingController();
        bool isUploading = false;
        String? uploadError;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final colorScheme = context.colorScheme;
            final semantic = context.semantic;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: colorScheme.outline, borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Icon(Icons.cloud_upload_outlined, color: colorScheme.primary, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Upload Dokumen Kontrak',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pilih berkas dari perangkat untuk disimpan secara offline pada kontrak ini.',
                      style: TextStyle(fontSize: 12.5, color: semantic.textSecondary),
                    ),
                    const SizedBox(height: 18),

                    // Target Folder Dropdown
                    Text('Folder Tujuan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: colorScheme.onSurface)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline),
                        borderRadius: BorderRadius.circular(12),
                        color: semantic.surfaceVariant,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: selectedFolderIdx,
                          dropdownColor: colorScheme.surface,
                          isExpanded: true,
                          items: _folders.asMap().entries.map((e) {
                            return DropdownMenuItem<int>(
                              value: e.key,
                              child: Text(
                                e.value.name,
                                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: colorScheme.onSurface),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setModalState(() => selectedFolderIdx = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // File Picker Button
                    Text('Pilih Berkas Dokumen', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: colorScheme.onSurface)),
                    const SizedBox(height: 8),

                    if (pickedFilePath == null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final res = await FilePicker.pickFiles(
                                    type: FileType.custom,
                                    allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'jpg', 'jpeg', 'png', 'zip', 'rar'],
                                  );
                                  if (res.isNotEmpty) {
                                    final f = res.first;
                                    final fSize = (await f.length()) ?? (f.path != null ? File(f.path!).lengthSync() : 0);
                                    if (fSize > 25 * 1024 * 1024) {
                                      setModalState(() => uploadError = 'Ukuran file melebihi batas maksimal 25 MB.');
                                      return;
                                    }
                                    final fBytesData = await f.readAsBytes();
                                    setModalState(() {
                                      uploadError = null;
                                      pickedFilePath = f.path;
                                      pickedFileBytesData = fBytesData;
                                      pickedFileName = f.name;
                                      pickedFileBytes = fSize;
                                      final ext = (f.extension ?? 'PDF').toUpperCase();
                                      detectedType = ext == 'JPG' || ext == 'JPEG' || ext == 'PNG' ? 'IMG' : ext;
                                      nameController.text = f.name.contains('.') ? f.name.substring(0, f.name.lastIndexOf('.')) : f.name;
                                    });
                                  }
                                } catch (e) {
                                  setModalState(() => uploadError = 'Gagal memilih file: $e');
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: BorderSide(color: colorScheme.primary),
                                foregroundColor: colorScheme.primary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: Icon(Icons.attach_file, color: colorScheme.primary, size: 20),
                              label: Text('File Dokumen', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  if (kIsWeb) {
                                    // Web: use FilePicker with image filter (ImagePicker uses dart:io internally)
                                    final res = await FilePicker.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
                                    );
                                    if (res.isNotEmpty) {
                                      final f = res.first;
                                      final fBytesData = await f.readAsBytes();
                                      final fSize = fBytesData.length;
                                      if (fSize > 25 * 1024 * 1024) {
                                        setModalState(() => uploadError = 'Ukuran gambar melebihi 25 MB.');
                                        return;
                                      }
                                      setModalState(() {
                                        uploadError = null;
                                        pickedFilePath = f.path;
                                        pickedFileBytesData = fBytesData;
                                        pickedFileName = f.name;
                                        pickedFileBytes = fSize;
                                        detectedType = 'IMG';
                                        nameController.text = f.name.contains('.') ? f.name.substring(0, f.name.lastIndexOf('.')) : f.name;
                                      });
                                    }
                                  } else {
                                    final picker = ImagePicker();
                                    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                                    if (image != null) {
                                      final fileObj = File(image.path);
                                      final size = await fileObj.length();
                                      if (size > 25 * 1024 * 1024) {
                                        setModalState(() => uploadError = 'Ukuran gambar melebihi 25 MB.');
                                        return;
                                      }
                                      setModalState(() {
                                        uploadError = null;
                                        pickedFilePath = image.path;
                                        pickedFileName = image.name;
                                        pickedFileBytes = size;
                                        detectedType = 'IMG';
                                        nameController.text = image.name.contains('.') ? image.name.substring(0, image.name.lastIndexOf('.')) : image.name;
                                      });
                                    }
                                  }
                                } catch (e) {
                                  setModalState(() => uploadError = 'Gagal memilih foto: $e');
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: BorderSide(color: semantic.accent),
                                foregroundColor: semantic.accent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: Icon(Icons.image_outlined, color: semantic.accent, size: 20),
                              label: Text('Foto / Galeri', style: TextStyle(color: semantic.accent, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // File Attached Card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: semantic.successContainer,
                          border: Border.all(color: semantic.success.withValues(alpha: 0.45)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: semantic.success.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.check_circle_outline, color: semantic.success, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pickedFileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSurface),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$detectedType • ${_formatFileSize(pickedFileBytes)}',
                                    style: TextStyle(fontSize: 11.5, color: semantic.success, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: semantic.textSecondary, size: 20),
                              onPressed: () {
                                setModalState(() {
                                  pickedFilePath = null;
                                  pickedFileName = '';
                                  pickedFileBytes = 0;
                                  pickedFileBytesData = null;
                                  nameController.clear();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (uploadError != null) ...[
                      const SizedBox(height: 10),
                      Text(uploadError!, style: TextStyle(color: semantic.danger, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],

                    const SizedBox(height: 16),
                    Text('Nama / Judul Dokumen', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: colorScheme.onSurface)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      style: TextStyle(color: colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Contoh: SPK Kontrak Induk Final',
                        filled: true,
                        fillColor: semantic.surfaceVariant,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.outline)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.outline)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorScheme.primary, width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isUploading
                            ? null
                            : () async {
                                final docTitle = nameController.text.trim();
                                if (docTitle.isEmpty) {
                                  setModalState(() => uploadError = 'Nama dokumen tidak boleh kosong.');
                                  return;
                                }

                                setModalState(() {
                                  isUploading = true;
                                  uploadError = null;
                                });

                                final timeline = Provider.of<TimelineProvider>(context, listen: false);
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(ctx);

                                try {
                                  String? savedPath;
                                  if (pickedFilePath != null) {
                                    final appDir = await getApplicationDocumentsDirectory();
                                    final docsDir = Directory('${appDir.path}/proyek_dokumen');
                                    if (!await docsDir.exists()) {
                                      await docsDir.create(recursive: true);
                                    }
                                    final cleanName = pickedFileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
                                    final targetFile = File('${docsDir.path}/${DateTime.now().millisecondsSinceEpoch}_$cleanName');
                                    await File(pickedFilePath!).copy(targetFile.path);
                                    savedPath = targetFile.path;
                                  }

                                  // Unggah salinan ke Cloudflare R2 (URL publik).
                                  // Web: tanpa path lokal → pakai bytes dari file_picker.
                                  String? remoteUrl;
                                  Uint8List? uploadBytesData;
                                  if (savedPath != null) {
                                    uploadBytesData = await File(savedPath).readAsBytes();
                                  } else if (pickedFileBytesData != null) {
                                    uploadBytesData = pickedFileBytesData;
                                  }
                                  if (uploadBytesData != null) {
                                    try {
                                      remoteUrl = await StorageService
                                          .uploadBytes(
                                            bytes: uploadBytesData,
                                            remotePath: StorageService.safeObjectPath(
                                                'dokumen/${contract.namaKontrak}/${_folders[selectedFolderIdx].name}/${DateTime.now().millisecondsSinceEpoch}_$pickedFileName'),
                                            contentType: StorageService.detectContentType(pickedFileName),
                                          );
                                    } catch (e) {
                                      debugPrint('[Upload] Gagal unggah ke storage: $e');
                                      if (kIsWeb) {
                                        throw Exception('Gagal mengunggah berkas ke cloud storage: $e');
                                      }
                                    }
                                  }

                                  final formattedSize = _formatFileSize(pickedFileBytes > 0 ? pickedFileBytes : 1024 * 350);
                                  final newDoc = _DocumentData(
                                    id: 'doc_contract_${DateTime.now().millisecondsSinceEpoch}',
                                    name: docTitle,
                                    type: detectedType,
                                    sizeBytes: pickedFileBytes,
                                    sizeFormatted: formattedSize,
                                    uploadDate: DateTime.now(),
                                    localPath: savedPath,
                                    remoteUrl: remoteUrl,
                                  );

                                  final targetFolder = _folders[selectedFolderIdx];
                                  setState(() {
                                    targetFolder.documents.add(newDoc);
                                    targetFolder.isExpanded = true;
                                    _saveToProvider();
                                  });

                                  try {
                                    timeline.logEvent(
                                      actorName: _actorName,
                                      actorRole: _actorRole,
                                      actionType: 'UPLOAD',
                                      entityType: 'DOKUMEN',
                                      id: 'timeline_doc_contract_${contract.id}_${newDoc.id}',
                                      contractId: contract.id,
                                      contractName: contract.namaKontrak,
                                      dinasName: contract.instansiDinas.isNotEmpty
                                          ? contract.instansiDinas.first
                                          : 'DPU-PR Kab. Purbalingga',
                                      title: 'Unggah Dokumen Kontrak: $docTitle',
                                      description: 'Dokumen $docTitle ($detectedType, $formattedSize) berhasil diunggah ke folder "${targetFolder.name}".',
                                      metadata: {'folder': targetFolder.name, 'size': formattedSize, 'type': detectedType},
                                    );
                                  } catch (_) {}

                                  if (mounted) {
                                    nav.pop();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            Icon(Icons.check_circle, color: semantic.onSuccess, size: 20),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Dokumen "$docTitle" berhasil diunggah ke "${targetFolder.name}".',
                                                style: TextStyle(color: semantic.onSuccess),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: semantic.success,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setModalState(() {
                                    isUploading = false;
                                    uploadError = 'Gagal menyimpan dokumen: $e';
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: isUploading
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: colorScheme.onPrimary, strokeWidth: 2))
                            : const Text('Mulai Upload & Simpan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showNeedFolderDialog() {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Folder Belum Tersedia', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Silakan buat folder administrasi terlebih dahulu sebelum mengunggah dokumen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _addFolder();
            },
            child: const Text('Buat Folder'),
          ),
        ],
      ),
    );
  }

  void _deleteDocument(_FolderData folder, _DocumentData doc) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Hapus Dokumen?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Apakah Anda yakin ingin menghapus dokumen "${doc.name}"? File fisik akan dihapus permanen dari penyimpanan perangkat.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: semantic.onDanger,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final timeline = Provider.of<TimelineProvider>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);
              if (doc.localPath != null) {
                try {
                  final f = File(doc.localPath!);
                  if (await f.exists()) await f.delete();
                } catch (_) {}
              }
              setState(() {
                folder.documents.removeWhere((d) => d.id == doc.id);
                _saveToProvider();
              });
              try {
                timeline.logEvent(
                  actorName: _actorName,
                  actorRole: _actorRole,
                  actionType: 'DELETE',
                  entityType: 'DOKUMEN',
                  contractId: contract.id,
                  contractName: contract.namaKontrak,
                  dinasName: contract.instansiDinas.isNotEmpty
                      ? contract.instansiDinas.first
                      : 'DPU-PR Kab. Purbalingga',
                  title: 'Penghapusan Dokumen Kontrak: ${doc.name}',
                  description: 'Dokumen "${doc.name}" telah dihapus dari folder "${folder.name}".',
                );
              } catch (_) {}
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    'Dokumen "${doc.name}" berhasil dihapus.',
                    style: TextStyle(color: semantic.onDanger),
                  ),
                  backgroundColor: semantic.danger,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _previewOrOpenDocument(_DocumentData doc, _FolderData folder, {bool isKonsultan = true}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      doc.type == 'IMG' ? Icons.image : Icons.description,
                      color: colorScheme.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doc.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: colorScheme.onSurface)),
                        const SizedBox(height: 2),
                        Text(
                          '${doc.type} • ${doc.sizeFormatted.isNotEmpty ? doc.sizeFormatted : "1.2 MB"} • Folder ${folder.name}',
                          style: TextStyle(fontSize: 12, color: semantic.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.calendar_today_outlined, size: 20, color: semantic.textSecondary),
                title: Text('Waktu Unggah', style: TextStyle(fontSize: 13, color: semantic.textSecondary)),
                trailing: Text(
                  DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(doc.uploadDate),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.storage_outlined, size: 20, color: semantic.textSecondary),
                title: Text('Status File Fisik', style: TextStyle(fontSize: 13, color: semantic.textSecondary)),
                trailing: Text(
                  !kIsWeb && doc.localPath != null && File(doc.localPath!).existsSync()
                      ? 'Tersimpan Offline'
                      : ((doc.remoteUrl ?? '').isNotEmpty
                          ? 'Tersimpan di Cloud'
                          : 'Berkas Tidak Tersedia'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: !kIsWeb && doc.localPath != null && File(doc.localPath!).existsSync()
                        ? semantic.success
                        : ((doc.remoteUrl ?? '').isNotEmpty
                            ? semantic.warning
                            : semantic.danger),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        final resolvedName = resolveDocFileName(doc.name, doc.type, doc.remoteUrl ?? doc.localPath);
                        // Web: buka PDF/gambar langsung di tab baru (viewer bawaan browser),
                        // sedangkan file office/arsip (DOC, DOCX, XLS, XLSX, ZIP) langsung diunduh.
                        if (kIsWeb && (doc.remoteUrl ?? '').isNotEmpty) {
                          if (isPreviewableInBrowser(doc.type, doc.remoteUrl)) {
                            openRemoteInNewTab(doc.remoteUrl!);
                          } else {
                            downloadAndOpenRemote(doc.remoteUrl!, resolvedName).catchError((e) {
                              if (!mounted) return null;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Gagal mengunduh dokumen: $e')),
                              );
                              return null;
                            });
                          }
                          return;
                        }
                        if (doc.type == 'IMG' && doc.localPath != null && File(doc.localPath!).existsSync()) {
                          showDialog(
                            context: context,
                            builder: (dCtx) {
                              final dColorScheme = dCtx.colorScheme;
                              return Dialog(
                                backgroundColor: Colors.transparent,
                                insetPadding: const EdgeInsets.all(12),
                                child: Stack(
                                  alignment: Alignment.topRight,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: InteractiveViewer(
                                        child: Image.file(File(doc.localPath!), fit: BoxFit.contain),
                                      ),
                                    ),
                                    IconButton(
                                      icon: CircleAvatar(
                                        backgroundColor: dColorScheme.surface,
                                        child: Icon(Icons.close, color: dColorScheme.onSurface, size: 20),
                                      ),
                                      onPressed: () => Navigator.pop(dCtx),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        } else if (doc.localPath != null && File(doc.localPath!).existsSync()) {
                          OpenFilex.open(doc.localPath!);
                        } else if ((doc.remoteUrl ?? '').isNotEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Mengunduh dokumen dari penyimpanan awan...'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                          downloadAndOpenRemote(doc.remoteUrl!, resolvedName).catchError((e) {
                            if (!mounted) return null;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal membuka dokumen: $e')),
                            );
                            return null;
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('File fisik dokumen belum tersedia di penyimpanan lokal.')),
                          );
                        }
                      },
                      style: ResponsiveBreakpoints.isDesktop(ctx)
                          ? WebButtonStyles.primary(
                              ctx,
                              size: WebButtonSize.card,
                            )
                          : ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text(
                        'Buka Dokumen',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (isKonsultan) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteDocument(folder, doc);
                      },
                      style: ResponsiveBreakpoints.isDesktop(ctx)
                          ? WebButtonStyles.dangerOutlined(
                              ctx,
                              size: WebButtonSize.card,
                            )
                          : OutlinedButton.styleFrom(
                              side: BorderSide(color: semantic.danger),
                              foregroundColor: semantic.danger,
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addKegiatan() async {
    final live = _resolveLiveContract(listen: false) ?? contract;
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => FormKegiatanScreen(contract: live),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _kegiatans.add(_KegiatanData(data: result));
        _saveToProvider();
      });
      try {
        final timeline = Provider.of<TimelineProvider>(context, listen: false);
        timeline.logEvent(
          actorName: _actorName,
          actorRole: _actorRole,
          actionType: 'CREATE',
          entityType: 'KEGIATAN',
          contractId: contract.id,
          contractName: contract.namaKontrak,
          kegiatanName: result['namaKegiatan'] ?? '',
          kontraktorName: result['kontraktor'] ?? '',
          dinasName: contract.instansiDinas.isNotEmpty
              ? contract.instansiDinas.first
              : 'DPU-PR Kab. Purbalingga',
          title: 'Penetapan Kegiatan: ${result['namaKegiatan']}',
          description: 'Kegiatan ${result['namaKegiatan']} ditambahkan pada kontrak ${contract.namaKontrak}.',
        );
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kegiatan berhasil ditambahkan')),
      );
    }
  }

  Future<void> _editKegiatan(int index) async {
    final live = _resolveLiveContract(listen: false) ?? contract;
    final current = _kegiatans[index];
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => FormKegiatanScreen(
          contract: live,
          initialKegiatan: current.data,
          kegiatanIndex: index,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        if (current.data.containsKey('folders')) {
          result['folders'] = current.data['folders'];
        }
        _kegiatans[index] = _KegiatanData(data: result);
        _saveToProvider();
      });
      try {
        final timeline = Provider.of<TimelineProvider>(context, listen: false);
        timeline.logEvent(
          actorName: _actorName,
          actorRole: _actorRole,
          actionType: 'UPDATE',
          entityType: 'KEGIATAN',
          contractId: contract.id,
          contractName: contract.namaKontrak,
          kegiatanName: result['namaKegiatan'] ?? '',
          kontraktorName: result['kontraktor'] ?? '',
          dinasName: contract.instansiDinas.isNotEmpty
              ? contract.instansiDinas.first
              : 'DPU-PR Kab. Purbalingga',
          title: 'Pembaruan Data Kegiatan: ${result['namaKegiatan']}',
          description: 'Informasi umum kegiatan ${result['namaKegiatan']} diperbarui.',
        );
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kegiatan berhasil diperbarui')),
      );
    }
  }

  void _confirmDeleteKegiatan(int index) {
    final kegiatanName = _kegiatans[index].name;
    final kontraktor = _kegiatans[index].data['kontraktor']?.toString() ?? '';
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Hapus Kegiatan', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Apakah Anda yakin ingin menghapus kegiatan "$kegiatanName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: semantic.onDanger,
            ),
            onPressed: () {
              setState(() {
                _kegiatans.removeAt(index);
                _saveToProvider();
              });
              try {
                final timeline = Provider.of<TimelineProvider>(context, listen: false);
                timeline.logEvent(
                  actorName: _actorName,
                  actorRole: _actorRole,
                  actionType: 'DELETE',
                  entityType: 'KEGIATAN',
                  contractId: contract.id,
                  contractName: contract.namaKontrak,
                  kegiatanName: kegiatanName,
                  kontraktorName: kontraktor,
                  dinasName: contract.instansiDinas.isNotEmpty
                      ? contract.instansiDinas.first
                      : 'DPU-PR Kab. Purbalingga',
                  title: 'Penghapusan Kegiatan: $kegiatanName',
                  description: 'Kegiatan $kegiatanName telah dihapus dari kontrak.',
                );
              } catch (_) {}
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Kegiatan berhasil dihapus')),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showKegiatanOptions(int index) {
    final kegiatan = _kegiatans[index];
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    kegiatan.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const Divider(height: 20),
              ListTile(
                leading: Icon(Icons.edit_outlined, color: colorScheme.primary),
                title: Text(
                  'Edit Kegiatan',
                  style: TextStyle(fontWeight: FontWeight.w600, color: colorScheme.onSurface),
                ),
                onTap: () {
                  Navigator.pop(modalContext);
                  _editKegiatan(index);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: semantic.danger),
                title: Text(
                  'Hapus Kegiatan',
                  style: TextStyle(fontWeight: FontWeight.w600, color: semantic.danger),
                ),
                onTap: () {
                  Navigator.pop(modalContext);
                  _confirmDeleteKegiatan(index);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteContract() {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Hapus Kontrak', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Apakah Anda yakin ingin menghapus kontrak "${contract.namaKontrak}"? Semua data kegiatan terkait akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: semantic.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: semantic.onDanger,
            ),
            onPressed: () async {
              final deletedContract = contract;
              final contractProv = Provider.of<ContractProvider>(context, listen: false);
              final userProf = Provider.of<UserProfileProvider>(context, listen: false);
              final timeline = Provider.of<TimelineProvider>(context, listen: false);
              final nav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);

              final actorName = userProf.namaLengkap.trim().isNotEmpty
                  ? userProf.namaLengkap.trim()
                  : 'CV. Tata Saka Consultant';
              final actorRole = userProf.role.trim().isNotEmpty ? userProf.role.trim() : 'Konsultan';

              try {
                await timeline.logEvent(
                  actorName: actorName,
                  actorRole: actorRole,
                  actionType: 'DELETE',
                  entityType: 'KONTRAK',
                  contractId: deletedContract.id,
                  contractName: deletedContract.namaKontrak,
                  dinasName: deletedContract.instansiDinas.isNotEmpty
                      ? deletedContract.instansiDinas.first
                      : null,
                  title: 'Penghapusan Kontrak: ${deletedContract.namaKontrak}',
                  description: 'Kontrak "${deletedContract.namaKontrak}" beserta seluruh kegiatan dan laporannya telah dihapus dari sistem.',
                );
              } catch (e) {
                debugPrint('Gagal mencatat timeline penghapusan kontrak: $e');
              }
              await contractProv.deleteContract(deletedContract.id);
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              if (GoRouter.maybeOf(context) != null) {
                goBackOrParent(context, '/kontrak');
              } else {
                nav.pop();
              }
              messenger.showSnackBar(
                const SnackBar(content: Text('Kontrak berhasil dihapus')),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contractProvider = Provider.of<ContractProvider>(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    _actorName = UserProfileProvider.actorNameOf(context);
    _actorRole = UserProfileProvider.actorRoleOf(context);
    if (_isContractAvailable) {
      final live = _resolveLiveContract(listen: false);
      if (live != null && !identical(live, _syncedContractRef)) {
        _reloadFromContract(live);
      }
    }

    final inWebShell = WebShellScope.isInside(context);
    if (!_isContractAvailable) {
      if (contractProvider.isLoading) {
        return Scaffold(
          backgroundColor:
              inWebShell ? Colors.transparent : colorScheme.surfaceContainerLowest,
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        backgroundColor:
            inWebShell ? Colors.transparent : colorScheme.surfaceContainerLowest,
        appBar: inWebShell
            ? null
            : AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => goBackOrParent(context, '/kontrak'),
                ),
                title: const Text('Detail Kontrak'),
              ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: semantic.textSecondary),
              const SizedBox(height: 12),
              Text(
                'Data kontrak tidak ditemukan atau belum dimuat.',
                style: TextStyle(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => goBackOrParent(context, '/kontrak'),
                child: const Text('Kembali ke Daftar Kontrak'),
              ),
            ],
          ),
        ),
      );
    }

    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final isKonsultan = userProf?.isKonsultan ?? true;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);

    final headerActions = [
      if (isKonsultan)
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: colorScheme.onSurface),
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outline),
          ),
          onSelected: (value) async {
            if (value == 'edit') {
              final live = _resolveLiveContract(listen: false) ?? contract;
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go('/kontrak/${live.id}/edit', extra: live);
              } else {
                final updated = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TambahKontrakScreen(contractToEdit: live),
                  ),
                );
                if (updated == true && mounted) {
                  setState(() {
                    _reloadFromContract(_resolveLiveContract(listen: false) ?? contract);
                  });
                }
              }
            } else if (value == 'delete') {
              _confirmDeleteContract();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Text('Edit Kontrak', style: TextStyle(fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 20, color: semantic.danger),
                  const SizedBox(width: 12),
                  Text('Hapus Kontrak', style: TextStyle(fontWeight: FontWeight.w600, color: semantic.danger)),
                ],
              ),
            ),
          ],
        ),
    ];

    final tabBarWidget = Container(
      color: colorScheme.surface,
      child: TabBar(
        controller: _tabController,
        labelColor: colorScheme.primary,
        unselectedLabelColor: semantic.textSecondary,
        indicatorColor: colorScheme.primary,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
        tabs: const [
          Tab(text: 'Umum'),
          Tab(text: 'Administrasi'),
        ],
      ),
    );

    final mainBody = Column(
      children: [
        if (inWebShell)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: SakaCenteredContent(
              maxWidth: 1240,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SakaWebPageHeader(
                    title: contract.namaKontrak,
                    subtitle: contract.nomorSpk.isNotEmpty
                        ? 'No. SPK: ${contract.nomorSpk}'
                        : null,
                    padding: const EdgeInsets.only(bottom: 10),
                    actions: headerActions,
                  ),
                  SakaSurfaceCard(
                    padding: EdgeInsets.zero,
                    borderRadius: 12,
                    child: TabBar(
                      controller: _tabController,
                      labelColor: colorScheme.primary,
                      unselectedLabelColor: semantic.textSecondary,
                      indicatorColor: colorScheme.primary,
                      dividerColor: Colors.transparent,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      tabs: const [
                        Tab(text: 'Umum'),
                        Tab(text: 'Administrasi'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (isDesktop || widget.isEmbedded) ...[
          tabBarWidget,
          Divider(height: 1, thickness: 1, color: colorScheme.outline),
        ],
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUmumTab(),
              _buildAdministrasiTab(),
            ],
          ),
        ),
      ],
    );

    final fab = (_tabController.index == 1 && isKonsultan)
        ? FloatingActionButton(
            onPressed: _addFolder,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            child: const Icon(Icons.add),
          )
        : null;

    if (inWebShell) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: fab,
        body: mainBody,
      );
    }

    if (widget.isEmbedded) {
      return mainBody;
    }

    if (isDesktop) {
      return WebDashboardLayout(
        title: 'Detail Kontrak: ${contract.namaKontrak}',
        activeMenu: 'kontrak',
        showBackButton: true,
        onBack: () => goBackOrParent(context, '/kontrak'),
        onMenuSelected: (menuKey) =>
            goTopLevelRoute(context, WebDashboardLayout.routeForMenu(menuKey)),
        actions: headerActions,
        floatingActionButton: fab,
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackOrParent(context, '/kontrak'),
        ),
        title: Text(
          'Detail Kontrak',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: headerActions,
        bottom: TabBar(
          controller: _tabController,
          labelColor: colorScheme.primary,
          unselectedLabelColor: semantic.textSecondary,
          indicatorColor: colorScheme.primary,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.tab,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Umum'),
            Tab(text: 'Administrasi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUmumTab(),
          _buildAdministrasiTab(),
        ],
      ),
      floatingActionButton: fab,
    );
  }

  Widget _buildUmumTab() {
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final isKonsultan = userProf?.isKonsultan ?? true;
    final contract = _resolveLiveContract(listen: true) ?? this.contract;
    if (!identical(contract, _syncedContractRef)) {
      _reloadFromContract(contract);
    }
    // Kontraktor hanya melihat kegiatan yang ditugaskan kepadanya. Indeks asli
    // tetap dipakai supaya navigasi ke detail kegiatan tidak salah sasaran.
    final profile = userProf;
    final List<MapEntry<int, _KegiatanData>> kegiatanEntries = [];
    for (final entry in _kegiatans.asMap().entries) {
      if (profile != null &&
          profile.isKontraktor &&
          !ContractAccess.kegiatanOwnedByKontraktor(
            entry.value.data,
            contractorUid: profile.uid,
            fullName: profile.namaLengkap,
            companyOrAgency: profile.companyOrAgency,
            username: profile.username,
          )) {
        continue;
      }
      kegiatanEntries.add(entry);
    }

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: SakaCenteredContent(
        maxWidth: 1240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Header Kontrak
            SakaSurfaceCard(
              padding: const EdgeInsets.all(22),
              accentTopColor: contract.status == 'Selesai'
                  ? semantic.success
                  : colorScheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SakaStatusBadge(
                        label: contract.status == 'Selesai' ? 'Selesai' : 'Progres',
                        foregroundColor: semantic.success,
                        backgroundColor: semantic.successContainer,
                        showDot: true,
                      ),
                      if (contract.jenisKegiatan.isNotEmpty)
                        SakaStatusBadge(
                          label: contract.jenisKegiatan,
                          foregroundColor: colorScheme.primary,
                          backgroundColor: colorScheme.primaryContainer,
                          icon: Icons.engineering_outlined,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    contract.namaKontrak,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                      letterSpacing: -0.3,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 20,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.description_outlined, size: 16, color: semantic.textSecondary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'SPK: ${contract.nomorSpk.isNotEmpty ? contract.nomorSpk : '-'}',
                              style: TextStyle(color: semantic.textSecondary, fontSize: 13.5),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 16, color: semantic.textSecondary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Mulai SPK: ${contract.tglMulaiSpk.isNotEmpty ? contract.tglMulaiSpk : '-'}',
                              style: TextStyle(color: semantic.textSecondary, fontSize: 13.5),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.assignment_outlined, size: 16, color: semantic.textSecondary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'SPMK: ${contract.nomorSpmk.isNotEmpty ? contract.nomorSpmk : '-'}',
                              style: TextStyle(color: semantic.textSecondary, fontSize: 13.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.7)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mulai SPMK', style: TextStyle(color: semantic.textSecondary, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              contract.tglMulaiSpmk.isNotEmpty ? contract.tglMulaiSpmk : '-',
                              style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.onSurface, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Selesai SPMK', style: TextStyle(color: semantic.textSecondary, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(
                              contract.tglSelesaiSpmk.isNotEmpty ? contract.tglSelesaiSpmk : '-',
                              style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.onSurface, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Spesifikasi Kontrak
            const SakaSectionHeader(
              title: 'Spesifikasi Kontrak',
              icon: Icons.fact_check_outlined,
            ),
            const SizedBox(height: 14),
            SakaSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSpecItem('Tipe Kontrak', contract.jenisKegiatan),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem('Instansi Jasa', contract.instansiDinas.isNotEmpty ? contract.instansiDinas.join(', ') : '-'),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem(
                    'Nilai Kontrak',
                    contract.nilaiKontrak.isNotEmpty
                        ? (contract.nilaiKontrak.startsWith('Rp')
                            ? contract.nilaiKontrak
                            : 'Rp ${contract.nilaiKontrak}')
                        : '-',
                  ),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem('Masa Pelaksanaan', '${contract.hariKalender} Hari Kalender'),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem('Sumber Dana', contract.sumberDana),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem('Konsultan Pengawas', 'CV. Tata Saka Konsultan'),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  _buildSpecItem('Deskripsi', contract.deskripsi),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Struktur Personel Konsultan (Tepat di bawah Spesifikasi Kontrak)
            const SakaSectionHeader(
              title: 'Struktur Personel Konsultan',
              icon: Icons.groups_outlined,
            ),
            const SizedBox(height: 14),
            SakaSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSpecItem(
                    'Site Engineer',
                    contract.siteEngineer.isNotEmpty ? contract.siteEngineer : '-',
                  ),
                  Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  if (contract.inspektors.isNotEmpty) ...[
                    for (int i = 0; i < contract.inspektors.length; i++) ...[
                      _buildSpecItem(
                        contract.inspektors.length > 1 ? 'Inspektor ${i + 1}' : 'Inspektor',
                        contract.inspektors[i],
                      ),
                      Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                    ],
                  ] else ...[
                    _buildSpecItem('Inspektor', '-'),
                    Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                  ],
                  _buildSpecItem(
                    'Administrasi',
                    contract.administrasi.isNotEmpty ? contract.administrasi : '-',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

          // Kegiatan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Kegiatan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${kegiatanEntries.length}',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              if (isKonsultan)
                if (ResponsiveBreakpoints.isDesktop(context))
                  WebActionButton(
                    label: 'Tambah',
                    icon: Icons.add,
                    variant: WebButtonVariant.accentOutlined,
                    size: WebButtonSize.toolbar,
                    onPressed: _addKegiatan,
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _addKegiatan,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add,
                                size: 16,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tambah',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 16),
          if (kegiatanEntries.isEmpty)
            SakaSurfaceCard(
              padding: const EdgeInsets.all(24),
              backgroundColor: semantic.surfaceVariant,
              child: Text(
                isKonsultan
                    ? 'Belum ada kegiatan yang didaftarkan pada kontrak ini.\nTekan "+ Tambah" untuk menambahkan kegiatan.'
                    : (profile?.isKontraktor ?? false)
                        ? 'Belum ada kegiatan yang ditugaskan kepada akun Anda pada kontrak ini.'
                        : 'Belum ada kegiatan yang didaftarkan pada kontrak ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: semantic.textSecondary, height: 1.45),
              ),
            )
          else
            ...kegiatanEntries.map((entry) => _buildKegiatanItem(entry.value, entry.key, isKonsultan: isKonsultan)),
            
          const SizedBox(height: 40),
        ],
      ),
    ),
    );
  }

  Widget _buildKegiatanItem(_KegiatanData kegiatan, int index, {bool isKonsultan = true}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final liveContract = _resolveLiveContract(listen: false) ?? contract;
    final Map<String, dynamic> liveKegMap =
        (index >= 0 && index < liveContract.kegiatans.length)
            ? liveContract.kegiatans[index]
            : kegiatan.data;
    final double kegProgress = ProgressCalculator.calculateKegiatanProgress(
      liveKegMap,
      contract: liveContract,
    );

    return SakaSurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      enableHover: true,
      accentTopColor: kegProgress > 0 ? semantic.success : colorScheme.primary,
      onLongPress: isKonsultan ? () => _showKegiatanOptions(index) : null,
      onTap: () async {
        final live = _resolveLiveContract(listen: false) ?? contract;
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          router.go(
            '/kontrak/${live.id}/kegiatan/$index',
            extra: live,
          );
          return;
        }
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailKegiatanScreen(
              contract: live,
              kegiatanIndex: index,
            ),
          ),
        );
        // Refresh on return in case they edited anything inside
        if (mounted) {
          setState(() {
            _reloadFromContract(_resolveLiveContract(listen: false) ?? contract);
          });
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.work_outline, color: colorScheme.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kegiatan.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                    fontSize: 15.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: semantic.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        kegiatan.lokasi,
                        style: TextStyle(color: semantic.textSecondary, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.person_outline, size: 14, color: semantic.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Kontraktor: ${kegiatan.kontraktor}',
                        style: TextStyle(color: semantic.textSecondary, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                if (kegiatan.nilaiKontrak.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SakaStatusBadge(
                    label: kegiatan.nilaiKontrak,
                    foregroundColor: semantic.success,
                    backgroundColor: semantic.successContainer,
                    icon: Icons.monetization_on_outlined,
                    fontSize: 11,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (kegProgress / 100.0).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: semantic.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            kegProgress > 0
                                ? semantic.success
                                : colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${kegProgress.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isKonsultan)
            IconButton(
              icon: Icon(Icons.more_vert, color: semantic.textSecondary, size: 20),
              splashRadius: 20,
              onPressed: () => _showKegiatanOptions(index),
            ),
        ],
      ),
    );
  }

  Widget _buildSpecItem(String label, String value) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: semantic.textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildAdministrasiTab() {
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final isKonsultan = userProf?.isKonsultan ?? true;
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: SakaCenteredContent(
        maxWidth: 1240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SakaSectionHeader(
              title: 'Folder Administrasi',
              icon: Icons.folder_copy_outlined,
            ),
            const SizedBox(height: 16),
            if (_folders.isEmpty)
              SakaSurfaceCard(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: semantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.folder_open_outlined, size: 36, color: semantic.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Belum Ada Folder Dokumen Kontrak',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Folder administrasi bersih tanpa default. Tambah folder baru untuk mengelola berkas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: semantic.textSecondary),
                    ),
                    if (isKonsultan) ...[
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _addFolder,
                        icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                        label: const Text('Buat Folder Baru'),
                        style: ResponsiveBreakpoints.isDesktop(context)
                            ? WebButtonStyles.primary(
                                context,
                                size: WebButtonSize.card,
                              )
                            : ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: colorScheme.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ..._folders.asMap().entries.map((entry) {
              int index = entry.key;
              _FolderData folder = entry.value;
              return _buildFolderItem(folder, index, isKonsultan: isKonsultan);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderItem(_FolderData folder, int index, {bool isKonsultan = true}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    return GestureDetector(
      onTap: () {
        setState(() {
          folder.isExpanded = !folder.isExpanded;
          _saveToProvider();
        });
      },
      onLongPressStart: isKonsultan ? (details) {
        showMenu(
          context: context,
          color: colorScheme.surface,
          position: RelativeRect.fromLTRB(
            details.globalPosition.dx,
            details.globalPosition.dy,
            details.globalPosition.dx,
            details.globalPosition.dy,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outline),
          ),
          items: [
            PopupMenuItem(
              value: 'upload',
              child: Row(
                children: [
                  Icon(Icons.upload_file, color: colorScheme.primary, size: 20),
                  const SizedBox(width: 12),
                  Text('Upload Dokumen', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, color: colorScheme.onSurface, size: 20),
                  const SizedBox(width: 12),
                  Text('Ubah Nama', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: semantic.danger, size: 20),
                  const SizedBox(width: 12),
                  Text('Hapus Folder', style: TextStyle(fontWeight: FontWeight.bold, color: semantic.danger)),
                ],
              ),
            ),
          ],
        ).then((value) {
          if (value == 'delete') {
            _deleteFolder(index);
          } else if (value == 'edit') {
            _editFolder(index);
          } else if (value == 'upload') {
            _uploadDocument(index);
          }
        });
      } : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: folder.isExpanded ? colorScheme.primary : colorScheme.outline, width: folder.isExpanded ? 1.5 : 1),
          boxShadow: (!isDark && folder.isExpanded)
            ? [BoxShadow(color: colorScheme.primary.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))]
            : const [],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: folder.isExpanded ? colorScheme.primaryContainer : semantic.surfaceVariant,
                borderRadius: folder.isExpanded 
                  ? const BorderRadius.vertical(top: Radius.circular(15))
                  : BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Icon(Icons.folder, color: semantic.warning, size: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          folder.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: folder.isExpanded ? colorScheme.primary : colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${folder.documents.length} File',
                          style: TextStyle(
                            color: folder.isExpanded ? colorScheme.primary.withValues(alpha: 0.8) : semantic.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isKonsultan)
                    IconButton(
                      icon: Icon(Icons.add_circle_outline, color: colorScheme.primary, size: 22),
                      tooltip: 'Upload Dokumen',
                      onPressed: () => _uploadDocument(index),
                    ),
                  Icon(
                    folder.isExpanded ? Icons.keyboard_arrow_down : Icons.chevron_right, 
                    color: folder.isExpanded ? colorScheme.primary : semantic.textSecondary
                  ),
                ],
              ),
            ),
            
            // Expanded Content
            if (folder.isExpanded)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isKonsultan)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: OutlinedButton.icon(
                          onPressed: () => _uploadDocument(index),
                          icon: const Icon(Icons.upload_file, size: 16),
                          label: const Text('Upload Dokumen ke Folder Ini'),
                          style: ResponsiveBreakpoints.isDesktop(context)
                              ? WebButtonStyles.accentOutlined(
                                  context,
                                  size: WebButtonSize.toolbar,
                                )
                              : OutlinedButton.styleFrom(
                                  foregroundColor: colorScheme.primary,
                                  side: BorderSide(color: colorScheme.primary),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                        ),
                      ),
                    if (folder.documents.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Belum ada dokumen di folder ini',
                            style: TextStyle(color: semantic.textSecondary, fontStyle: FontStyle.italic),
                          ),
                        ),
                      )
                    else
                      ...folder.documents.map((doc) => _buildDocItem(doc, folder, isKonsultan: isKonsultan)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocItem(_DocumentData doc, _FolderData folder, {bool isKonsultan = true}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    IconData iconData;
    Color iconColor;

    switch (doc.type.toUpperCase()) {
      case 'PDF':
        iconData = Icons.picture_as_pdf;
        iconColor = semantic.danger;
        break;
      case 'IMG':
      case 'JPG':
      case 'JPEG':
      case 'PNG':
        iconData = Icons.image;
        iconColor = semantic.accent;
        break;
      case 'DOC':
      case 'DOCX':
        iconData = Icons.description;
        iconColor = colorScheme.primary;
        break;
      case 'XLS':
      case 'XLSX':
        iconData = Icons.table_chart;
        iconColor = semantic.success;
        break;
      default:
        iconData = Icons.insert_drive_file;
        iconColor = semantic.textSecondary;
    }

    final dateStr = DateFormat('d MMM yyyy', 'id_ID').format(doc.uploadDate);

    return InkWell(
      onTap: () => _previewOrOpenDocument(doc, folder, isKonsultan: isKonsultan),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(iconData, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface, fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${doc.type} • ${doc.sizeFormatted.isNotEmpty ? doc.sizeFormatted : "1.2 MB"} • $dateStr',
                    style: TextStyle(color: semantic.textSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            if (isKonsultan)
              IconButton(
                icon: Icon(Icons.delete_outline, color: semantic.danger, size: 20),
                tooltip: 'Hapus Dokumen',
                onPressed: () => _deleteDocument(folder, doc),
              ),
            IconButton(
              icon: Icon(Icons.open_in_new, color: colorScheme.primary, size: 19),
              tooltip: 'Buka Dokumen',
              onPressed: () => _previewOrOpenDocument(doc, folder, isKonsultan: isKonsultan),
            ),
          ],
        ),
      ),
    );
  }
}
