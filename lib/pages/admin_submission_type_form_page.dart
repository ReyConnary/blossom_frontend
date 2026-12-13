import 'package:flutter/material.dart';
import '../models/personnel_admin.dart';
import '../services/admin_api.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class _StepDraft {
  int stepNumber;
  Clearance? clearance;
  _StepDraft({required this.stepNumber, this.clearance});
}

class AdminSubmissionTypeFormPage extends StatefulWidget {
  const AdminSubmissionTypeFormPage({super.key});

  @override
  State<AdminSubmissionTypeFormPage> createState() => _AdminSubmissionTypeFormPageState();
}

class _AdminSubmissionTypeFormPageState extends State<AdminSubmissionTypeFormPage> {
  final _api = AdminApi();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  List<Clearance> _clearances = [];
  final List<_StepDraft> _steps = [_StepDraft(stepNumber: 1)];
  bool _proofRequired = false;

  bool _loadingClearances = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadClearances();
  }

  List<Clearance> get _approverClearances => _clearances.where((c) => c.clearanceRank > 1 && c.clearanceRank < 4).toList();

  Future<void> _loadClearances() async {
    try {
      final raw = await _api.getClearances();
      setState(() {
        _clearances = raw.map((j) => Clearance.fromJson(j as Map<String, dynamic>)).toList();
        _loadingClearances = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat daftar Clearance: $e';
        _loadingClearances = false;
      });
    }
  }

  void _addStep() {
    setState(() => _steps.add(_StepDraft(stepNumber: _steps.length + 1)));
  }

  void _removeStep(int index) {
    setState(() {
      _steps.removeAt(index);
      for (int i = 0; i < _steps.length; i++) {
        _steps[i].stepNumber = i + 1;
      }
    });
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Judul wajib diisi');
      return;
    }
    if (_steps.isEmpty || _steps.any((s) => s.clearance == null)) {
      setState(() => _error = 'Setiap tahap harus memiliki Clearance yang dipilih');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final typeId = await _api.createSubmissionType(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        proofRequired: _proofRequired,
      );
      for (final step in _steps) {
        await _api.createApprovalStep(
          submissionTypeId: typeId,
          stepNumber: step.stepNumber,
          clearanceId: step.clearance!.clearanceId,
        );
      }
      if (mounted) await showResultDialog(context, success: true, message: 'Jenis pengajuan berhasil dibuat.');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _error = 'Gagal menyimpan: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah / Edit Submission Type')),
      body: _loadingClearances
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Judul *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _titleController, decoration: const InputDecoration(hintText: 'Masukkan judul')),
                  const SizedBox(height: 14),
                  const Text('Deskripsi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _descController, maxLines: 2, decoration: const InputDecoration(hintText: 'Masukkan deskripsi', alignLabelWithHint: true)),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5E7EB))),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Memerlukan unggah bukti/dokumen', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text('mis. surat dokter untuk Cuti Sakit', style: TextStyle(fontSize: 11)),
                      value: _proofRequired,
                      onChanged: (v) => setState(() => _proofRequired = v),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Approval Step', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('Setiap tahap memerlukan persetujuan dari Personnel dengan Clearance tertentu, berurutan.',
                      style: TextStyle(fontSize: 11, color: Colors.black45)),
                  const SizedBox(height: 10),
                  Row(children: const [
                    SizedBox(width: 50, child: Text('Step', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black54))),
                    Expanded(child: Text('Clearance', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black54))),
                    SizedBox(width: 40),
                  ]),
                  const SizedBox(height: 6),
                  ..._steps.asMap().entries.map((entry) {
                    final index = entry.key;
                    final step = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        SizedBox(
                          width: 50,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE5E7EB))),
                            child: Text('${step.stepNumber}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<Clearance>(
                            value: step.clearance,
                            decoration: const InputDecoration(isDense: true),
                            items: _approverClearances.map((c) => DropdownMenuItem(value: c, child: Text(c.clearanceName))).toList(),
                            onChanged: (value) => setState(() => step.clearance = value),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: kDangerColor, size: 20),
                          onPressed: _steps.length > 1 ? () => _removeStep(index) : null,
                        ),
                      ]),
                    );
                  }),
                  TextButton.icon(onPressed: _addStep, icon: const Icon(Icons.add), label: const Text('Add Step')),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: kDangerColor, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Simpan'),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
    );
  }
}