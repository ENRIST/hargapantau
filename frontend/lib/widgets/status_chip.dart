import 'package:flutter/material.dart';

/// Chip status laporan harga (`valid`, `flagged`, `approved`, `rejected`).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final config = _resolveConfig(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.icon, size: 14, color: config.foreground),
          const SizedBox(width: 5),
          Text(
            config.label,
            style: TextStyle(
              color: config.foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  _StatusStyle _resolveConfig(String raw) {
    switch (raw.toLowerCase()) {
      case 'valid':
        return _StatusStyle(
          label: 'Valid',
          icon: Icons.check_circle_outline_rounded,
          background: const Color(0xFFECFDF5),
          border: const Color(0xFFA7F3D0),
          foreground: const Color(0xFF047857),
        );
      case 'approved':
        return _StatusStyle(
          label: 'Disetujui',
          icon: Icons.verified_outlined,
          background: const Color(0xFFEFF6FF),
          border: const Color(0xFFBFDBFE),
          foreground: const Color(0xFF1D4ED8),
        );
      case 'flagged':
        return _StatusStyle(
          label: 'Perlu Moderasi',
          icon: Icons.flag_outlined,
          background: const Color(0xFFFFFBEB),
          border: const Color(0xFFFDE68A),
          foreground: const Color(0xFFB45309),
        );
      case 'rejected':
        return _StatusStyle(
          label: 'Ditolak',
          icon: Icons.cancel_outlined,
          background: const Color(0xFFFEF2F2),
          border: const Color(0xFFFECACA),
          foreground: const Color(0xFFB91C1C),
        );
      default:
        return _StatusStyle(
          label: raw,
          icon: Icons.info_outline,
          background: Colors.grey.shade100,
          border: Colors.grey.shade300,
          foreground: Colors.grey.shade800,
        );
    }
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.label,
    required this.icon,
    required this.background,
    required this.border,
    required this.foreground,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color border;
  final Color foreground;
}
