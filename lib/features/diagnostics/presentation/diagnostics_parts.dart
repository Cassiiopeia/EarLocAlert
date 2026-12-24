part of 'diagnostics_screen.dart';

class _Header extends StatelessWidget {
  const _Header({
    required this.lineCount,
    required this.shownCount,
    required this.sizeBytes,
    required this.firstAt,
    required this.lastAt,
  });

  final int lineCount;

  /// 필터 중일 때만 값이 있다
  final int? shownCount;

  /// 기록이 차지하는 용량 (이슈 #110).
  ///
  /// **얼마나 쓰는지 보여야 지울지 판단할 수 있다.** 상한이 있다는 사실도
  /// 함께 알린다 — 무한히 커진다고 오해하면 불안해서 계속 지우게 된다.
  final int sizeBytes;

  /// 가장 오래된·최근 기록 시각 (얼마나 거슬러 볼 수 있는지)
  final DateTime? firstAt;
  final DateTime? lastAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final firstAt = this.firstAt;
    final lastAt = this.lastAt;
    final shownCount = this.shownCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outlined, size: AppIconSize.inline),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.keepAllText(
                    l10n.diagnosticsHeader(
                      lineCount,
                      _formatSize(sizeBytes),
                      _formatSize(FileDiagnosticLogger.defaultMaxBytes),
                    ),
                  ),
                  style: context.appTextStyles.caption,
                ),
                if (firstAt != null && lastAt != null)
                  Text(
                    l10n.diagnosticsPeriod(
                      _shortDateTime(firstAt),
                      _shortDateTime(lastAt),
                    ),
                    style: context.appTextStyles.caption,
                  ),
                if (shownCount != null)
                  Text(
                    l10n.diagnosticsShownCount(shownCount),
                    style: context.appTextStyles.caption,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// `10/19 08:00` (지역 시각)
  String _shortDateTime(DateTime at) {
    final local = at.toLocal();
    return '${twoDigits(local.month)}/${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}

/// 보여줄 줄이 없을 때 (이슈 #106)
///
/// **"기록 없음"·"읽지 못함"·"조건에 안 맞음"을 구분한다.** 파일을 못 읽는 중에
/// "아직 기록이 없습니다"를 보면 사용자는 감시가 안 도는 줄 알고 없는 문제를 찾게 된다.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.readError, required this.isFiltered});

  final String readError;

  /// 기록은 있는데 필터에 걸러진 경우
  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final failed = readError.isNotEmpty;
    final l10n = context.l10n;
    final (title, detail) = isFiltered
        ? (l10n.diagnosticsNoMatch, null)
        : failed
        ? (l10n.diagnosticsReadFailed, readError)
        : (l10n.diagnosticsEmpty, l10n.diagnosticsEmptyDetail);

    return EmptyStateMessage(title: title, detail: detail);
  }
}
