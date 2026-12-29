part of '../router.dart';

/// 알림 화면의 다시 깨우기 버튼: 횟수·시간을 읽은 뒤 표시 (#562)
class _SnoozeSlot extends ConsumerStatefulWidget {
  const _SnoozeSlot({required this.session, super.key});

  final AlertSession session;

  @override
  ConsumerState<_SnoozeSlot> createState() => _SnoozeSlotState();
}

class _SnoozeSlotState extends ConsumerState<_SnoozeSlot> {
  late final Future<(int, int, bool)> _values = () async {
    final snooze = ref.read(snoozeSessionProvider);
    return (
      await snooze.countFor(widget.session.placeId),
      await ref.read(snoozeStoreProvider).minutes(),
      await snooze.mayMiss(),
    );
  }();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _values,
    builder: (context, snapshot) {
      final values = snapshot.data;
      if (values == null) return const SizedBox.shrink();
      final (count, minutes, mayMiss) = values;
      if (count >= SnoozeRules.maximumCount) return const SizedBox.shrink();
      return SnoozeButton(
        minutes: minutes,
        isLast: count == SnoozeRules.maximumCount - 1,
        warning: mayMiss ? context.l10n.snoozeMayMiss : null,
        onPressed: () {
          // 해제로 화면이 바뀌기 전에 문구를 만들 재료를 붙잡음
          final l10n = context.l10n;
          final snooze = ref.read(snoozeSessionProvider);
          final messengerContext = context;
          unawaited(() async {
            final outcome = await snooze.snooze(
              widget.session,
              (minutes) async => SnoozeTexts(
                arrivedLabel: l10n.alertScreenArrived,
                waitingText: l10n.snoozeWaitingBody(minutes),
                missedText: l10n.snoozeMissed,
                stopLabel: l10n.alertScreenDismiss,
                openLabel: l10n.alertAlarmOpenApp,
              ),
            );
            if (outcome != SnoozeOutcome.failed) return;
            // 알람은 계속 울리는 중
            if (messengerContext.mounted) {
              messengerContext.showToast(l10n.snoozeFailed);
            }
          }());
        },
      );
    },
  );
}
