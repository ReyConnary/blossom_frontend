
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/assignment.dart';
import '../services/assignment_api.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class MasterAllPendingAssignmentsPage extends StatefulWidget {
  const MasterAllPendingAssignmentsPage({super.key});

  @override
  State<MasterAllPendingAssignmentsPage> createState() =>
      _MasterAllPendingAssignmentsPageState();
}

class _MasterAllPendingAssignmentsPageState
    extends State<MasterAllPendingAssignmentsPage> {
  final AssignmentApi _api = AssignmentApi();

  late Future<List<Assignment>> _assignmentsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _assignmentsFuture = _api.getAllPending().then(
          (list) => list
              .map((j) => Assignment.fromJson(j as Map<String, dynamic>))
              .toList(),
        );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _assignmentsFuture;
  }

  Future<void> _decide(Assignment assignment, String decision) async {
    String? reason;

    if (decision == 'Rejected') {
      reason = await _askRejectionReason();

      if (reason == null || reason.trim().isEmpty) return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: decision == 'Verified'
          ? 'Verifikasi assignment ini sebagai Master?'
          : 'Tolak assignment ini sebagai Master?',
      message:
          'Keputusan ini akan diterapkan sebagai Override, melewati keputusan Issuer.',
      confirmLabel: decision == 'Verified' ? 'Ya, Verifikasi' : 'Ya, Tolak',
      danger: decision == 'Rejected',
    );

    if (!confirmed) return;

    try {
      await _api.overrideDecision(
        assignmentId: assignment.assignmentId,
        decision: decision,
        reason: reason,
      );

      if (!mounted) return;

      await showResultDialog(
        context,
        success: true,
        message: 'Assignment berhasil diproses sebagai Master Override.',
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
                  onPressed: () => Navigator.pop(dialogContext),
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
        title: const Text('Semua Penugasan Pending (Master)'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Assignment>>(
          future: _assignmentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return ListView(
                children: const [
                  SizedBox(height: 100),
                  Center(
                    child: Text('Gagal memuat penugasan.'),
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
                    child: Text(
                      'Tidak ada penugasan yang menunggu verifikasi.',
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _AssignmentOverrideCard(
                  assignment: items[index],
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

class _AssignmentOverrideCard extends StatelessWidget {
  final Assignment assignment;
  final void Function(Assignment, String) onDecide;

  const _AssignmentOverrideCard({
    required this.assignment,
    required this.onDecide,
  });

  @override
  Widget build(BuildContext context) {
    final a = assignment;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              a.title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Issuer ID: ${a.issuerId}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
            Text(
              'Receiver ID: ${a.receiverId}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),

            if (a.deadline != null && a.deadline!.isNotEmpty)
              Text(
                'Deadline: ${a.deadline}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),

            const SizedBox(height: 8),

            const Text(
              'Status: Completed',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 10),

            const ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                Icons.security,
                color: Colors.purple,
                size: 20,
              ),
              title: Text(
                'Master Override (lewati keputusan Issuer)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kDangerColor,
                    ),
                    onPressed: () => onDecide(a, 'Rejected'),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onDecide(a, 'Verified'),
                    child: const Text('Verify'),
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
