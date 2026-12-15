import 'package:blossom_app/pages/admin_submission_type_list_page.dart';
import 'package:blossom_app/pages/master_all_pending_assignments.dart';
import 'package:blossom_app/pages/master_all_pending_page.dart';
import 'package:blossom_app/services/admin_api.dart';
import 'package:blossom_app/services/auth_service.dart';
import 'package:blossom_app/services/assignment_api.dart';
import 'package:blossom_app/services/submission_api.dart';
import 'package:flutter/material.dart';
import 'admin_clearance_list_page.dart'; // add this import at the top, alongside the other admin page imports
import '../theme.dart';
import 'submission_page.dart';
import 'approval_page.dart';
import 'submission_history_page.dart';
import 'assignment_page.dart';
import 'assignment_verification_page.dart';
import 'assignment_history_page.dart';
import 'create_assignment_page.dart';
import 'account_page.dart';
import 'admin_personnel_list_page.dart';
import '../models/submission.dart';
import '../models/assignment.dart';
import '../services/current_user.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? _adminStats;
  bool _loadingAdminStats = true;

  List<Submission> _mySubmissions = [];
  List<Assignment> _myAssignments = [];
  Map<int, String> _submissionTypeNames = {};
  bool _loadingUserSummary = true;

Future<void> _refresh() async {
  if (CurrentUser.isAdmin) {
    await _loadAdminStats();
  } else {
    await _loadUserSummary();
  }
}

  @override
  void initState() {
    super.initState();
    if (CurrentUser.isAdmin) {
      _loadAdminStats();
    } else if (!CurrentUser.isMaster) {
    _loadUserSummary();
    }
  }

  Future<void> _loadAdminStats() async {
    try {
      final stats = await AdminApi().getDashboardStats();
      setState(() {
        _adminStats = stats;
        _loadingAdminStats = false;
      });
    } catch (e) {
      setState(() => _loadingAdminStats = false);
    }
  }

  Future<void> _loadUserSummary() async {
    try {
      final api = SubmissionApi();
      final subsRaw = await api.getSubmissionsForPersonnel(CurrentUser.personnelId!);
      final typesRaw = await api.getSubmissionTypes();
      final assignRaw = await AssignmentApi().getForReceiver(CurrentUser.personnelId!);

      final typeNames = <int, String>{
        for (final t in typesRaw)
          ((t as Map<String, dynamic>)['SubmissionTypeID'] is String
                  ? int.parse(t['SubmissionTypeID'])
                  : t['SubmissionTypeID'] as int):
              t['Title'] as String,
      };

      setState(() {
        _mySubmissions = subsRaw.map((j) => Submission.fromJson(j as Map<String, dynamic>)).toList();
        _myAssignments = assignRaw.map((j) => Assignment.fromJson(j as Map<String, dynamic>)).toList();
        _submissionTypeNames = typeNames;
        _loadingUserSummary = false;
      });
    } catch (e) {
      setState(() => _loadingUserSummary = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = CurrentUser.isAdmin;
    final isPekerja = CurrentUser.isPekerja;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blossom School'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () async {
              await AuthService.refreshCurrentUser();
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountPage()),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
  child: RefreshIndicator(
    onRefresh: _refresh,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(), // ensures pull-to-refresh works even when content is short
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
              Text(
                'Halo, ${CurrentUser.fullName}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Berikut adalah ringkasan aktivitas Anda.',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 20),

              // DASHBOARD SECTION
              if (isAdmin)
                _AdminDashboard(stats: _adminStats, loading: _loadingAdminStats)
              else if (!CurrentUser.isMaster)
                _UserDashboard(
                  submissions: _mySubmissions,
                  assignments: _myAssignments,
                  submissionTypeNames: _submissionTypeNames,
                  loading: _loadingUserSummary,
                ),

              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 12),


// EXISTING NAVIGATION MENU
if (!isAdmin) ...[
  const Text('Pengajuan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
  const SizedBox(height: 12),

  if (!CurrentUser.isMaster)
    _MenuTile(
      icon: Icons.fact_check_outlined,
      title: 'Pengajuan',
      subtitle: 'Ajukan dan pantau status persetujuan',
      color: kAccentColor,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SubmissionPage()),
      ),
    ),

  if (!isPekerja) ...[
    const SizedBox(height: 12),
    _MenuTile(
      icon: Icons.rule_folder_outlined,
      title: 'Persetujuan Pengajuan',
      subtitle: 'Tinjau pengajuan yang menunggu keputusan Anda',
      color: Colors.deepPurple,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ApprovalPage()),
      ),
    ),
    const SizedBox(height: 12),
    _MenuTile(
      icon: Icons.history,
      title: 'Riwayat Pengajuan',
      subtitle: 'Semua pengajuan yang pernah Anda putuskan',
      color: Colors.blueGrey,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SubmissionHistoryPage()),
      ),
    ),
    if (CurrentUser.isMaster) ...[
      const SizedBox(height: 12),
      _MenuTile(
        icon: Icons.security,
        title: 'Semua Pengajuan Pending',
        subtitle: 'Lihat dan putuskan pengajuan apapun sebagai Master (Override)',
        color: Colors.purple,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MasterAllPendingPage()),
        ),
      ),
    ],
  ],

  const SizedBox(height: 24),

