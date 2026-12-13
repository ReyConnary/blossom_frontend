// lib/widgets/personnel_avatar.dart
import 'package:flutter/material.dart';
import '../services/api_config.dart';

class PersonnelAvatar extends StatelessWidget {
  final String? picture;
  final double radius;

  const PersonnelAvatar({super.key, required this.picture, this.radius = 40});

  @override
  Widget build(BuildContext context) {
    if (picture == null || picture!.isEmpty) {
      return CircleAvatar(radius: radius, child: const Icon(Icons.person));
    }

    final url = '$kApiBaseUrl/uploads/personnel/$picture';
    debugPrint('[AVATAR] loading: $url');

    return ClipOval(
      child: Image.network(
        url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('[AVATAR] FAILED to load $url: $error');
          return CircleAvatar(radius: radius, child: const Icon(Icons.person));
        },
      ),
    );
  }
}