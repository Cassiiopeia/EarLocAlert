part of '../place_form_screen.dart';

// 폼의 동작 버튼: 떠 있는 저장 버튼과 그 뒤 띠, 맨 끝의 삭제 버튼

/// 편집 중인 장소를 지우는 버튼 (이슈 #205, #285 로 화면에서 떼어냈다).
///
/// 주 동작(저장)이 FilledButton 한 자리뿐이어야 위계가 갈리지 않는다
/// (design_system_test) — 삭제는 TextButton 에 옅은 색을 입힌다.
class _PlaceFormDeleteButton extends StatelessWidget {
  const _PlaceFormDeleteButton({required this.onPressed});

  /// null 이면 저장·삭제 중이라 눌리지 않는다
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.delete_outlined),
      label: Text(context.l10n.placeFormDelete),
      style: TextButton.styleFrom(
        backgroundColor: context.appColors.danger.withValues(alpha: 0.12),
        foregroundColor: context.appColors.danger,
      ),
    );
  }
}

/// 떠 있는 저장 버튼 뒤의 띠 (#285 로 화면에서 떼어냈다).
///
/// 떠 있는 버튼 뒤로 글자가 비쳐 지저분했다 — 바탕색으로 서서히 덮는
/// 띠를 깐다 (이슈 #272). 누름은 막지 않는다. `Stack` 의 바로 아래 자식이다.
class _PlaceFormSaveButtonScrim extends StatelessWidget {
  const _PlaceFormSaveButtonScrim();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        child: Container(
          height:
              AppSpacing.md * 2 +
              AppControlSize.primaryButton +
              MediaQuery.paddingOf(context).bottom,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.appColors.background.withValues(alpha: 0),
                context.appColors.background,
              ],
              stops: const [0, 0.45],
            ),
          ),
        ),
      ),
    );
  }
}

/// 본문 위에 떠 있는 저장 버튼 (이슈 #254 후속, #285 로 화면에서 떼어냈다).
///
/// 주 동작(저장)이 FilledButton 한 자리뿐이어야 위계가 갈리지 않는다.
/// `Stack` 의 바로 아래 자식이다.
class _PlaceFormFloatingSaveButton extends StatelessWidget {
  const _PlaceFormFloatingSaveButton({
    required this.label,
    required this.onPressed,
  });

  final String label;

  /// null 이면 저장 중이라 눌리지 않는다
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.md,
      child: SafeArea(
        top: false,
        child: FilledButton(onPressed: onPressed, child: Text(label)),
      ),
    );
  }
}
