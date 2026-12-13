import 'package:blossom_app/widgets/search_bar_field.dart';
import 'package:flutter/material.dart';
import '../models/submission_type_admin.dart';
import '../services/admin_api.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';
import 'admin_submission_type_form_page.dart';

class AdminSubmissionTypeListPage extends StatefulWidget {
  const AdminSubmissionTypeListPage({super.key});

  @override
  State<AdminSubmissionTypeListPage> createState() => _AdminSubmissionTypeListPageState();
}

class _AdminSubmissionTypeListPageState extends State<AdminSubmissionTypeListPage> {
  final AdminApi _api = AdminApi();
  late Future<List<SubmissionTypeAdmin>> _typesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _typesFuture = _api
        .getAllSubmissionTypes()
        .then((list) => list.map((j) => SubmissionTypeAdmin.fromJson(j as Map<String, dynamic>)).toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _typesFuture;
  }

  Future<void> _deactivate(SubmissionTypeAdmin t) async {
    // Mockup's "Hapus" phrasing is matched visually but mapped to the real
    // deactivate endpoint — SubmissionType is never deleted once created,
    // only hidden from future selection, per the immutability design.
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apakah Anda yakin ingin menghapus item ini?',
      message: 'Jenis pengajuan "${t.title}" akan dinonaktifkan dan tidak akan muncul lagi sebagai pilihan baru. Data pengajuan yang sudah ada tetap tersimpan.',
      confirmLabel: 'Ya, Nonaktifkan',
      danger: true,
    );
    if (!confirmed) return;

    try {
      await _api.deactivateSubmissionType(t.submissionTypeId);
      if (mounted) await showResultDialog(context, success: true, message: 'Jenis pengajuan "${t.title}" berhasil dinonaktifkan.');
      _refresh();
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
            MaterialPageRoute(builder: (_) => const AdminSubmissionTypeFormPage()),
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
                const Text('Daftar Submission Type', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SearchBarField(
                  hintText: 'Cari judul...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<SubmissionTypeAdmin>>(
                future: _typesFuture,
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
                  var types = snapshot.data ?? [];
                  if (_query.isNotEmpty) {
                    types = types.where((t) => t.title.toLowerCase().contains(_query)).toList();
                  }
                  if (types.isEmpty) {
                    return ListView(children: const [
                      SizedBox(height: 100),
                      Center(child: Text('Belum ada Jenis Pengajuan.')),
                    ]);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: types.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final t = types[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    if (!t.isActive) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: kDangerColor.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
                                        child: const Text('Nonaktif', style: TextStyle(fontSize: 10, color: kDangerColor)),
                                      ),
                                    ],
                                  ]),
                                  if (t.description != null && t.description!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(t.description!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                  ],
                                ],
                              ),
                            ),
                            if (t.isActive)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: kDangerColor, size: 20),
                                onPressed: () => _deactivate(t),
                              ),
                          ]),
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