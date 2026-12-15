
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/submission.dart';
import '../services/submission_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class MasterAllPendingPage extends StatefulWidget {
  const MasterAllPendingPage({super.key});

  @override
  State<MasterAllPendingPage> createState() =>
      _MasterAllPendingPageState();
}

class _MasterAllPendingPageState extends State<MasterAllPendingPage> {
  final SubmissionApi _api = SubmissionApi();
  late Future<List<Submission>> _allPendingFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _allPendingFuture = _api.getAllPending().then(
          (list) => list
              .map((j) =>
                  Submission.fromJson(j as Map<String, dynamic>))
              .toList(),
        );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _allPendingFuture;
  }

  Future<void> _decide(
    Submission s,
    String decision,
    bool isOverride,
  ) async {
    String? reason;

    // Require a rejection reason before confirmation.
    if (decision == 'Rejected') {
      reason = await _askRejectionReason();

      if (reason == null || reason.trim().isEmpty) return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: decision == 'Approved'
          ? 'Setujui pengajuan ini sebagai Master?'
          : 'Tolak pengajuan ini sebagai Master?',
      message: isOverride
          ? 'Keputusan ini akan diterapkan sebagai Override, melewati tahap persetujuan normal.'
          : 'Keputusan akan diproses sesuai tahap berjalan.',
      confirmLabel:
          decision == 'Approved' ? 'Ya, Setujui' : 'Ya, Tolak',
      danger: decision != 'Approved',
    );

    if (!confirmed) return;

    try {
      await _api.submitDecision(
        submissionId: s.submissionId,
        decision: decision,
        personnelId: CurrentUser.personnelId!,
        isOverride: isOverride,
        reason: reason,
      );

      if (!mounted) return;

      await showResultDialog(
        context,
        success: true,
        message: 'Pengajuan berhasil diproses.',
      );

      if (mounted) _refresh();
    } on DioException catch (e) {
      final data = e.response?.data;
      String? message;

      if (data is Map) {
        final messages = data['messages'];

        if (messages is Map && messages['error'] != null) {
          message = messages['error'].toString();
        } else if (data['message'] != null) {
          message = data['message'].toString();
        }
      }

      message ??= e.message ?? 'Something went wrong';

      if (mounted) {
        await showResultDialog(
          context,
          success: false,
          message: message,
        );
      }
    } catch (e) {
      if (mounted) {
        await showResultDialog(
          context,
          success: false,
          message: '$e',
        );
      }
    }
  }

  Future<String?> _askRejectionReason() async {
    final controller = TextEditingController();
    String? errorText;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Alasan Penolakan'),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Masukkan alasan penolakan...',
                  border: const OutlineInputBorder(),
                  errorText: errorText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kDangerColor,
                  ),
                  onPressed: () {
                    if (controller.text.trim().isEmpty) {
                      setDialogState(() {
                        errorText = 'Alasan penolakan wajib diisi';
                      });
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      controller.text.trim(),
                    );
                  },
                  child: const Text('Lanjutkan'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Pengajuan Pending (Master)'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Submission>>(
          future: _allPendingFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return ListView(
                children: const [
                  SizedBox(height: 100),
                  Center(
                    child: Text('Gagal memuat pengajuan.'),
                  ),
                ],
              );
            }

            final items = snapshot.data ?? [];

            if (items.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 100),
                  Center(
                    child: Text('Tidak ada pengajuan Pending.'),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _OverrideCard(
                  submission: items[index],
                  onDecide: _decide,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _OverrideCard extends StatefulWidget {
  final Submission submission;
  final void Function(Submission, String, bool) onDecide;

  const _OverrideCard({
    required this.submission,
    required this.onDecide,
  });

  @override
  State<_OverrideCard> createState() => _OverrideCardState();
}

class _OverrideCardState extends State<_OverrideCard> {
  bool _isOverride = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.submission;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Tahap ${s.currentStep}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              secondary: const Icon(
                Icons.security,
                color: Colors.purple,
                size: 20,
              ),
              title: const Text(
                'Override (lewati pengecekan tahap)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _isOverride,
              onChanged: (v) {
                setState(() => _isOverride = v);
              },
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kDangerColor,
                    ),
                    onPressed: () => widget.onDecide(
                      s,
                      'Rejected',
                      _isOverride,
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => widget.onDecide(
                      s,
                      'Approved',
                      _isOverride,
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
