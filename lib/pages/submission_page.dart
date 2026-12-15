import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/widgets/file_size_check.dart';
import 'package:blossom_app/widgets/submission_progress_ladder.dart';
import 'package:blossom_app/widgets/submission_reject_reason.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/submission.dart';
import '../services/submission_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/status_badge.dart';

class SubmissionPage extends StatefulWidget {
  const SubmissionPage({super.key});

  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  final SubmissionApi _api = SubmissionApi();
  late Future<List<Submission>> _submissionsFuture;

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  void _loadSubmissions() {
    _submissionsFuture = _api
        .getSubmissionsForPersonnel(CurrentUser.personnelId!)
        .then((list) => list
            .map((j) => Submission.fromJson(j as Map<String, dynamic>))
            .toList());
  }

  Future<void> _refresh() async {
    setState(_loadSubmissions);
    await _submissionsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengajuan'),
      actions: [
            Padding(
      padding: const EdgeInsets.only(right: 12),
      child: FilledButton.icon(
        onPressed: () => _showNewSubmissionSheet(context),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Ajukan Baru'),
      ),
    ),
      ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Submission>>(
          future: _submissionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(children: [
                const SizedBox(height: 100),
                Center(
                  child: Text('Gagal memuat data.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kDangerColor)),
                ),
              ]);
            }
            final submissions = snapshot.data ?? [];
            if (submissions.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Belum ada pengajuan.')),
              ]);
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: submissions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _SubmissionCard(submission: submissions[index]),
            );
          },
        ),
      ),
    );
  }

  void _showNewSubmissionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _NewSubmissionForm(
        api: _api,
        onCreated: () {
          Navigator.pop(context);
          _refresh();
        },
      ),
    );
  }
}

class _NewSubmissionForm extends StatefulWidget {
  final SubmissionApi api;
  final VoidCallback onCreated;
  const _NewSubmissionForm({required this.api, required this.onCreated});

  @override
  State<_NewSubmissionForm> createState() => _NewSubmissionFormState();
}

class _NewSubmissionFormState extends State<_NewSubmissionForm> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  List<SubmissionType> _types = [];
  SubmissionType? _selectedType;
  int?
      _stepCount; // fetched per selected type, matches mockup's "Jumlah tahap persetujuan"
  bool _loadingTypes = true;
  bool _loadingSteps = false;
  bool _submitting = false;
  String? _error;
  String? _pickedFilePath;

  @override
  void initState() {
    super.initState();
    _loadTypes();
  }

  Future<void> _loadTypes() async {
    try {
      final raw = await widget.api.getSubmissionTypes();
      setState(() {
        _types = raw
            .map((j) => SubmissionType.fromJson(j as Map<String, dynamic>))
            .toList();
        _loadingTypes = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat jenis pengajuan: $e';
        _loadingTypes = false;
      });
    }
  }

  Future<void> _onTypeSelected(SubmissionType? type) async {
    setState(() {
      _selectedType = type;
      _pickedFilePath = null;
      _stepCount = null;
    });
    if (type == null) return;
    setState(() => _loadingSteps = true);
    try {
      final detail =
          await widget.api.getSubmissionTypeDetail(type.submissionTypeId);
      final steps = detail['ApprovalSteps'] as List?;
      setState(() {
        _stepCount = steps?.length ?? 0;
        _loadingSteps = false;
      });
    } catch (e) {
      setState(() => _loadingSteps = false);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      if (isFileTooLarge(result.files.single.path!)) {
        if (mounted) await showResultDialog(context, success: false, message: 'Ukuran file maksimal 1MB.');
        return;
      }
      setState(() => _pickedFilePath = result.files.single.path);
    }
  }

  Future<void> _submit() async {
    if (_selectedType == null || _titleController.text.trim().isEmpty) {
      setState(() => _error = 'Jenis pengajuan dan judul wajib diisi');
      return;
    }
    if (_selectedType!.proofRequired && _pickedFilePath == null) {
      setState(() =>
          _error = 'Bukti/dokumen pendukung wajib diunggah untuk jenis ini');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.createSubmission(
        submissionTypeId: _selectedType!.submissionTypeId,
        personnelId: CurrentUser.personnelId!,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        filePath: _pickedFilePath,
      );
      widget.onCreated();
    } catch (e) {
      setState(() {
        _error = 'Gagal mengirim pengajuan: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Buat Submission',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          const Text('Pilih Submission Type',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          if (_loadingTypes)
            const Center(child: CircularProgressIndicator())
          else
            DropdownButtonFormField<SubmissionType>(
              items: _types
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.title)))
                  .toList(),
              onChanged: _onTypeSelected,
            ),
          if (_loadingSteps) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 2),
          ],
          if (_stepCount != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kAccentColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 16, color: kAccentColor),
                const SizedBox(width: 8),
                Text('Jumlah tahap persetujuan: $_stepCount',
                    style: const TextStyle(fontSize: 12, color: kAccentColor)),
              ]),
            ),
          ],
          if (_selectedType != null && _selectedType!.proofRequired) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_pickedFilePath == null
                  ? 'Unggah Bukti/Dokumen'
                  : 'Bukti Terpilih ✓'),
            ),
            if (_pickedFilePath != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_pickedFilePath!.split('/').last,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.black45)),
              ),
          ],
          const SizedBox(height: 14),
          const Text('Title',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          TextField(
              controller: _titleController,
              decoration:
                  const InputDecoration(hintText: 'Masukkan judul submission')),
          const SizedBox(height: 14),
          const Text('Description',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          TextField(
            controller: _descController,
            maxLines: 4,
            decoration: const InputDecoration(
                hintText: 'Masukkan deskripsi detail...',
                alignLabelWithHint: true),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: const TextStyle(color: kDangerColor, fontSize: 12)),
          ],
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Submit'),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final Submission submission;
  const _SubmissionCard({required this.submission});

  @override
  Widget build(BuildContext context) {
    final statusInfo = _statusInfo(submission.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(
                  child: Text(submission.title,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              StatusBadge(label: statusInfo.label, color: statusInfo.color),
            ]),
            const SizedBox(height: 10),
SubmissionProgressLadder(submission: submission),
            const SizedBox(height: 4),
            if (submission.description != null &&
                submission.description!.isNotEmpty)
              Text(submission.description!,
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            if (submission.proof != null && submission.proof!.isNotEmpty) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (context) => Dialog(
                    child: InteractiveViewer(
                      child: Image.network(
                          '$kApiBaseUrl/uploads/submissions/${submission.proof!.split('/').last}'),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    '$kApiBaseUrl/uploads/submissions/${submission.proof!.split('/').last}',
                    height: 100,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
            if (submission.status == SubmissionStatus.rejected)
  SubmissionRejectReason(submissionId: submission.submissionId),
            const SizedBox(height: 10),
            Text(
              submission.status == SubmissionStatus.pending
                  ? 'Tahap ${submission.currentStep}'
                  : 'Diajukan ${submission.dateCreated}',
              style: const TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  ({String label, Color color}) _statusInfo(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.pending:
        return (label: 'Menunggu Persetujuan', color: Colors.orange);
      case SubmissionStatus.approved:
        return (label: 'Disetujui', color: kSuccessColor);
      case SubmissionStatus.rejected:
        return (label: 'Ditolak', color: kDangerColor);
    }
  }
}
