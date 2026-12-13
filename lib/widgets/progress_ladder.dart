import 'package:flutter/material.dart';
import '../theme.dart';

class LadderStep {
  final String label;
  final LadderStepState state;
  const LadderStep(this.label, this.state);
}

enum LadderStepState { done, current, pending, rejected }

class ProgressLadder extends StatelessWidget {
  final List<LadderStep> steps;
  const ProgressLadder({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: steps.asMap().entries.map((entry) {
        final isLast = entry.key == steps.length - 1;
        final step = entry.value;
        final color = _colorFor(step.state);

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 20, height: 20,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                    child: Icon(_iconFor(step.state), size: 13, color: Colors.white),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 2, color: color.withOpacity(0.3)),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    step.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: step.state == LadderStepState.current ? FontWeight.bold : FontWeight.normal,
                      color: step.state == LadderStepState.pending ? Colors.black38 : Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Color _colorFor(LadderStepState s) {
    switch (s) {
      case LadderStepState.done: return kSuccessColor;
      case LadderStepState.current: return kAccentColor;
      case LadderStepState.pending: return Colors.black26;
      case LadderStepState.rejected: return kDangerColor;
    }
  }

  IconData _iconFor(LadderStepState s) {
    switch (s) {
      case LadderStepState.done: return Icons.check;
      case LadderStepState.current: return Icons.hourglass_top;
      case LadderStepState.pending: return Icons.circle;
      case LadderStepState.rejected: return Icons.close;
    }
  }
}