const Text('Penugasan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
const SizedBox(height: 12),

// Personal assignments — visible to Pekerja
if (!CurrentUser.isMaster)
  _MenuTile(
    icon: Icons.assignment_outlined,
    title: 'Penugasan Saya',
    subtitle: 'Lihat dan kerjakan tugas yang diberikan kepada Anda',
    color: kAccentColor,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AssignmentPage()),
    ),
  ),

if (CurrentUser.isMaster) ...[
  const SizedBox(height: 12),
  _MenuTile(
    icon: Icons.admin_panel_settings,
    title: 'Semua Penugasan Pending',
    subtitle: 'Lihat dan putuskan penugasan sebagai Master (Override)',
    color: Colors.deepPurple,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MasterAllPendingAssignmentsPage(),
      ),
    ),
  ),
],

if (!isPekerja) ...[
  const SizedBox(height: 12),
  _MenuTile(
    icon: Icons.add_task_outlined,
    title: 'Beri Tugas',
    subtitle: 'Berikan tugas baru kepada Pekerja',
    color: Colors.orange,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateAssignmentPage()),
    ),
  ),
  const SizedBox(height: 12),
  _MenuTile(
    icon: Icons.verified_outlined,
    title: 'Verifikasi Penugasan',
    subtitle: 'Tinjau tugas yang telah diselesaikan',
    color: Colors.green,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AssignmentVerificationPage()),
    ),
  ),
  const SizedBox(height: 12),
  _MenuTile(
    icon: Icons.history,
    title: 'Riwayat Penugasan',
    subtitle: 'Semua tugas yang pernah Anda berikan',
    color: Colors.blueGrey,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AssignmentHistoryPage()),
    ),
  ),
],

const SizedBox(height: 24),

  const SizedBox(height: 24),
],


              if (isAdmin) ...[
                const Text('Administrasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  'Khusus pengelolaan akun — tidak terkait Pengajuan/Penugasan',
                  style: TextStyle(fontSize: 11, color: Colors.black38),
                ),
                const SizedBox(height: 12),
                _MenuTile(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Kelola Personnel',
                  subtitle: 'Buat, ubah, dan nonaktifkan akun Personnel',
                  color: Colors.brown,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminPersonnelListPage()),
                  ),
                ),
                const SizedBox(height: 12),
                _MenuTile(
                  icon: Icons.fact_check_outlined,
                  title: 'Kelola Jenis Pengajuan',
                  subtitle: 'Buat jenis pengajuan baru beserta tahap persetujuannya',
                  color: kAccentColor,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminSubmissionTypeListPage()),
                  ),
                ),
                // ...inside if (isAdmin) ...[ block, after the Kelola Jenis Pengajuan _MenuTile:
const SizedBox(height: 12),
_MenuTile(
  icon: Icons.verified_user_outlined,
  title: 'Kelola Clearance',
  subtitle: 'Lihat daftar tingkatan clearance yang tersedia',
  color: Colors.purple,
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AdminClearanceListPage()),
  ),
),
              ],
            ],
          ),
        ),
      ),
    )
    );
  }
}

