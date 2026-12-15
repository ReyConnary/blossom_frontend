
import 'package:blossom_app/services/api_config.dart';
import 'package:blossom_app/widgets/assignment_progress_ladder.dart';
import 'package:blossom_app/widgets/file_size_check.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../services/assignment_api.dart';
import '../services/current_user.dart';
import '../theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/status_badge.dart';

class AssignmentPage extends StatefulWidget {
  const AssignmentPage({super.key});

  @override
  State<AssignmentPage> createState() => _AssignmentPageState();
}

class _AssignmentPageState extends State<AssignmentPage> {
  final AssignmentApi _api = AssignmentApi();
  late Future<List<Assignment>> _assignmentsFuture;
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _assignmentsFuture = _api.getForReceiver(CurrentUser.personnelId!).then(
        (list) => list
            .map((j) => Assignment.fromJson(j as Map<String, dynamic>))
            .toList());
  }

  Future<void> _refresh() async {
    setState(_load);
    await _assignmentsFuture;
  }

  Future<void> _handleStart(Assignment a) async {
    setState(() => _busyIds.add(a.assignmentId));
    try {
      await _api.start(a.assignmentId);
      await _refresh();
    } catch (e) {
      _showError('Gagal memulai tugas: $e');
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(a.assignmentId));
      }
    }
  }

  // NEW COMPLETION HANDLER
  // Opens Android file picker directly when proof is required.
  // Otherwise, submits completion immediately.
  Future<void> _handleComplete(Assignment a) async {
    String? filePath;

    if (a.completionProofRequired) {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      );

      if (result == null || result.files.single.path == null) return;

      filePath = result.files.single.path!;

      if (isFileTooLarge(filePath)) {
        _showError('Ukuran file bukti maksimal 1MB');
        return;
      }
    }

    if (!mounted) return;

    setState(() => _busyIds.add(a.assignmentId));

    try {
      await _api.complete(a.assignmentId, filePath: filePath);
      await _refresh();

      if (mounted) {
        await showResultDialog(
          context,
          success: true,
          message: 'Tugas "${a.title}" berhasil ditandai selesai.',
        );
      }
    } catch (e) {
      _showError('Gagal menandai selesai: $e');
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(a.assignmentId));
      }
    }
  }

  Future<void> _handleResubmit(Assignment a) async {
    setState(() => _busyIds.add(a.assignmentId));
    try {
      await _api.resubmit(a.assignmentId);
      await _refresh();
    } catch (e) {
      _showError('Gagal mengajukan ulang: $e');
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(a.assignmentId));
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showResultDialog(context, success: false, message: message);
  }

  // OLD BOTTOM SHEET METHOD - DISABLED
  //
  // void _openCompleteSheet(Assignment a) {
  //   showModalBottomSheet(
  //     context: context,
  //     isScrollControlled: true,
  //     shape: const RoundedRectangleBorder(
  //         borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
  //     builder: (context) => _CompleteAssignmentSheet(
  //       assignment: a,
  //       onSubmit: (filePath) {
  //         Navigator.pop(context);
  //         _handleComplete(a);
  //       },
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Penugasan')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Assignment>>(
          future: _assignmentsFuture,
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
                        style: const TextStyle(color: kDangerColor))),
              ]);
            }

            final assignments = snapshot.data ?? [];

            if (assignments.isEmpty) {
              return ListView(children: const [
                SizedBox(height: 100),
                Center(child: Text('Belum ada tugas yang diberikan.')),
              ]);
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: assignments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final a = assignments[index];
                final busy = _busyIds.contains(a.assignmentId);

                return _AssignmentCard(
                  assignment: a,
                  busy: busy,
                  onStart: () => _handleStart(a),
                  onComplete: () => _handleComplete(a),
                  onResubmit: () => _handleResubmit(a),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ============================================================================
// OLD BOTTOM SHEET IMPLEMENTATION - ENTIRELY DISABLED
// Kept for reference. It is NOT used by the active completion flow.
// ============================================================================

// class _CompleteAssignmentSheet extends StatefulWidget {
//   final Assignment assignment;
//   final void Function(String? filePath) onSubmit;
//
//   const _CompleteAssignmentSheet({
//     required this.assignment,
//     required this.onSubmit,
//   });
//
//   @override
//   State<_CompleteAssignmentSheet> createState() =>
//       _CompleteAssignmentSheetState();
// }
//
// class _CompleteAssignmentSheetState
//     extends State<_CompleteAssignmentSheet> {
//   String? _filePath;
//
//   Future<void> _pick() async {
//     final result = await FilePicker.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: ['jpg', 'jpeg', 'png'],
//     );
//
//     if (result != null && result.files.single.path != null) {
//       if (isFileTooLarge(result.files.single.path!)) {
//         if (mounted) {
//           await showResultDialog(
//             context,
//             success: false,
//             message: 'Ukuran file maksimal 1MB.',
//           );
//         }
//         return;
//       }
//
//       setState(() => _filePath = result.files.single.path);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final a = widget.assignment;
//
//     return Padding(
//       padding: EdgeInsets.only(
//         left: 20,
//         right: 20,
//         top: 20,
//         bottom: MediaQuery.of(context).viewInsets.bottom + 20,
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Selesaikan Assignment',
//             style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 16),
//           Container(
//             padding: const EdgeInsets.all(14),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: const Color(0xFFE5E7EB)),
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'Judul',
//                   style: TextStyle(fontSize: 11, color: Colors.black45),
//                 ),
//                 Text(
//                   a.title,
//                   style: const TextStyle(fontWeight: FontWeight.w600),
//                 ),
//                 if (a.description != null && a.description!.isNotEmpty) ...[
//                   const SizedBox(height: 8),
//                   const Text(
//                     'Deskripsi',
//                     style: TextStyle(fontSize: 11, color: Colors.black45),
//                   ),
//                   Text(
//                     a.description!,
//                     style: const TextStyle(fontSize: 13),
//                   ),
//                 ],
//                 const SizedBox(height: 8),
//                 const Text(
//                   'Completion Proof Required',
//                   style: TextStyle(fontSize: 11, color: Colors.black45),
//                 ),
//                 Text(
//                   a.completionProofRequired ? 'Ya' : 'Tidak',
//                   style: const TextStyle(fontSize: 13),
//                 ),
//               ],
//             ),
//           ),
//
//           // OLD DRAG-AND-DROP UPLOAD INTERFACE - DISABLED
//           //
//           // if (a.completionProofRequired) ...[
//           //   const SizedBox(height: 16),
//           //   const Text(
//           //     'Upload Bukti Penyelesaian',
//           //     style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
//           //   ),
//           //   const SizedBox(height: 8),
//           //   InkWell(
//           //     onTap: _pick,
//           //     borderRadius: BorderRadius.circular(12),
//           //     child: DottedBorderBox(
//           //       child: Padding(
//           //         padding: const EdgeInsets.symmetric(vertical: 24),
//           //         child: Column(children: [
//           //           const Icon(
//           //             Icons.cloud_upload_outlined,
//           //             size: 32,
//           //             color: Colors.black38,
//           //           ),
//           //           const SizedBox(height: 8),
//           //           const Text(
//           //             'Drag & drop file di sini atau klik untuk memilih file',
//           //             style: TextStyle(fontSize: 12, color: Colors.black54),
//           //             textAlign: TextAlign.center,
//           //           ),
//           //           const SizedBox(height: 4),
//           //           const Text(
//           //             'Format yang didukung: JPG, PNG (maks. 1MB)',
//           //             style: TextStyle(fontSize: 10, color: Colors.black38),
//           //           ),
//           //         ]),
//           //       ),
//           //     ),
//           //   ),
//           //   if (_filePath != null) ...[
//           //     const SizedBox(height: 10),
//           //     Container(
//           //       padding: const EdgeInsets.symmetric(
//           //         horizontal: 12,
//           //         vertical: 10,
//           //       ),
//           //       decoration: BoxDecoration(
//           //         color: Colors.white,
//           //         borderRadius: BorderRadius.circular(10),
//           //         border: Border.all(color: const Color(0xFFE5E7EB)),
//           //       ),
//           //       child: Row(children: [
//           //         const Icon(
//           //           Icons.insert_drive_file_outlined,
//           //           size: 18,
//           //           color: kAccentColor,
//           //         ),
//           //         const SizedBox(width: 8),
//           //         Expanded(
//           //           child: Text(
//           //             _filePath!.split('/').last,
//           //             style: const TextStyle(fontSize: 12),
//           //             overflow: TextOverflow.ellipsis,
//           //           ),
//           //         ),
//           //         IconButton(
//           //           icon: const Icon(Icons.close, size: 16),
//           //           onPressed: () => setState(() => _filePath = null),
//           //         ),
//           //       ]),
//           //     ),
//           //   ],
//           // ],
//
//           // OLD CONFIRM BUTTON - DISABLED
//           //
//           // const SizedBox(height: 20),
//           // SizedBox(
//           //   width: double.infinity,
//           //   child: FilledButton(
//           //     onPressed: () => widget.onSubmit(_filePath),
//           //     child: const Text('Tandai Selesai'),
//           //   ),
//           // ),
//         ],
//       ),
//     );
//   }
// }
//
// // OLD DASHED BORDER WIDGET - DISABLED
// class DottedBorderBox extends StatelessWidget {
//   final Widget child;
//   const DottedBorderBox({super.key, required this.child});
//
//   @override
//   Widget build(BuildContext context) {
//     return CustomPaint(
//       painter: _DashedBorderPainter(),
//       child: child,
//     );
//   }
// }
//
// class _DashedBorderPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = Colors.black26
//       ..strokeWidth = 1.2
//       ..style = PaintingStyle.stroke;
//
//     final rrect = RRect.fromRectAndRadius(
//       Offset.zero & size,
//       const Radius.circular(12),
//     );
//
//     final path = Path()..addRRect(rrect);
//     const dashWidth = 6.0;
//     const dashSpace = 4.0;
//
//     for (final metric in path.computeMetrics()) {
//       double distance = 0;
//       while (distance < metric.length) {
//         canvas.drawPath(
//           metric.extractPath(distance, distance + dashWidth),
//           paint,
//         );
//         distance += dashWidth + dashSpace;
//       }
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }

// ============================================================================
// ACTIVE ASSIGNMENT CARD
// ============================================================================

class _AssignmentCard extends StatelessWidget {
  final Assignment assignment;
  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onComplete;
  final VoidCallback onResubmit;

  const _AssignmentCard({
    required this.assignment,
    required this.busy,
    required this.onStart,
    required this.onComplete,
    required this.onResubmit,
  });

  @override
  Widget build(BuildContext context) {
    final statusInfo = _statusInfo(assignment.status);

    bool isOverdue(String? deadline) {
      if (deadline == null || deadline.isEmpty) return false;

      final due = DateTime.tryParse(deadline);
      if (due == null) return false;

      final today = DateTime.now();
      final todayDateOnly = DateTime(today.year, today.month, today.day);

      return due.isBefore(todayDateOnly);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    assignment.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                StatusBadge(
                  label: statusInfo.label,
                  color: statusInfo.color,
                ),
              ],
            ),

            if (assignment.description != null &&
                assignment.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                assignment.description!,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],

            const SizedBox(height: 6),

            Row(
              children: [
                Icon(
                  assignment.completionProofRequired
                      ? Icons.camera_alt_outlined
                      : Icons.check_circle_outline,
                  size: 14,
                  color: Colors.black38,
                ),
                const SizedBox(width: 4),
                Text(
                  assignment.completionProofRequired
                      ? 'Memerlukan bukti foto'
                      : 'Tanpa bukti',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),

            // DEADLINE BADGE
            if (assignment.deadline != null &&
                assignment.deadline!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isOverdue(assignment.deadline)
                      ? kDangerColor.withOpacity(0.1)
                      : Colors.black.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event,
                      size: 14,
                      color: isOverdue(assignment.deadline)
                          ? kDangerColor
                          : Colors.black54,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Batas: ${assignment.deadline}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isOverdue(assignment.deadline)
                            ? kDangerColor
                            : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),

            AssignmentProgressLadder(status: assignment.status),

            if (assignment.status == AssignmentStatus.rejected &&
                assignment.rejectReason != null &&
                assignment.rejectReason!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kDangerColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alasan Penolakan',
                      style: TextStyle(
                        fontSize: 10,
                        color: kDangerColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      assignment.rejectReason!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],

            // COMPLETION PROOF PREVIEW
            if (assignment.completionProof != null &&
                assignment.completionProof!.isNotEmpty) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (context) => Dialog(
                    child: InteractiveViewer(
                      child: Image.network(
                        '$kApiBaseUrl/uploads/assignments/${assignment.completionProof!.split('/').last}',
                      ),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    '$kApiBaseUrl/uploads/assignments/${assignment.completionProof!.split('/').last}',
                    height: 100,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ),
            ],

            if (_actionLabel(assignment.status) != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy ? null : _actionHandler(assignment.status),
                  child: busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_actionLabel(assignment.status)!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String? _actionLabel(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned:
        return 'Mulai Kerjakan';
      case AssignmentStatus.inProgress:
        return 'Tandai Selesai';
      case AssignmentStatus.rejected:
        return 'Ajukan Ulang';
      case AssignmentStatus.completed:
      case AssignmentStatus.verified:
        return null;
    }
  }

  VoidCallback? _actionHandler(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned:
        return onStart;
      case AssignmentStatus.inProgress:
        return onComplete;
      case AssignmentStatus.rejected:
        return onResubmit;
      case AssignmentStatus.completed:
      case AssignmentStatus.verified:
        return null;
    }
  }

  ({String label, Color color}) _statusInfo(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned:
        return (label: 'Ditugaskan', color: Colors.blueGrey);
      case AssignmentStatus.inProgress:
        return (label: 'Dikerjakan', color: Colors.orange);
      case AssignmentStatus.completed:
        return (label: 'Menunggu Penyelesaian', color: kAccentColor);
      case AssignmentStatus.verified:
        return (label: 'Terverifikasi', color: kSuccessColor);
      case AssignmentStatus.rejected:
        return (label: 'Ditolak', color: kDangerColor);
    }
  }
}
