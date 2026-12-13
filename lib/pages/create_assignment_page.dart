import 'package:flutter/material.dart';
import '../models/personnel.dart';
import '../services/assignment_api.dart';
import '../services/personnel_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';

class CreateAssignmentPage extends StatefulWidget {
  const CreateAssignmentPage({super.key});

  @override
  State<CreateAssignmentPage> createState() => _CreateAssignmentPageState();
}

class _CreateAssignmentPageState extends State<CreateAssignmentPage> {
  final _assignmentApi = AssignmentApi();
  final _personnelApi = PersonnelApi();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _deadlineController = TextEditingController();

  List<Personnel> _subordinates = [];
  Personnel? _selectedReceiver;
  bool _proofRequired = false;
  bool _loadingSubordinates = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSubordinates();
  }

  Future<void> _loadSubordinates() async {
    try {
      final raw = await _personnelApi.getSubordinates(CurrentUser.personnelId!);
      setState(() {
        _subordinates = raw.map((j) => Personnel.fromJson(j as Map<String, dynamic>)).toList();
        _loadingSubordinates = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat daftar Pekerja: $e';
        _loadingSubordinates = false;
      });
    }
  }

Future<void> _pickDeadline() async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime.now(),
    lastDate: DateTime(2100),
  );
  if (picked != null) {
    _deadlineController.text = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
  }
}

  Future<void> _submit() async {
    if (_selectedReceiver == null || _titleController.text.trim().isEmpty) {
      setState(() => _error = 'Pekerja dan Judul wajib diisi');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await _assignmentApi.createAssignment(
        issuerId: CurrentUser.personnelId!,
        receiverId: _selectedReceiver!.personnelId,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        completionProofRequired: _proofRequired,
        deadline: _deadlineController.text.trim().isEmpty ? null : _deadlineController.text.trim(),
      );
      if (mounted) {
        await showResultDialog(context, success: true, message: 'Assignment "${_titleController.text.trim()}" berhasil dibuat.');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _error = 'Gagal membuat tugas: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Assignment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Title', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Masukkan judul assignment'),
            ),
            const SizedBox(height: 14),
            const Text('Description', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            TextField(
              controller: _descController,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Masukkan deskripsi detail...', alignLabelWithHint: true),
            ),
            const SizedBox(height: 14),
            const Text('Pilih Receiver', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            if (_loadingSubordinates)
              const Center(child: CircularProgressIndicator())
            else if (_subordinates.isEmpty)
              const Text('Tidak ada Pekerja di bawah supervisi Anda.', style: TextStyle(color: kDangerColor, fontSize: 13))
            else
              DropdownButtonFormField<Personnel>(
                decoration: const InputDecoration(hintText: 'Pilih penerima (subordinate)'),
                items: _subordinates.map((p) => DropdownMenuItem(value: p, child: Text(p.fullName))).toList(),
                onChanged: (value) => setState(() => _selectedReceiver = value),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Completion Proof Required', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  _proofRequired ? 'Ya, wajib ada bukti penyelesaian' : 'Tidak, bukti penyelesaian opsional',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
                value: _proofRequired,
                onChanged: (value) => setState(() => _proofRequired = value),
              ),
              
            ),
            const SizedBox(height: 14),
const Text('Tanggal Batas (Deadline)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
const SizedBox(height: 4),
TextField(
  controller: _deadlineController,
  readOnly: true,
  onTap: _pickDeadline,
  decoration: const InputDecoration(hintText: 'Pilih tanggal batas (opsional)', suffixIcon: Icon(Icons.calendar_today, size: 18)),
),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: kDangerColor, fontSize: 12)),
            ],
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: (_submitting || _subordinates.isEmpty) ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Submit'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}