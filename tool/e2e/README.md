# 도착 알림 e2e (Android 에뮬레이터·실기기)

"도착하면 울린다"를 앱 배포 전에 에뮬레이터에서 처음부터 끝까지 확인한다 (#345, 결정 085).

**고정할 것과 agent 가 판단할 것을 나눴다.** 화면이 자주 바뀌는 시기라 화면 조작까지 고정하면 기능이 멀쩡해도 깨진다.

| 구분 | 맡는 것 | 위치 |
|---|---|---|
| 고정 | 위치 이동, 화면 끄기, 프로세스 종료, DB 잠금, 로그·시스템 기록 판정 | `arrival_alert.sh` |
| agent | 장소 등록 같은 화면 조작, 알림 화면 캡처 확인, 실패 원인 찾기, 변경에 맞는 시나리오 추가 | `flows/add_place.yaml` (깨지면 고치거나 직접 등록) |

## 순서

```bash
export PATH="$HOME/Library/Android/sdk/platform-tools:$PATH"
flutter build apk --debug                                    # DB 잠금 주입 수신기는 디버그 빌드에만 있다
tool/e2e/arrival_alert.sh prepare build/app/outputs/flutter-apk/app-debug.apk
maestro --device emulator-5554 test tool/e2e/flows/add_place.yaml   # 또는 agent 가 화면으로 등록
tool/e2e/arrival_alert.sh all                                # 시나리오 3개, 약 10분
```

기기는 `ANDROID_SERIAL` 로 고른다 (기본 `emulator-5554`). Google Play 시스템 이미지여야 한다 (위치·지오펜스가 Play 서비스를 쓴다).

## 출시 전 필수 게이트 (#428)

앱 업데이트 직후 도착 알림이 하루 종일 빠진 사고(#425)가 단위 테스트로는 안 보였다. 출시 전에 아래 한 줄을 돌리고 결과 표를 릴리스 PR 에 댓글로 남긴다.

```bash
flutter build apk --debug                                         # 새 빌드
# 이전 출시: git worktree add --detach /tmp/prev v{이전 버전} > 같은 방법으로 디버그 빌드
ANDROID_SERIAL=<기기> tool/e2e/arrival_alert.sh release /tmp/prev/build/app/outputs/flutter-apk/app-debug.apk build/app/outputs/flutter-apk/app-debug.apk
```

순서: 이전 출시 설치 > 장소 등록 > `app_updated` > `screen_off` > `process_killed` > `db_locked` > `force_stopped` > `fresh_install`. 표 끝의 `<!-- earloc-e2e-gate sha=... result=PASS|FAIL -->` 가 시험한 커밋과 결과다.

실기기는 `geo fix` 가 없어 디버그 전용 `E2eMockLocationReceiver` 가 융합 위치에 모의 좌표를 넣는다 (`prepare` 가 `mock_location` 을 허용). 스토어 앱이 깔린 기기에서는 패키지가 같아 돌리지 않는다.

## CI 자동 게이트 (#428)

push 로 시작하는 스토어 배포(`PROJECT-FLUTTER-ANDROID-PLAYSTORE-CICD.yaml` · `PROJECT-FLUTTER-IOS-TESTFLIGHT.yaml`)는 맨 앞에서 `PROJECT-FLUTTER-ARRIVAL-E2E-GATE.yaml` 을 부른다. GitHub 러너의 Google APIs 에뮬레이터에서 `app_updated` · `process_killed` · `fresh_install` 3개를 돌리고, 하나라도 실패하면 스토어 업로드 잡이 건너뛰어진다. 이전 출시는 직전 `v*` 태그의 디버그 빌드다.

- 시간: 빌드 2개 + 에뮬레이터 시나리오 3개, 약 25분 (실행 요약에 표가 남는다).
- 긴급 우회: 레포 변수 `E2E_GATE_BYPASS_REASON` 에 사유를 적으면 건너뛰고 사유를 실행 요약에 남긴다. 끝나면 변수를 지운다.
- 수동 실행(`workflow_dispatch`)은 같은 커밋이 push 에서 통과했으므로 게이트를 다시 돌리지 않는다.
- 템플릿이 스토어 워크플로우를 덮어쓰면 `arrival-e2e-gate` 잡과 `prepare-build` 의 `needs` 가 사라진다. 템플릿 반영 PR 에서 두 줄이 남았는지 확인한다.
- 이 게이트는 에뮬레이터만 본다. 실기기(Galaxy·iPhone) 확인은 배포 직후 필수이고 이슈에 결과를 남긴다.

## 필수 시나리오

| 시나리오 | 하는 일 | 막으려는 것 |
|---|---|---|
| `screen_off` | 홈으로 내리고 화면 끔 > 걸어서 진입 | 주머니 속 기본 상황 |
| `process_killed` | 앱 프로세스를 kill -9 > 15초 뒤 진입 | 메모리 부족·크래시 뒤 감시가 안 살아나는 것 (#134) |
| `db_locked` | 마지막 걸음 직전 DB 쓰기 잠금 8초 > 잠긴 채 진입 | 판정이 DB 잠금으로 빠지는 것 (#337) |
| `force_stopped` | 강제 중지 > 앱 다시 열기 > 진입 | 강제 중지 뒤 다시 열어도 감시가 안 살아나는 것. 강제 중지 동안은 OS 가 모든 앱의 지오펜스를 끊어 울릴 수 없다 |
| `app_updated` | 이전 출시 위에 새 빌드 덮어쓰기, 앱 안 엶 > 진입 | 업데이트 재시작 뒤 판정이 DB 잠김으로 굳는 것 (#425) |
| `fresh_install` | 지우고 새로 설치 > 장소 등록 > 진입 | 첫 설치에서 감시가 시작되지 않는 것 |

각 시나리오는 1.5km 밖에서 6초마다 150m 씩 걸어 들어온다 (위치 튐 임계 300km/h 아래). 끝나면 알림을 끄고 다시 걸어 나간다.

## 판정

| 확인 | 근거 로그 |
|---|---|
| 엔진 결정 | `diagnostic.bg.log` `decision ... transition=entered -> alert` |
| 네이티브 발화 | `diagnostic.log` (회전된 `diagnostic.1.log.gz` 포함) `alert started place=`, 엔진 결정 줄과의 시각 차이 30초 이하 |
| 알림 화면 | `diagnostic.app.log` `alert session promoted place=` |
| 상태바 알림 | `dumpsys notification` 의 `channel=ear_loc_alert_session` |
| 끄기 | `diagnostic.app.log` `session dismissed place=` |

결과는 화면과 `build/e2e/arrival_alert_{UTC}.md` 에 표로 남고, 하나라도 FAIL 이면 종료 코드 1 이다.

시나리오마다 엔진 결정 > 네이티브 발화 > 화면 승격 시각을 `[e2e] timeline` 으로 출력한다 (`build/e2e/timeline_{시나리오}.txt`). 실패하면 `logcat_{시나리오}.txt` 와 그 요약도 남겨, CI 아티팩트를 받지 않아도 실행 로그만으로 원인을 볼 수 있다.

## 에뮬레이터로 못 보는 것

- **앱 진동이 계속 울리는지.** vibration 플러그인이 Android 에서 실물 기기가 아니면 진동기 없음으로 답한다. 에뮬레이터 로그에는 `vibration skipped reason=no_vibrator` 가 남는다. 네이티브 첫 진동은 `dumpsys vibrator_manager` 에 남는다.
- 이어폰 연결, 실제 이동, 제조사 배터리 정책, iOS. 실기기로 확인한다.

## 막히면

- `INSTALL_FAILED_INSUFFICIENT_STORAGE` > `prepare` 가 지우고 새로 설치한다. 그래도 모자라면 테스트와 무관한 구글 앱 업데이트를 되돌린다 (`pm uninstall-system-updates com.google.android.youtube` 등). Play 서비스·WebView 는 건드리지 않는다.
- 진입했는데 `decision` 이 없다 > `diagnostic.bg.log` 에서 `no_alert (reason=...)` 를 본다. `location_jump` 면 이전 위치에서 너무 멀리 한 번에 옮긴 것이다.
