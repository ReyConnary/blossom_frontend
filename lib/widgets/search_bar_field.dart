import 'dart:async';
import 'package:flutter/material.dart';

// Reusable search bar — same look as the one already used in
// AdminPersonnelListPage, just extracted so every list screen can share it
// instead of re-declaring the same TextField each time.
//
// Usage:
//   SearchBarField(
//     hintText: 'Cari nama atau email...',
//     onChanged: (query) => setState(() => _query = query),
//   )
//
// Pass `debounce` if you want to wait for the user to pause typing before
// firing onChanged (useful if onChanged triggers an API call rather than a
// local filter). Leave it null (default) for instant, local filtering —
// that's what AdminPersonnelListPage's original version does.
class SearchBarField extends StatefulWidget {
  final String hintText;
  final ValueChanged<String> onChanged;
  final Duration? debounce;
  final TextEditingController? controller;

  const SearchBarField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.debounce,
    this.controller,
  });

  @override
  State<SearchBarField> createState() => _SearchBarFieldState();
}

class _SearchBarFieldState extends State<SearchBarField> {
  late final TextEditingController _controller;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    if (widget.controller == null) {
      _controller.dispose(); // only dispose if we created it ourselves
    }
    super.dispose();
  }

  void _handleChanged(String value) {
    setState(() {}); // rebuild to show/hide the clear button
    if (widget.debounce == null) {
      widget.onChanged(value.toLowerCase());
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounce!, () {
      widget.onChanged(value.toLowerCase());
    });
  }

  void _clear() {
    _controller.clear();
    _handleChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search, size: 18),
        isDense: true,
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: _clear,
              ),
      ),
      onChanged: _handleChanged,
    );
  }
}