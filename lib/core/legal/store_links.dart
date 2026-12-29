/// 스토어의 이 앱 주소: 친구에게 알려줄 때 씀 (#564)
abstract final class StoreLinks {
  static const appStore = 'https://apps.apple.com/app/id6755805664';
  static const playStore =
      'https://play.google.com/store/apps/details?id=kr.suhsaechan.ear_loc_alert';

  /// 소개 한 문장 + 두 스토어. 장소·위치·계정 값은 받지 않음
  static String shareText(String introduction) =>
      '$introduction\niPhone: $appStore\nAndroid: $playStore';
}
