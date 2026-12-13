import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/services/excel_export_service.dart';
import 'package:blossom_app/widgets/assignment_progress_ladder.dart';
import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../services/assignment_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/status_badge.dart';

class AssignmentHistoryPage extends StatefulWidget {
  const AssignmentHistoryPage({super.key});

  @override
  State<AssignmentHistoryPage> createState() => _AssignmentHistoryPageState();
}

class _AssignmentHistoryPageState extends State<AssignmentHistoryPage> {
  final AssignmentApi _api = AssignmentApi();
  late Future<List<Assignment>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

void _load() {
  _historyFuture = _api
      .getForIssuer(CurrentUser.personnelId!)
      .then((list) => list.map((j) => Assignment.fromJson(j as Map<String, dynamic>)).toList())
      .then((items) {
        items.sort((a, b) {
          final da = DateTime.tryParse(a.dateCreated) ?? DateTime(2000);
          final db = DateTime.tryParse(b.dateCreated) ?? DateTime(2000);
          return db.compareTo(da);
        });
        return items;
      });
}

List<Assignment> _sorted(List<Assignment> items) {
  final active = items.where((a) => a.status != AssignmentStatus.verified).toList();
  final terminal = items.where((a) => a.status == AssignmentStatus.verified).toList();

  int byDateDesc(Assignment a, Assignment b) {
    final da = DateTime.tryParse(a.dateFinished ?? a.dateCreated) ?? DateTime(2000);
    final db = DateTime.tryParse(b.dateFinished ?? b.dateCreated) ?? DateTime(2000);
    return db.compareTo(da);
  }

  active.sort(byDateDesc);
  terminal.sort(byDateDesc);
  return [...active, ...terminal];
}

  Future<void> _refresh() async {
    setState(_load);
    await _historyFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
appBar: AppBar(
  title: const Text('Riwayat'),
  actions: [
    IconButton(
      tooltip: 'Export Excel',
      icon: const Icon(Icons.file_download_outlined),
      onPressed: _exportExcel,
    ),
  ],
),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Assignment>>(
          future: _historyFuture,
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
            final assignments = snapshot.data ?? [];
            if (assignments.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Belum pernah memberikan tugas apapun.')),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: assignments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final a = assignments[index];
                final info = _statusInfo(a.status);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.checklist_rtl_outlined, size: 18, color: kAccentColor),
                          const SizedBox(width: 8),
                          Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                          StatusBadge(label: info.label, color: info.color),
                        ]),
                        const SizedBox(height: 8),
AssignmentProgressLadder(status: a.status),
                        const SizedBox(height: 8),
                        Text(
                          a.dateFinished != null ? 'Selesai pada ${a.dateFinished}' : 'Dibuat pada ${a.dateCreated} — masih berjalan',
                          style: const TextStyle(fontSize: 11, color: Colors.black45),
                        ),
                        if (a.completionProof != null && a.completionProof!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => showDialog(
                              context: context,
                              builder: (context) => Dialog(
                                child: InteractiveViewer(
                                  child: Image.network('$kApiBaseUrl/uploads/assignments/${a.completionProof!.split('/').last}'),
                                ),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                '$kApiBaseUrl/uploads/assignments/${a.completionProof!.split('/').last}',
                                height: 100, width: double.infinity, fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  ({String label, Color color}) _statusInfo(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned: return (label: 'Ditugaskan', color: Colors.blueGrey);
      case AssignmentStatus.inProgress: return (label: 'Dikerjakan', color: Colors.orange);
      case AssignmentStatus.completed: return (label: 'Menunggu Verifikasi', color: kAccentColor);
      case AssignmentStatus.verified: return (label: 'Terverifikasi', color: kSuccessColor);
      case AssignmentStatus.rejected: return (label: 'Ditolak', color: kDangerColor);
    }
  }

Future<void> _exportExcel() async {
  try {
    final assignments = await _historyFuture;

    if (assignments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diekspor.')),
      );
      return;
    }

    final result =
        await ExcelExportService.exportAssignments(assignments);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == null
              ? 'Export dibatalkan.'
              : 'Riwayat Penugasan berhasil diekspor.',
        ),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal export Excel: $e')),
    );
  }
}

}