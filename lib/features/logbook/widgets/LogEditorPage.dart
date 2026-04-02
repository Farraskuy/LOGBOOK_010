import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:logbook_010/features/auth/models/user_model.dart';
import 'package:logbook_010/features/logbook/models/log_model.dart';
import 'package:logbook_010/features/logbook/log_controller.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo_dart;

class LogEditorPage extends StatefulWidget {
  final LogModel? log;
  final int? index;
  final LogController controller;
  final UserModel currentUser;

  const LogEditorPage({
    super.key,
    this.log,
    this.index,
    required this.controller,
    required this.currentUser,
  });

  @override
  State<LogEditorPage> createState() => _LogEditorPageState();
}

class _LogEditorPageState extends State<LogEditorPage> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.log?.title ?? '');
    _descController = TextEditingController(
      text: widget.log?.description ?? '',
    );
    _selectedCategory = widget.log?.category ?? Category.kuliah.name;

    // TAMBAHKAN INI: Listener agar Pratinjau terupdate otomatis
    _descController.addListener(() {
      setState(() {});
    });
  }

  void _save() {
    if (widget.log == null) {
      // Tambah Baru
      widget.controller.addLog(
        _titleController.text,
        _descController.text,
        _selectedCategory,
      );
    } else {
      // Update
      widget.controller.updateLog(
        widget.index!,
        _titleController.text,
        _descController.text,
        _selectedCategory,
      );
    }
    Navigator.pop(context);
  }

  void _showAddCollaboratorModal(BuildContext context) {
    if (widget.log == null) return; // Seharusnya tombol disembunyikan jika null
    final TextEditingController collaboratorController =
        TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text("Tambah Kolaborator"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: collaboratorController,
                    decoration: InputDecoration(
                      labelText: "Username Kolaborator",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 16.0),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          final username = collaboratorController.text.trim();
                          if (username.isEmpty) return;

                          // Cegah menambahkan diri sendiri
                          if (username == widget.currentUser.username) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tidak dapat menambahkan diri sendiri',
                                ),
                                backgroundColor: Colors.orange,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isLoading = true);

                          try {
                            final userResult = await MongoService().fetch(
                              'users',
                              mongo_dart.where.eq('username', username),
                            );

                            if (userResult.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Username tidak ditemukan'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            } else {
                              final collabsData = userResult.first;
                              final collabId =
                                  collabsData['_id'] as mongo_dart.ObjectId;

                              // Cek apakah sudah ada di teamIDs
                              if (widget.log!.teamIDs.contains(collabId)) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '$username sudah menjadi kolaborator',
                                    ),
                                    backgroundColor: Colors.orange,
                                  ),
                                );
                              } else {
                                // Tambahkan dan update
                                final currentTeamIDs =
                                    List<mongo_dart.ObjectId>.from(
                                      widget.log!.teamIDs,
                                    );
                                currentTeamIDs.add(collabId);

                                // Update log di backend lokal menggunakan _save logic yang sudah dimodifikasi
                                // Untuk simplisitas saat init modal ini, kita gunakan fungsi controller
                                widget.log!.teamIDs.add(collabId);
                                widget.controller.updateLog(
                                  widget.index!,
                                  _titleController.text,
                                  _descController.text,
                                  _selectedCategory,
                                );

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Kolaborator $username berhasil ditambahkan',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                Navigator.pop(
                                  context,
                                ); // Tutup modal hanya jika berhasil
                              }
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Terjadi kesalahan: \$e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setModalState(() => isLoading = false);
                            }
                          }
                        },
                  child: const Text("Tambah"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    // JANGAN LUPA: Bersihkan controller agar tidak memory leak
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.log == null ? "Catatan Baru" : "Edit Catatan"),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Editor"),
              Tab(text: "Pratinjau"),
            ],
          ),
          actions: [IconButton(icon: const Icon(Icons.save), onPressed: _save)],
        ),
        body: TabBarView(
          children: [
            // Tab 1: Editor
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: "Judul"),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(labelText: "Kategori"),
                    items: Category.values
                        .where((c) => c != Category.unknown)
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.name,
                            child: Text(
                              c.name[0].toUpperCase() + c.name.substring(1),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCategory = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: TextField(
                      controller: _descController,
                      maxLines: null,
                      expands: true,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        hintText: "Tulis laporan dengan format Markdown...",
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Tab 2: Markdown Preview
            Markdown(data: _descController.text),
          ],
        ),
        floatingActionButton: widget.log != null
            ? FloatingActionButton(
                heroTag: "btn_add_collaborator_editor",
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                elevation: 4,
                onPressed: () => _showAddCollaboratorModal(context),
                child: const Icon(Icons.person_add),
              )
            : null,
      ),
    );
  }
}
