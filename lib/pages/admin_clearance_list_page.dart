import 'package:blossom_app/widgets/search_bar_field.dart';
import 'package:flutter/material.dart';
import '../models/personnel_admin.dart';
import '../services/admin_api.dart';
import '../theme.dart';

class AdminClearanceListPage extends StatefulWidget {
  const AdminClearanceListPage({super.key});

  @override
  State<AdminClearanceListPage> createState() => _AdminClearanceListPageState();
}

class _AdminClearanceListPageState extends State<AdminClearanceListPage> {
  final AdminApi _api = AdminApi();
  late Future<List<Clearance>> _clearancesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _clearancesFuture = _api.getClearances().then((list) => list.map((j) => Clearance.fromJson(j as Map<String, dynamic>)).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Data')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daftar Clearance', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SearchBarField(
                  hintText: 'Cari clearance...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
          ),
          // Notice banner — Clearance management is not yet editable from the
          // app; ranks/names are fixed at the database level per the scope
          // decision to defer full Clearance CRUD.
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: kAccentColor.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 16, color: kAccentColor),
              SizedBox(width: 8),
              Expanded(child: Text('Clearance saat ini bersifat tetap dan dikelola pada tingkat basis data.', style: TextStyle(fontSize: 11, color: kAccentColor))),
            ]),
          ),
          Expanded(
            child: FutureBuilder<List<Clearance>>(
              future: _clearancesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Gagal memuat data.\n${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: kDangerColor)));
                }
                var clearances = snapshot.data ?? [];
                if (_query.isNotEmpty) {
                  clearances = clearances.where((c) => c.clearanceName.toLowerCase().contains(_query)).toList();
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  itemCount: clearances.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = clearances[index];
                    return ListTile(
                      dense: true,
                      title: Text(c.clearanceName),
                      trailing: Text('Rank ${c.clearanceRank}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}