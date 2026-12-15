import 'dart:io';
import 'package:blossom_app/widgets/file_size_check.dart';
import 'package:flutter/material.dart';
import '../models/personnel_admin.dart';
import 'package:image_picker/image_picker.dart';
import '../services/admin_api.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/personnel_avatar.dart';

class AdminPersonnelFormPage extends StatefulWidget {
  final PersonnelAdmin? existing;
  const AdminPersonnelFormPage({super.key, this.existing});

  @override
  State<AdminPersonnelFormPage> createState() => _AdminPersonnelFormPageState();
}

class _AdminPersonnelFormPageState extends State<AdminPersonnelFormPage> {
  final _api = AdminApi();

  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _passwordController = TextEditingController();
  late final TextEditingController _dateJoinedController;

  List<Clearance> _clearances = [];
  List<PersonnelAdmin> _allPersonnel = [];
  Clearance? _selectedClearance;
  PersonnelAdmin? _selectedSupervisor;

  bool _loadingOptions = true;
  bool _submitting = false;
  String? _error;

  File? _pickedImage;
  bool _uploadingPicture = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _fullNameController = TextEditingController(text: e?.fullName ?? '');
    _emailController = TextEditingController(text: e?.email ?? '');
    _phoneController = TextEditingController(text: e?.phoneNo ?? '');
    _dateJoinedController = TextEditingController(text: e?.dateJoined ?? '');
    _loadOptions();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked != null) {
        if (isFileTooLarge(picked.path)) {
          if (mounted) await showResultDialog(context, success: false, message: 'Ukuran file maksimal 1MB.');
          return;
        }
        setState(() => _pickedImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) await showResultDialog(context, success: false, message: 'Gagal membuka galeri: $e');
    }
  }

  Future<void> _uploadPickedImage() async {
    if (_pickedImage == null || !_isEdit) return;
    setState(() => _uploadingPicture = true);
    try {
      await _api.uploadPicture(widget.existing!.personnelId, _pickedImage!);
      if (mounted) await showResultDialog(context, success: true, message: 'Foto berhasil diperbarui.');
    } catch (e) {
      if (mounted) await showResultDialog(context, success: false, message: 'Gagal mengunggah foto: $e');
    } finally {
      if (mounted) setState(() => _uploadingPicture = false);
    }
  }

  Future<void> _loadOptions() async {
    try {
      final clearanceRaw = await _api.getClearances();
      final personnelRaw = await _api.getAllPersonnelForPicker();

      final clearances = clearanceRaw.map((j) => Clearance.fromJson(j as Map<String, dynamic>)).toList();
      final allPersonnel = personnelRaw.map((j) => PersonnelAdmin.fromJson(j as Map<String, dynamic>)).toList();

      setState(() {
        _clearances = clearances;
        _allPersonnel = _isEdit
            ? allPersonnel.where((p) => p.personnelId != widget.existing!.personnelId).toList()
            : allPersonnel;

        if (_isEdit) {
          final matchingClearance = clearances.where((c) => c.clearanceId == widget.existing!.clearanceId);
          _selectedClearance = matchingClearance.isEmpty ? null : matchingClearance.first;

          final matchingSupervisor = _allPersonnel.where((p) => p.personnelId == widget.existing!.supervisorId);
          _selectedSupervisor = matchingSupervisor.isEmpty ? null : matchingSupervisor.first;
        }

        _loadingOptions = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat data pendukung: $e';
        _loadingOptions = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_fullNameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _selectedClearance == null ||
        _dateJoinedController.text.trim().isEmpty ||
        (!_isEdit && _passwordController.text.trim().isEmpty)) {
      setState(() => _error = 'Lengkapi semua kolom wajib (Nama, Email, Clearance, Tanggal Bergabung'
          '${_isEdit ? "" : ", Password"})');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      if (_isEdit) {
        await _api.updatePersonnel(
          personnelId: widget.existing!.personnelId,
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim().isEmpty ? null : _passwordController.text.trim(),
          clearanceId: _selectedClearance!.clearanceId,
          supervisorId: _selectedSupervisor?.personnelId,
          phoneNo: _phoneController.text.trim(),
          dateJoined: _dateJoinedController.text.trim(),
        );
      } else {
        await _api.createPersonnel(
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          clearanceId: _selectedClearance!.clearanceId,
          supervisorId: _selectedSupervisor?.personnelId,
          phoneNo: _phoneController.text.trim(),
          dateJoined: _dateJoinedController.text.trim(),
        );
      }
      if (mounted) await showResultDialog(context, success: true, message: 'Data personnel berhasil disimpan.');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _error = 'Gagal menyimpan: $e';
        _submitting = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_dateJoinedController.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      _dateJoinedController.text = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Personnel' : 'Tambah / Edit Personnel')),
      body: _loadingOptions
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isEdit) ...[
                    Center(
                      child: Column(children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Stack(children: [
                            _pickedImage != null
                                ? CircleAvatar(radius: 48, backgroundImage: FileImage(_pickedImage!))
                                : PersonnelAvatar(picture: widget.existing!.picture, radius: 48),
                            const Positioned(
                              bottom: 0, right: 0,
                              child: CircleAvatar(radius: 14, backgroundColor: kAccentColor, child: Icon(Icons.edit, size: 14, color: Colors.white)),
                            ),
                          ]),
                        ),
                        if (_pickedImage != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _uploadingPicture ? null : _uploadPickedImage,
                            child: _uploadingPicture
                                ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('Unggah Foto'),
                          ),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text('Full Name *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _fullNameController, decoration: const InputDecoration(hintText: 'Masukkan nama lengkap')),
                  const SizedBox(height: 12),
                  const Text('Email *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Masukkan email')),
                  const SizedBox(height: 12),
                  const Text('Phone No. *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: 'Masukkan nomor telepon')),
                  const SizedBox(height: 12),
                  Text(_isEdit ? 'Password Baru (kosongkan jika tidak diubah)' : 'Password *', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _passwordController, obscureText: true, decoration: const InputDecoration(hintText: 'Masukkan password')),
                  const SizedBox(height: 12),
                  const Text('Clearance *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<Clearance>(
                    value: _selectedClearance,
                    decoration: const InputDecoration(hintText: 'Pilih clearance'),
                    items: _clearances.map((c) => DropdownMenuItem(value: c, child: Text(c.clearanceName))).toList(),
                    onChanged: (value) => setState(() => _selectedClearance = value),
                  ),
                  const SizedBox(height: 12),
                  const Text('Supervisor *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<PersonnelAdmin?>(
                    value: _selectedSupervisor,
                    decoration: const InputDecoration(hintText: 'Pilih supervisor'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Tidak ada (paling atas)')),
                      ..._allPersonnel.map((p) => DropdownMenuItem(value: p, child: Text(p.fullName))),
                    ],
                    onChanged: (value) => setState(() => _selectedSupervisor = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _dateJoinedController,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(labelText: 'Tanggal Bergabung', suffixIcon: Icon(Icons.calendar_today, size: 18)),
                  ),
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