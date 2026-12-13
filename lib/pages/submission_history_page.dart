import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/services/excel_export_service.dart';
import 'package:blossom_app/widgets/submission_progress_ladder.dart';
import 'package:blossom_app/widgets/submission_reject_reason.dart';
import 'package:flutter/material.dart';
import '../models/submission.dart';
import '../services/submission_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/status_badge.dart';

class SubmissionHistoryPage extends StatefulWidget {
  const SubmissionHistoryPage({super.key});

  @override
  State<SubmissionHistoryPage> createState() => _SubmissionHistoryPageState();
}

class _SubmissionHistoryPageState extends State<SubmissionHistoryPage> {
  final SubmissionApi _api = SubmissionApi();
  late Future<List<Submission>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

void _load() {
  _historyFuture = _api
      .getDecidedBy(CurrentUser.personnelId!)
      .then((list) => list.map((j) => Submission.fromJson(j as Map<String, dynamic>)).toList())
      .then((items) {
        items.sort((a, b) {
          final da = DateTime.tryParse(a.dateCreated) ?? DateTime(2000);
          final db = DateTime.tryParse(b.dateCreated) ?? DateTime(2000);
          return db.compareTo(da);
        });
        return items;
      });
}

List<Submission> _sorted(List<Submission> items) {
  final active = items.where((s) => s.status == SubmissionStatus.pending).toList();
  final terminal = items.where((s) => s.status != SubmissionStatus.pending).toList();

  int byDateDesc(Submission a, Submission b) {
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
        child: FutureBuilder<List<Submission>>(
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
            final submissions = snapshot.data ?? [];
            if (submissions.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Belum pernah memutuskan pengajuan apapun.')),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: submissions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final s = submissions[index];
                final info = _statusInfo(s.status);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.description_outlined, size: 18, color: kAccentColor),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                          StatusBadge(label: info.label, color: info.color),
                        ]),
                        const SizedBox(height: 8),
SubmissionProgressLadder(submission: s),
                        if (s.proof != null && s.proof!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => showDialog(
                              context: context,
                              builder: (context) => Dialog(
                                child: InteractiveViewer(
                                  child: Image.network('$kApiBaseUrl/uploads/submissions/${s.proof!.split('/').last}'),
                                ),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                '$kApiBaseUrl/uploads/submissions/${s.proof!.split('/').last}',
                                height: 100, width: double.infinity, fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ],
                        if (s.status == SubmissionStatus.rejected)
  SubmissionRejectReason(submissionId: s.submissionId),
                        const SizedBox(height: 8),
                        Text(
                          s.status == SubmissionStatus.pending
                              ? 'Saat ini di tahap ${s.currentStep} — masih berjalan'
                              : 'Selesai pada ${s.dateFinished ?? s.dateCreated}',
                          style: const TextStyle(fontSize: 11, color: Colors.black45),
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
    );
  }

  ({String label, Color color}) _statusInfo(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.pending: return (label: 'Menunggu', color: Colors.orange);
      case SubmissionStatus.approved: return (label: 'Disetujui', color: kSuccessColor);
      case SubmissionStatus.rejected: return (label: 'Ditolak', color: kDangerColor);
    }
  }

  Future<void> _exportExcel() async {
  try {
    final submissions = await _historyFuture;

    if (submissions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diekspor.')),
      );
      return;
    }

    final result =
        await ExcelExportService.exportSubmissions(submissions);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == null
              ? 'Export dibatalkan.'
              : 'Riwayat Pengajuan berhasil diekspor.',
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