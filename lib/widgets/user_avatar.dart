import 'dart:convert';

import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Round profile picture. Works with a normal web link (Firebase Storage) and with a
/// small picture saved inside Firestore as a "data:image/..." text (free-plan fallback).
/// When there is no picture, or it cannot load, the first letter of the name is shown.
class UserAvatar extends StatelessWidget {
  final String photoUrl;
  final String name;
  final double radius;

  const UserAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.radius = 40,
  });

  ImageProvider? _provider() {
    final u = photoUrl.trim();
    if (u.isEmpty) return null;
    if (u.startsWith('data:image')) {
      try {
        final comma = u.indexOf(',');
        if (comma < 0) return null;
        return MemoryImage(base64Decode(u.substring(comma + 1)));
      } catch (_) {
        return null;
      }
    }
    if (u.startsWith('http')) return NetworkImage(u);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider();
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.secondary,
      foregroundImage: provider,
      onForegroundImageError: provider == null ? null : (_, __) {},
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.8,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
