import 'package:flutter/material.dart';

/// Jenis tampilan kondisi layar standar HargaPantau (PRD Bagian 12).
enum ViewStateType { loading, error, empty }

/// Widget reusable untuk menampilkan kondisi loading, error (+ tombol Coba Lagi), dan empty.
class StateView extends StatelessWidget {
  const StateView._({
    super.key,
    required this.type,
    required this.message,
    this.title,
    this.onRetry,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  factory StateView.loading({
    Key? key,
    String message = 'Memuat data...',
  }) {
    return StateView._(
      key: key,
      type: ViewStateType.loading,
      message: message,
    );
  }

  factory StateView.error({
    Key? key,
    String title = 'Terjadi Kesalahan',
    required String message,
    VoidCallback? onRetry,
    String retryLabel = 'Coba Lagi',
  }) {
    return StateView._(
      key: key,
      type: ViewStateType.error,
      title: title,
      message: message,
      onRetry: onRetry,
      actionLabel: retryLabel,
    );
  }

  factory StateView.empty({
    Key? key,
    String title = 'Belum Ada Data',
    required String message,
    IconData icon = Icons.inbox_outlined,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return StateView._(
      key: key,
      type: ViewStateType.empty,
      title: title,
      message: message,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  final ViewStateType type;
  final String? title;
  final String message;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (type == ViewStateType.loading) ...[
                const SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
              ] else if (type == ViewStateType.error) ...[
                Icon(
                  Icons.error_outline_rounded,
                  size: 52,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                if (title != null)
                  Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(actionLabel ?? 'Coba Lagi'),
                  ),
                ],
              ] else ...[
                Icon(
                  icon ?? Icons.inbox_outlined,
                  size: 52,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(height: 12),
                if (title != null)
                  Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
                if (onAction != null && actionLabel != null) ...[
                  const SizedBox(height: 18),
                  OutlinedButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
