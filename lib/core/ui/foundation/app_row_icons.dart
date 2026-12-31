import 'package:flutter/material.dart';

/// 설정형 줄 아이콘의 원본: 뜻 하나 > 아이콘 하나, 선(outline) 모양
///
/// 같은 뜻의 시트 머리 아이콘도 여기서 읽는다. 상태·방향 아이콘 중 방향은
/// `AlertDirection.outlinedIcon` 이 원본
abstract final class AppRowIcons {
  // 알림
  static const IconData arrivalHistory = Icons.history_outlined;
  static const IconData routine = Icons.route_outlined;
  static const IconData vibrationIntensity = Icons.vibration_outlined;
  static const IconData vibrationPattern = Icons.graphic_eq_outlined;
  static const IconData alertVolume = Icons.tune_outlined;
  static const IconData bluetoothDevices = Icons.headphones_outlined;
  static const IconData alertSoundSwitch = Icons.volume_up_outlined;
  static const IconData alertSound = Icons.music_note_outlined;
  static const IconData lockScreenAlarm = Icons.alarm_outlined;
  static const IconData snooze = Icons.snooze_outlined;
  static const IconData shareApp = Icons.ios_share_outlined;
  static const IconData vibrationCheck = Icons.troubleshoot_outlined;
  static const IconData watch = Icons.watch_outlined;
  static const IconData schedule = Icons.schedule_outlined;

  // 상태
  static const IconData stateOn = Icons.check_circle_outlined;
  static const IconData stateMissing = Icons.error_outlined;

  // 일반
  static const IconData language = Icons.language_outlined;
  static const IconData themeMode = Icons.contrast_outlined;
  static const IconData accentColor = Icons.palette_outlined;
  static const IconData coachMark = Icons.help_outline;

  // 문제 해결
  static const IconData diagnostics = Icons.receipt_long_outlined;
  static const IconData problemReport = Icons.mail_outlined;

  // 백업
  static const IconData exportPlaces = Icons.upload_file_outlined;
  static const IconData importPlaces = Icons.file_open_outlined;
  static const IconData autoBackup = Icons.backup_outlined;
  static const IconData backupFolder = Icons.folder_outlined;
  static const IconData cloudSync = Icons.cloud_sync_outlined;
  static const IconData account = Icons.account_circle_outlined;

  // 정보
  static const IconData terms = Icons.description_outlined;
  static const IconData privacy = Icons.privacy_tip_outlined;
  static const IconData adPrivacy = Icons.ads_click_outlined;
  static const IconData licenses = Icons.gavel_outlined;
  static const IconData appVersion = Icons.info_outlined;
  static const IconData proPlan = Icons.workspace_premium_outlined;

  // 장소·기록
  static const IconData place = Icons.place_outlined;
  static const IconData routineExclusive = Icons.toggle_off_outlined;
  static const IconData mostVisitedPlace = Icons.star_outline;

  // 개발자 도구
  static const IconData buildFlavor = Icons.science_outlined;
  static const IconData adUnit = Icons.ad_units_outlined;
  static const IconData geofenceResync = Icons.my_location_outlined;
  static const IconData copy = Icons.copy_all_outlined;
  static const IconData reset = Icons.restart_alt_outlined;
  static const IconData reviewRequest = Icons.rate_review_outlined;
  static const IconData onboardingReplay = Icons.replay_outlined;
  static const IconData planActual = Icons.verified_outlined;
  static const IconData planForcedFree = Icons.money_off_outlined;
  static const IconData planShown = Icons.visibility_outlined;
  static const IconData planStored = Icons.save_outlined;
  static const IconData purchaseOrder = Icons.confirmation_number_outlined;
}
