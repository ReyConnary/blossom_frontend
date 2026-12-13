import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/widgets/submission_progress_ladder.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/submission.dart';
import '../services/submission_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class ApprovalPage extends StatefulWidget {
  const ApprovalPage({super.key});

  @override
  State<ApprovalPage> createState() => _ApprovalPageState();
}

class _ApprovalPageState extends State<ApprovalPage> {
  final SubmissionApi _api = SubmissionApi();
  late Future<List<Submission>> _pendingFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _pendingFuture = _api
        .getPendingForPersonnel(CurrentUser.personnelId!)
        .then((list) => list.map((j) => Submission.fromJson(j as Map<String, dynamic>)).toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _pendingFuture;
  }

Future<void> _decide(Submission submission, String decision, bool isOverride) async {
  String? reason;

  if (decision == 'Rejected') {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alasan Penolakan'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Masukkan alasan penolakan (wajib diisi)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return; // block closing without a reason
              Navigator.pop(context, true);
            },
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    reason = controller.text.trim();
  } else {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apakah Anda yakin ingin menyetujui submission ini?',
      message: 'Submission "${submission.title}" akan di-approve dan melanjutkan ke tahap berikutnya.',
      confirmLabel: 'Ya, Setujui',
      danger: false,
    );
    if (!confirmed) return;
  }

  try {
    await _api.submitDecision(
      submissionId: submission.submissionId,
      decision: decision,
      personnelId: CurrentUser.personnelId!,
      isOverride: isOverride,
      reason: reason,
    );
    if (mounted) await showResultDialog(context, success: true, message: 'Submission "${submission.title}" berhasil diproses.');
    _refresh();
  } on DioException catch (e) {
    final message = e.response?.data['messages']?['error'] ?? e.response?.data['message'] ?? e.message;
    if (mounted) await showResultDialog(context, success: false, message: '$message');
  } catch (e) {
    if (mounted) await showResultDialog(context, success: false, message: '$e');
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Submission')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Submission>>(
          future: _pendingFuture,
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
            final pending = snapshot.data ?? [];
            if (pending.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Tidak ada pengajuan yang menunggu persetujuan.')),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: pending.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
itemBuilder: (context, index) => _ApprovalCard(
  submission: pending[index],
  onDecide: (decision, isOverride) => _decide(pending[index], decision, isOverride),
),
            );
          },
        ),
      ),
    );
  }
}

class _ApprovalCard extends StatefulWidget {
  final Submission submission;
  final void Function(String decision, bool isOverride) onDecide;
  const _ApprovalCard({required this.submission, required this.onDecide});

  @override
  State<_ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<_ApprovalCard> {
  bool _isOverride = false;

  @override
  Widget build(BuildContext context) {
    final submission = widget.submission;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.description_outlined, color: kAccentColor),
              const SizedBox(width: 8),
              Expanded(child: Text(submission.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            ]),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.orange.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
              child: const Text('Menunggu Persetujuan', style: TextStyle(fontSize: 11, color: Colors.orange)),
            ),
            const SizedBox(height: 12),
            if (submission.description != null && submission.description!.isNotEmpty) ...[
              const Text('Deskripsi', style: TextStyle(fontSize: 11, color: Colors.black45)),
              Text(submission.description!, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 10),
            ],
            const Text('Tahap Saat Ini', style: TextStyle(fontSize: 11, color: Colors.black45)),
            const SizedBox(height: 10),
            SubmissionProgressLadder(submission: submission),
            if (submission.proof != null && submission.proof!.isNotEmpty) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (context) => Dialog(
                    child: InteractiveViewer(
                      child: Image.network('$kApiBaseUrl/uploads/submissions/${submission.proof!.split('/').last}'),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    '$kApiBaseUrl/uploads/submissions/${submission.proof!.split('/').last}',
                    height: 120, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 60, alignment: Alignment.center, color: Colors.black12,
                      child: const Text('Gagal memuat bukti', style: TextStyle(fontSize: 11, color: kDangerColor)),
                    ),
                  ),
                ),
              ),
            ],
            if (CurrentUser.isMaster) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.purple.withOpacity(0.2)),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Override (lewati pengecekan tahap)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                    'Sebagai Master, Anda dapat memutuskan pengajuan ini meskipun bukan tahap Anda',
                    style: TextStyle(fontSize: 10),
                  ),
                  value: _isOverride,
                  onChanged: (v) => setState(() => _isOverride = v),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: kDangerColor),
                  onPressed: () => widget.onDecide('Rejected', _isOverride),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => widget.onDecide('Approved', _isOverride),
                  child: const Text('Approve'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}