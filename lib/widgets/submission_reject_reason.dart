import 'package:flutter/material.dart';
import '../services/submission_api.dart';
import '../theme.dart';

class SubmissionRejectReason extends StatefulWidget {
  final int submissionId;
  const SubmissionRejectReason({super.key, required this.submissionId});

  @override
  State<SubmissionRejectReason> createState() => _SubmissionRejectReasonState();
}

class _SubmissionRejectReasonState extends State<SubmissionRejectReason> {
  final _api = SubmissionApi();
  String? _reason;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final history = await _api.getHistory(widget.submissionId);
      final rejected = history.cast<Map<String, dynamic>>().firstWhere(
            (h) => h['Decision'] == 'Rejected',
            orElse: () => {},
          );
      if (mounted) {
        setState(() {
          _reason = rejected['Reason'] as String?;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _reason == null || _reason!.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: kDangerColor.withOpacity(0.06), borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Alasan Penolakan', style: TextStyle(fontSize: 10, color: kDangerColor, fontWeight: FontWeight.w600)),
          Text(_reason!, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}