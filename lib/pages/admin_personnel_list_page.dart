import 'package:blossom_app/widgets/personnel_avatar.dart';
import 'package:blossom_app/widgets/search_bar_field.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/personnel_admin.dart';
import '../services/admin_api.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';
import 'admin_personnel_form_page.dart';

class AdminPersonnelListPage extends StatefulWidget {
  const AdminPersonnelListPage({super.key});

  @override
  State<AdminPersonnelListPage> createState() => _AdminPersonnelListPageState();
}

class _AdminPersonnelListPageState extends State<AdminPersonnelListPage> {
  final AdminApi _api = AdminApi();
  late Future<List<PersonnelAdmin>> _personnelFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _personnelFuture = _api
        .getAllPersonnel()
        .then((list) => list.map((j) => PersonnelAdmin.fromJson(j as Map<String, dynamic>)).toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _personnelFuture;
  }

  Future<void> _deactivate(PersonnelAdmin p) async {
    // Mockup shows this action as "Hapus" (delete) in some contexts, but per
    // the system's immutability design, Personnel are never deleted — only
    // deactivated. This dialog is phrased as a deactivation to match real
    // backend behavior rather than implying data removal.
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apakah Anda yakin ingin menonaktifkan personnel ini?',
      message: 'Personnel "${p.fullName}" akan dinonaktifkan dari sistem. Tindakan ini dapat memengaruhi assignment yang sedang berjalan.',
      confirmLabel: 'Ya, Nonaktifkan',
      danger: true,
    );
    if (!confirmed) return;

    try {
      await _api.deactivatePersonnel(p.personnelId);
      if (mounted) await showResultDialog(context, success: true, message: 'Personnel "${p.fullName}" berhasil dinonaktifkan.');
      _refresh();
    } on DioException catch (e) {
      final message = e.response?.data['messages']?['error'] ?? e.message;
      if (mounted) await showResultDialog(context, success: false, message: '$message');
    } catch (e) {
      if (mounted) await showResultDialog(context, success: false, message: '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Data')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AdminPersonnelFormPage()),
          );
          if (created == true) _refresh();
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daftar Personnel', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SearchBarField(
                  hintText: 'Cari nama atau email...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<PersonnelAdmin>>(
                future: _personnelFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ListView(children: [
                      const SizedBox(height: 100),
                      Center(child: Text('Gagal memuat data.\n${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: kDangerColor))),
                    ]);
                  }
                  var personnel = snapshot.data ?? [];
                  if (_query.isNotEmpty) {
                    personnel = personnel
                        .where((p) => p.fullName.toLowerCase().contains(_query) || p.email.toLowerCase().contains(_query))
                        .toList();
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: personnel.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final p = personnel[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              PersonnelAvatar(picture: p.picture, radius: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                      if (!p.isActive) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: kDangerColor.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
                                          child: const Text('Nonaktif', style: TextStyle(fontSize: 10, color: kDangerColor)),
                                        ),
                                      ],
                                    ]),
                                    const SizedBox(height: 2),
                                    Text('${p.clearanceName} · ${p.email}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    final updated = await Navigator.push<bool>(
                                      context,
                                      MaterialPageRoute(builder: (_) => AdminPersonnelFormPage(existing: p)),
                                    );
                                    if (updated == true) _refresh();
                                  } else if (value == 'deactivate') {
                                    _deactivate(p);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  if (p.isActive)
                                    const PopupMenuItem(value: 'deactivate', child: Text('Nonaktifkan', style: TextStyle(color: kDangerColor))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}