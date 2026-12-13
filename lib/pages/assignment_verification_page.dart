import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/widgets/assignment_progress_ladder.dart';
import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../services/assignment_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class AssignmentVerificationPage extends StatefulWidget {
  const AssignmentVerificationPage({super.key});

  @override
  State<AssignmentVerificationPage> createState() => _AssignmentVerificationPageState();
}

class _AssignmentVerificationPageState extends State<AssignmentVerificationPage> {
  final AssignmentApi _api = AssignmentApi();
  late Future<List<Assignment>> _pendingFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _pendingFuture = _api
        .getPendingVerification(CurrentUser.personnelId!)
        .then((list) => list.map((j) => Assignment.fromJson(j as Map<String, dynamic>)).toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _pendingFuture;
  }

Future<void> _decide(Assignment a, bool approve, String notes) async {
  String? reason;

  if (!approve) {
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
              if (controller.text.trim().isEmpty) return;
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
      title: 'Apakah Anda yakin ingin memverifikasi tugas ini?',
      message: 'Tugas "${a.title}" akan ditandai sebagai terverifikasi.',
      confirmLabel: 'Ya, Verifikasi',
      danger: false,
    );
    if (!confirmed) return;
  }

  try {
    if (approve) {
      await _api.verify(a.assignmentId, personnelId: CurrentUser.personnelId!);
    } else {
      await _api.reject(a.assignmentId, personnelId: CurrentUser.personnelId!, reason: reason);
    }
    if (mounted) await showResultDialog(context, success: true, message: 'Tugas "${a.title}" berhasil diproses.');
    _refresh();
  } catch (e) {
    if (mounted) await showResultDialog(context, success: false, message: 'Terjadi kesalahan saat memproses permintaan.\n$e');
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Penugasan')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Assignment>>(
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
                Center(child: Text('Tidak ada tugas yang menunggu verifikasi.')),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: pending.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _VerificationCard(
                assignment: pending[index],
                onDecide: (approve, notes) => _decide(pending[index], approve, notes),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VerificationCard extends StatefulWidget {
  final Assignment assignment;
  final void Function(bool approve, String notes) onDecide;
  const _VerificationCard({required this.assignment, required this.onDecide});

  @override
  State<_VerificationCard> createState() => _VerificationCardState();
}

class _VerificationCardState extends State<_VerificationCard> {
  final _notesController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final a = widget.assignment;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            if (a.description != null && a.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(a.description!, style: const TextStyle(fontSize: 13)),
            ],
            const SizedBox(height: 10),
AssignmentProgressLadder(status: a.status),
            if (a.completionProofRequired) ...[
              const SizedBox(height: 10),
              if (a.completionProof != null && a.completionProof!.isNotEmpty)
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
                      height: 140, width: double.infinity, fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 60, alignment: Alignment.center, color: Colors.black12,
                        child: const Text('Gagal memuat bukti', style: TextStyle(fontSize: 11, color: kDangerColor)),
                      ),
                    ),
                  ),
                )
              else
                const Row(children: [
                  Icon(Icons.warning_amber, size: 16, color: kDangerColor),
                  SizedBox(width: 4),
                  Text('(bukti tidak ditemukan)', style: TextStyle(fontSize: 11, color: kDangerColor)),
                ]),
            ],
            const SizedBox(height: 14),
            // const Text('Catatan / Alasan (Opsional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            // const SizedBox(height: 4),
            // TextField(
            //   controller: _notesController,
            //   maxLines: 3,
            //   decoration: const InputDecoration(hintText: 'Masukkan catatan atau alasan...'),
            // ),
            // const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: kDangerColor),
                  onPressed: () => widget.onDecide(false, _notesController.text),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => widget.onDecide(true, _notesController.text),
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