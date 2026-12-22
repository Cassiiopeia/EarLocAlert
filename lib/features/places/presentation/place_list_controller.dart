import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/diagnostics/log_format.dart';
import '../data/place_repository_provider.dart';
import '../../../core/domain/alert_direction.dart';
import '../../../core/domain/alert_schedule.dart';
import '../../../core/domain/alert_sound.dart';
import '../../../core/domain/vibration_pattern.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/entitlement/feature_access_controller.dart';
import '../domain/alert_place.dart';
import '../domain/place_validator.dart';

part 'place_list_controller.g.dart';

/// 위치 목록 스트림 (docs/04-CONVENTIONS.md — 화면 데이터는 Provider 에)
@riverpod
Stream<List<AlertPlace>> placeList(Ref ref) {
  return ref.watch(placeRepositoryProvider).watchAll();
}

/// 위치 조작 컨트롤러
@riverpod
class PlaceActions extends _$PlaceActions {
  @override
  void build() {}

  /// 저장. 검증 오류가 있으면 저장하지 않고 오류 목록을 반환한다.
  Future<List<PlaceValidationError>> save({
    String? id,
    required String name,
    required double latitude,
    required double longitude,
    required int radiusMeters,
    required AlertDirection direction,
    required bool soundEnabled,

    /// 빈 목록이면 항상 알림 (이슈 #81)
    List<AlertSchedule> schedules = const [],

    /// 이 장소에 쓸 알림음 (이슈 #121)
    AlertSound sound = AlertSound.fallback,

    /// 이 장소 진동 패턴 (#311). null 이면 기본 패턴 설정 따름
    VibrationPattern? vibrationPattern,

    /// 첫 알림 뒤 끔 (#328)
    bool ringsOnce = false,
  }) async {
    final repo = ref.read(placeRepositoryProvider);
    final isNew = id == null;

    final errors = PlaceValidator.validate(
      name: name,
      radiusMeters: radiusMeters,
      latitude: latitude,
      longitude: longitude,
      currentCount: await repo.count(),
      maxPlaces: ref.read(featureAccessControllerProvider).placeLimit,
      isNew: isNew,
      schedules: schedules,
    );
    if (errors.isNotEmpty) {
      Diagnostics.log(
        'place',
        'place save rejected name=$name reason=${errors.map((e) => e.name).join(",")}',
      );
      return errors;
    }

    final existing = isNew ? null : await repo.findById(id);
    await repo.save(
      AlertPlace(
        // 저장 전에 앱이 식별자를 만든다 (docs/03-DOMAIN.md)
        id: id ?? IdGenerator.generate(),
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
        direction: direction,
        soundEnabled: soundEnabled,
        sound: sound,
        vibrationPattern: vibrationPattern,
        ringsOnce: ringsOnce,
        schedules: schedules,
        enabled: existing?.enabled ?? true,
        createdAt: existing?.createdAt ?? DateTime.now().toUtc(),
      ),
    );
    // 등록한 장소와 반경이 판정의 입력이다 — 어긋난 좌표를 나중에
    // 확인할 수 있어야 한다 (이슈 #106)
    Diagnostics.log(
      'place',
      // id 를 함께 남긴다 (이슈 #127) — 지오펜스·판정 로그는 id 로만
      // 나오므로, 이름만 있으면 같은 장소인지 대조할 수 없다
      'place ${isNew ? "added" : "updated"} id=${shortId(id ?? "new")} '
          'name=${name.trim()} '
          'lat=$latitude lng=$longitude radius=${radiusMeters}m '
          'direction=${direction.name} sound=$soundEnabled '
          'tone=${sound.storageValue} '
          'vibration=${vibrationPattern?.name ?? "default"} '
          'schedules=${schedules.length} once=$ringsOnce',
    );
    return const [];
  }

  /// 활성/비활성 토글 (F1.7) — 삭제하지 않고 잠시 끄는 수단
  Future<void> setEnabled(String id, {required bool enabled}) {
    // 꺼둔 장소는 감시되지 않는다 — "왜 안 울렸나"의 가장 단순한 답이다
    Diagnostics.log(
      'place',
      'place ${enabled ? "enabled" : "disabled"} id=${shortId(id)}',
    );
    return ref.read(placeRepositoryProvider).setEnabled(id, enabled: enabled);
  }

  /// 삭제. 되돌리기(undo)를 위해 삭제된 장소를 반환한다.
  Future<AlertPlace?> delete(String id) async {
    final repo = ref.read(placeRepositoryProvider);
    final place = await repo.findById(id);
    if (place == null) return null;

    await repo.delete(id);
    // 지오펜스 상태는 목록이 바뀌면 app 계층 동기화가 지운다 (#276) —
    // places 가 geofence 저장소를 직접 부르지 않는다
    Diagnostics.log(
      'place',
      'place deleted id=${shortId(id)} name=${place.name}',
    );
    return place;
  }

  /// undo — 삭제했던 장소를 그대로 되살린다
  Future<void> restore(AlertPlace place) async {
    final repo = ref.read(placeRepositoryProvider);
    // 되돌리기도 상한을 지킨다 — 지운 사이 새로 추가했으면 무료 상한을 넘을 수 있다 (#294)
    final placeLimit = ref.read(featureAccessControllerProvider).placeLimit;
    final placeCount = await repo.count();
    if (placeCount >= placeLimit) {
      Diagnostics.log(
        'place',
        'place restore skipped id=${shortId(place.id)} '
            'reason=limit_reached count=$placeCount limit=$placeLimit',
      );
      return;
    }
    await repo.save(place);
    // 되돌리기도 장소 추가다 — 판정 로그와 대조하려면 id·좌표가 있어야 한다 (#274)
    Diagnostics.log(
      'place',
      'place restored id=${shortId(place.id)} name=${place.name} '
          'lat=${place.latitude} lng=${place.longitude} '
          'radius=${place.radiusMeters}m direction=${place.direction.name}',
    );
  }
}
