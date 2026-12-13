import 'package:flutter/material.dart';
import '../models/submission.dart';
import '../services/submission_api.dart';
import 'progress_ladder.dart';

class SubmissionProgressLadder extends StatefulWidget {
  final Submission submission;
  const SubmissionProgressLadder({super.key, required this.submission});

  @override
  State<SubmissionProgressLadder> createState() => _SubmissionProgressLadderState();
}

class _SubmissionProgressLadderState extends State<SubmissionProgressLadder> {
  final _api = SubmissionApi();
  int? _totalSteps;
  Map<int, String> _approverNames = {};

  @override
  void initState() {
    super.initState();
    _loadChain();
  }

  Future<void> _loadChain() async {
    try {
      final detail = await _api.getSubmissionTypeDetail(widget.submission.submissionTypeId);
      final steps = detail['ApprovalSteps'] as List?;

      final chainRaw = await _api.getApprovalChain(widget.submission.submissionId);
      final names = <int, String>{
        for (final c in chainRaw)
          (c as Map<String, dynamic>)['StepNumber'] as int: c['ApproverName'] as String,
      };

      if (mounted) {
        setState(() {
          _totalSteps = steps?.length ?? widget.submission.currentStep;
          _approverNames = names;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _totalSteps = widget.submission.currentStep);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_totalSteps == null) {
      return const SizedBox(height: 24, child: Center(child: SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2))));
    }

    final s = widget.submission;
    final steps = <LadderStep>[];
    for (int i = 1; i <= _totalSteps!; i++) {
      LadderStepState state;
      if (s.status == SubmissionStatus.rejected && i == s.currentStep) {
        state = LadderStepState.rejected;
      } else if (s.status == SubmissionStatus.approved || i < s.currentStep) {
        state = LadderStepState.done;
      } else if (i == s.currentStep && s.status == SubmissionStatus.pending) {
        state = LadderStepState.current;
      } else {
        state = LadderStepState.pending;
      }
      final name = _approverNames[i];
      final label = name != null ? 'Tahap $i — $name' : 'Tahap $i';
      steps.add(LadderStep(label, state));
    }

    return ProgressLadder(steps: steps);
  }
}