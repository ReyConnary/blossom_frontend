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
  State<MasterAllPendingPage> createState() => _MasterAllPendingPageState();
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
    _allPendingFuture = _api.getAllPending().then((list) => list
        .map((j) => Submission.fromJson(j as Map<String, dynamic>))
        .toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _allPendingFuture;
  }

Future<void> _decide(Submission s, String decision, bool isOverride) async {
  final confirmed = await showConfirmDialog(
    context,
    title: decision == 'Approved'
        ? 'Setujui pengajuan ini sebagai Master?'
        : 'Tolak pengajuan ini sebagai Master?',
    message: isOverride
        ? 'Keputusan ini akan diterapkan sebagai Override, melewati tahap persetujuan normal.'
        : 'Keputusan akan diproses sesuai tahap berjalan.',
    confirmLabel: decision == 'Approved' ? 'Ya, Setujui' : 'Ya, Tolak',
    danger: decision != 'Approved',
  );
  if (!confirmed) return;

  try {
    await _api.submitDecision(
      submissionId: s.submissionId,
      decision: decision,
      personnelId: CurrentUser.personnelId!,
      isOverride: isOverride,
    );
    if (mounted) {
      await showResultDialog(context, success: true, message: 'Pengajuan berhasil diproses.');
    }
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
      appBar: AppBar(title: const Text('Semua Pengajuan Pending (Master)')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Submission>>(
          future: _allPendingFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Tidak ada pengajuan Pending.'))
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _OverrideCard(submission: items[index], onDecide: _decide),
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
  const _OverrideCard({required this.submission, required this.onDecide});

  @override
  State<_OverrideCard> createState() => _OverrideCardState();
}

class _OverrideCardState extends State<_OverrideCard> {
  bool _isOverride =
      false; // defaults ON here, since reaching this screen at all implies likely-override use

  @override
  Widget build(BuildContext context) {
    final s = widget.submission;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('Tahap ${s.currentStep}',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Override (lewati pengecekan tahap)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              value: _isOverride,
              onChanged: (v) => setState(() => _isOverride = v),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: kDangerColor),
                      onPressed: () =>
                          widget.onDecide(s, 'Rejected', _isOverride),
                      child: const Text('Reject'))),
              const SizedBox(width: 10),
              Expanded(
                  child: FilledButton(
                      onPressed: () =>
                          widget.onDecide(s, 'Approved', _isOverride),
                      child: const Text('Approve'))),
            ]),
          ],
        ),
      ),
    );
  }
}