// ── Admin dashboard widgets ──────────────────────────────
class _AdminDashboard extends StatelessWidget {
  final Map<String, dynamic>? stats;
  final bool loading;
  const _AdminDashboard({required this.stats, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (stats == null) return const Text('Gagal memuat statistik dashboard.');

    final submission = stats!['submission'] as Map<String, dynamic>;
    final assignment = stats!['assignment'] as Map<String, dynamic>;
    final recent = (stats!['recentActivity'] as List).cast<Map<String, dynamic>>();

    final now = DateTime.now();
    const monthNames = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final monthLabel = 'Data ${monthNames[now.month - 1]} ${now.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

children: [
  Text(
    monthLabel,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Colors.black54,
    ),
  ),
  const SizedBox(height: 10),


Card(
  child: Padding(
    padding: const EdgeInsets.all(12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 500;

        if (isMobile) {
          return Column(
            children: [
              SizedBox(
                height: 110,
                width: double.infinity,
                child: _StatCard(
                  label: 'Personnel Aktif',
                  value: '${stats!['personnelActive']}',
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 110,
                width: double.infinity,
                child: _StatCard(
                  label: 'Submission',
                  value: '${submission['total']}',
                  sub: '${submission['pending']} pending · ${submission['approved']} disetujui',
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 110,
                width: double.infinity,
                child: _StatCard(
                  label: 'Assignment',
                  value: '${assignment['total']}',
                  sub: '${assignment['verified']} selesai · ${assignment['inProgress']} proses',
                ),
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 110,
                child: _StatCard(
                  label: 'Personnel Aktif',
                  value: '${stats!['personnelActive']}',
                ),
              ),
            ),
            Expanded(
              child: SizedBox(
                height: 110,
                child: _StatCard(
                  label: 'Submission',
                  value: '${submission['total']}',
                  sub: '${submission['pending']} pending · ${submission['approved']} disetujui',
                ),
              ),
            ),
            Expanded(
              child: SizedBox(
                height: 110,
                child: _StatCard(
                  label: 'Assignment',
                  value: '${assignment['total']}',
                  sub: '${assignment['verified']} selesai · ${assignment['inProgress']} proses',
                ),
              ),
            ),
          ],
        );
      },
    ),
  ),
),


  const SizedBox(height: 20),
  const Text('Aktivitas Terbaru',
      style: TextStyle(fontWeight: FontWeight.w600)),
  const SizedBox(height: 8),

  ...recent.map((r) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      dense: true,
      leading: Icon(
        r['Type'] == 'Submission'
            ? Icons.fact_check_outlined
            : Icons.checklist_rtl_outlined,
        color: kAccentColor,
      ),
      title: Text(r['Title'] ?? '-'),
      subtitle: Text(r['Type']),
      trailing: Text(
        r['DateCreated']?.toString().split(' ').first ?? '',
      ),
    ),
  )),
],

    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  const _StatCard({required this.label, required this.value, this.sub});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(sub!, style: const TextStyle(fontSize: 10, color: Colors.black45)),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Non-admin dashboard widgets ──────────────────────────

class _UserDashboard extends StatelessWidget {
  final List<Submission> submissions;
  final List<Assignment> assignments;
  final Map<int, String> submissionTypeNames;
  final bool loading;

  const _UserDashboard({
    required this.submissions,
    required this.assignments,
    required this.submissionTypeNames,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    // Only "still alive" items appear on the dashboard — terminal states
    // (Approved/Rejected for Submission, Verified for Assignment) are hidden
    // here, though they remain visible in full on their respective list pages.
    final activeSubmissions = submissions.where((s) => s.status == SubmissionStatus.pending).toList();
    final activeAssignments = assignments.where((a) => a.status != AssignmentStatus.verified).toList();

    final grouped = <int, List<Submission>>{};
    for (final s in activeSubmissions) {
      grouped.putIfAbsent(s.submissionTypeId, () => []).add(s);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Submission Saya', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (grouped.isEmpty)
          const Text('Tidak ada pengajuan yang masih berjalan.',
              style: TextStyle(fontSize: 12, color: Colors.black45))
        else
          ...grouped.entries.map((entry) {
            final typeName = submissionTypeNames[entry.key] ?? 'Jenis #${entry.key}';
            final items = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
child: ExpansionTile(
  title: Text(typeName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
  subtitle: Text('${items.length} pengajuan berjalan',
      style: const TextStyle(fontSize: 11, color: Colors.orange)),
  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
  expandedAlignment: Alignment.centerLeft,
  expandedCrossAxisAlignment: CrossAxisAlignment.start,
  children: items
      .map((s) => SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  Text('Tahap ${s.currentStep}',
                      style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  if (s.description != null && s.description!.isNotEmpty)
                    Text(s.description!, style: const TextStyle(fontSize: 12)),
                  Text('Diajukan ${s.dateCreated}',
                      style: const TextStyle(fontSize: 10, color: Colors.black45)),
                ],
              ),
            ),
          ))
      .toList(),
),
            );
          }),
        const SizedBox(height: 20),
        const Text('Tugas Saya', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (activeAssignments.isEmpty)
          const Text('Tidak ada tugas yang masih berjalan.',
              style: TextStyle(fontSize: 12, color: Colors.black45))
        else
          ...activeAssignments.map((a) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(a.title, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(_assignmentStatusLabel(a.status),
                      style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    if (a.description != null && a.description!.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(a.description!, style: const TextStyle(fontSize: 12)),
                      ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Dibuat ${a.dateCreated}',
                          style: const TextStyle(fontSize: 11, color: Colors.black45)),
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  String _assignmentStatusLabel(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned:
        return 'Ditugaskan';
      case AssignmentStatus.inProgress:
        return 'Dikerjakan';
      case AssignmentStatus.completed:
        return 'Selesai, menunggu verifikasi';
      case AssignmentStatus.rejected:
        return 'Ditolak — perlu diajukan ulang';
      case AssignmentStatus.verified:
        return 'Terverifikasi'; // unreachable here, filtered out above
    }
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black45)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          ),
        ),
      ),
    );
  }
}
