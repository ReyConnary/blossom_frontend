// lib/widgets/assignment_progress_ladder.dart
import 'package:flutter/material.dart';
import '../models/assignment.dart';
import 'progress_ladder.dart';

class AssignmentProgressLadder extends StatelessWidget {
  final AssignmentStatus status;
  const AssignmentProgressLadder({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    const order = [AssignmentStatus.assigned, AssignmentStatus.inProgress, AssignmentStatus.completed, AssignmentStatus.verified];
    const labels = {
      AssignmentStatus.assigned: 'Ditugaskan',
      AssignmentStatus.inProgress: 'Dikerjakan',
      AssignmentStatus.completed: 'Menunggu Verifikasi',
      AssignmentStatus.verified: 'Terverifikasi',
    };

    if (status == AssignmentStatus.rejected) {
      // Rejected sits off the normal ladder — show the normal progression up
      // to Completed, then mark the terminal rejection explicitly.
      return ProgressLadder(steps: [
        const LadderStep('Ditugaskan', LadderStepState.done),
        const LadderStep('Dikerjakan', LadderStepState.done),
        const LadderStep('Selesai Dikerjakan', LadderStepState.done),
        const LadderStep('Ditolak — perlu diajukan ulang', LadderStepState.rejected),
      ]);
    }

    final currentIndex = order.indexOf(status);
    final steps = order.asMap().entries.map((entry) {
      final i = entry.key;
      LadderStepState state;
      if (i < currentIndex) state = LadderStepState.done;
      else if (i == currentIndex) state = (status == AssignmentStatus.verified) ? LadderStepState.done : LadderStepState.current;
      else state = LadderStepState.pending;
      return LadderStep(labels[entry.value]!, state);
    }).toList();

    return ProgressLadder(steps: steps);
  }
}