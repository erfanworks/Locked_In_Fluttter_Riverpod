import 'package:flutter/material.dart';

/// Maps an iconKey or app name string to its corresponding Flutter IconData + brand color.
class AppIconMapper {
  static ({IconData icon, Color color}) fromKey(String key) {
    final k = key.toLowerCase().trim();

    if (k.contains('facebook') || k.contains('katana')) {
      return (icon: Icons.facebook, color: const Color(0xFF1877F2));
    }
    if (k.contains('youtube') || k.contains('yt')) {
      return (icon: Icons.play_circle_fill, color: const Color(0xFFFF0000));
    }
    if (k.contains('telegram')) {
      return (icon: Icons.send, color: const Color(0xFF26A5E4));
    }
    if (k.contains('tiktok')) {
      return (icon: Icons.music_note, color: const Color(0xFF010101));
    }
    if (k.contains('whatsapp')) {
      return (icon: Icons.chat_bubble, color: const Color(0xFF25D366));
    }
    if (k.contains('instagram')) {
      return (icon: Icons.camera_alt, color: const Color(0xFFE1306C));
    }
    if (k.contains('twitter') || k == 'x') {
      return (icon: Icons.alternate_email, color: const Color(0xFF1DA1F2));
    }
    if (k.contains('messenger')) {
      return (icon: Icons.message, color: const Color(0xFF0084FF));
    }
    if (k.contains('chrome') || k.contains('browser')) {
      return (icon: Icons.language, color: const Color(0xFF4285F4));
    }
    if (k.contains('snapchat')) {
      return (icon: Icons.snapchat, color: const Color(0xFFFFFC00));
    }
    if (k.contains('spotify')) {
      return (icon: Icons.music_video, color: const Color(0xFF1DB954));
    }

    return (icon: Icons.apps, color: const Color(0xFFFE5A4E));
  }
}
