#!/usr/bin/env bash
# 도착 알림 e2e (Android 에뮬레이터·실기기, #345 #428): 환경 조작 + 로그 판정
#
# 사용:
#   tool/e2e/arrival_alert.sh prepare <debug apk>   설치 > 권한 > 대기 위치(장소 밖)
#   tool/e2e/arrival_alert.sh run <시나리오>          screen_off | process_killed | db_locked | force_stopped | app_updated | fresh_install
#   tool/e2e/arrival_alert.sh all                    설치된 앱으로 시나리오 4개 (업데이트·새 설치 제외)
#   tool/e2e/arrival_alert.sh release <이전 출시 apk> <새 apk>   출시 전 필수 게이트: 전부 + 결과 표식
#
# 장소 등록은 화면 조작이라 고정하지 않는다 > flows/add_place.yaml 을 Maestro 로 돌리거나 agent 가 직접 등록
# 결과: 표준 출력 + build/e2e/arrival_alert_{UTC}.md (실패 시 종료 코드 1)
set -uo pipefail

PACKAGE="kr.suhsaechan.ear_loc_alert"
DEVICE="${ANDROID_SERIAL:-emulator-5554}"
PLACE_NAME="${E2E_PLACE_NAME:-E2E Arrival}"
# 장소 중심 (flows/add_place.yaml 과 같은 값)
PLACE_LAT="37.5665"
PLACE_LNG="126.9780"
# 대기 위치: 북쪽 10걸음 (150m x 10 = 1.5km, 근접 구간 안이라 정밀 추적이 돈다)
STEP_LAT_DEGREES="0.00135"
STEP_COUNT=10
# 걸음 간격 (6초 x 150m = 90km/h, 위치 튐 임계 300km/h 아래)
STEP_SECONDS=6
# 발화 판정 대기 상한
FIRE_TIMEOUT_SECONDS=90
# 엔진 결정을 본 뒤 네이티브 발화 줄을 기다리는 상한 (kill 직후 콜드 엔진에서 판정 줄과 발화 줄 사이가 3~4초까지 벌어짐)
NATIVE_FIRE_TIMEOUT_SECONDS=30
# DB 잠금 유지 (busy_timeout 5초 + 판정 재시도 3회 안에서 풀리는 길이)
DB_LOCK_SECONDS=8

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
REPORT_DIR="$ROOT_DIR/build/e2e"
REPORT_FILE="$REPORT_DIR/arrival_alert_$(date -u +%Y%m%dT%H%M%SZ).md"
FAILED=0

adb_device() { adb -s "$DEVICE" "$@"; }
device_now() { adb_device shell date -u +%Y-%m-%dT%H:%M:%S | tr -d '\r'; }

# 앱 진단 로그 읽기: diagnostic.log(네이티브) · diagnostic.bg.log(감시 엔진) · diagnostic.app.log(화면)
# 네이티브 로그는 2MB 에서 diagnostic.1.log.gz 로 통째 보관되고 비워진다 > 보관본도 함께 읽어야 방금 쓴 줄을 놓치지 않음
read_log_since() {
  local file_name="$1" since="$2"
  {
    if [ "$file_name" = "diagnostic.log" ]; then
      adb_device exec-out "run-as $PACKAGE cat files/diagnostic.1.log.gz" 2>/dev/null | gzip -dc 2>/dev/null
    fi
    adb_device shell "run-as $PACKAGE cat files/$file_name" 2>/dev/null
  } | tr -d '\r' | awk -v since="$since" '$1 >= since'
}

# 패턴에 맞는 첫 줄의 시각 (없으면 빈 값)
first_log_time() {
  local file_name="$1" pattern="$2" since="$3"
  read_log_since "$file_name" "$since" | grep -E "$pattern" | head -1 | awk '{print $1}'
}

# 두 시각(ISO, UTC) 사이 초 (소수 1자리)
seconds_between() {
  python3 - "$1" "$2" <<'PY'
import sys
from datetime import datetime
def parse(value):
    return datetime.strptime(value.rstrip("Z")[:23], "%Y-%m-%dT%H:%M:%S.%f")
try:
    print(f"{(parse(sys.argv[2]) - parse(sys.argv[1])).total_seconds():.1f}")
except Exception:
    print("?")
PY
}

# 판정에서 발화·승격까지 각 단계 시각 (실패 분석용, CI 로그에 그대로 남김)
print_alert_timeline() {
  local scenario="$1" since="$2"
  {
    echo "[e2e] timeline $scenario since=$since"
    echo "  -- diagnostic.bg.log (engine)"
    read_log_since diagnostic.bg.log "$since" \
      | grep -E "watch engine started|-> alert|alert raised|pending.*saved|decision failed|decision retry|event write deferred|engine call rejected" \
      | tail -12 | cut -c1-220 | sed 's/^/  /'
    echo "  -- diagnostic.log (native)"
    read_log_since diagnostic.log "$since" \
      | grep -E "\[alert\]|\[engine\]|watch service (created|destroyed)|service start requested|watch engine started|exit reason|precise tracking (started|stopped)" \
      | tail -20 | cut -c1-220 | sed 's/^/  /'
    echo "  -- diagnostic.app.log (app)"
    read_log_since diagnostic.app.log "$since" \
      | grep -E "pending alert|alert session promoted|alert promotion failed|ringing alert|session dismissed|onboarding (finished|exit)" \
      | tail -8 | cut -c1-220 | sed 's/^/  /'
  } | tee -a "$REPORT_DIR/timeline_${scenario}.txt"
}

# 실패한 시나리오의 기기 로그 일부 (앱 프로세스·서비스 재시작·크래시)
print_failure_logcat() {
  local scenario="$1"
  mkdir -p "$REPORT_DIR"
  adb_device logcat -d -t 3000 2>/dev/null > "$REPORT_DIR/logcat_${scenario}.txt" || true
  echo "[e2e] logcat excerpt $scenario"
  grep -E "ear_loc_alert|AlertWatchService|Scheduling restart|FATAL EXCEPTION|AndroidRuntime|lowmemorykiller" \
    "$REPORT_DIR/logcat_${scenario}.txt" 2>/dev/null | grep -vE "glFenceSync|EGL fence" | tail -40 | cut -c1-240 | sed 's/^/  /'
}

# 패턴이 나올 때까지 대기 (찾으면 0, 시간 초과 1)
wait_for_log() {
  local file_name="$1" pattern="$2" since="$3" timeout_seconds="$4"
  local waited=0
  while [ "$waited" -lt "$timeout_seconds" ]; do
    if read_log_since "$file_name" "$since" | grep -qE "$pattern"; then return 0; fi
    sleep 3; waited=$((waited + 3))
  done
  return 1
}

# 위치 고정: 중심에서 북쪽으로 step 걸음 (geo fix 는 경도 먼저)
set_position_step() {
  local step="$1"
  local latitude
  latitude=$(python3 -c "print(round($PLACE_LAT + $STEP_LAT_DEGREES * $step, 6))")
  if [[ "$DEVICE" == emulator-* ]]; then
    adb_device emu geo fix "$PLACE_LNG" "$latitude" >/dev/null
  else
    # 실기기: 디버그 전용 모의 위치 수신기 (#428, prepare 에서 mock_location 허용)
    adb_device shell am broadcast -n "$PACKAGE/.E2eMockLocationReceiver" \
      --es lat "$latitude" --es lng "$PLACE_LNG" >/dev/null
  fi
}

# 실기기: 앱 프로세스가 죽으면 모의 위치가 풀려 진짜 위치가 판정 기준이 된다
# 위치 튐 규칙(시속 300km 초과)이 진짜 위치와 모의 좌표의 거리 때문에 한동안 새 좌표를 무시함
# > 대기 위치를 다시 주입하고, 엔진이 그 좌표를 받아들일 때까지 기다림 (최대 600초, Galaxy 에서 약 320초, 에뮬레이터는 해당 없음)
settle_mock_position() {
  [[ "$DEVICE" == emulator-* ]] && return 0
  local since waiting_latitude waited=0
  since=$(device_now)
  waiting_latitude=$(python3 -c "print(round($PLACE_LAT + $STEP_LAT_DEGREES * $STEP_COUNT, 6))")
  while [ "$waited" -lt 600 ]; do
    set_position_step "$STEP_COUNT"
    sleep 10; waited=$((waited + 10))
    # 받아들여진 결정만 인정 (무시된 결정은 "-> ignored")
    if read_log_since diagnostic.bg.log "$since" | grep -F "lat=$waiting_latitude" | grep -q "no_alert (inspected"; then
      echo "[e2e] mock position accepted after ${waited}s"
      return 0
    fi
  done
  echo "[e2e] mock position was not accepted within 600s"
  return 1
}

# 대기 위치 > 장소 중심 (stop_before 걸음에서 멈춤: DB 잠금 주입용)
walk_in() {
  local stop_before="${1:-0}"
  local step
  for step in $(seq "$STEP_COUNT" -1 "$stop_before"); do
    set_position_step "$step"; sleep "$STEP_SECONDS"
  done
}

# 장소 중심 > 대기 위치 (다음 시나리오가 다시 밖에서 시작하도록)
walk_out() {
  local step
  for step in $(seq 1 "$STEP_COUNT"); do
    set_position_step "$step"; sleep "$STEP_SECONDS"
  done
  sleep 20
}

send_screen_off() {
  adb_device shell input keyevent KEYCODE_HOME
  sleep 2
  adb_device shell input keyevent KEYCODE_SLEEP
  sleep 3
}

# 화면의 "알림 끄기" 요소를 찾아 누름 (요소 기준, 좌표 하드코딩 없음)
# 플러터 접근성 트리는 첫 덤프 뒤에야 켜지는 경우가 있어 최대 6번 다시 읽음
dismiss_alert() {
  adb_device shell input keyevent KEYCODE_WAKEUP
  local attempt center=""
  for attempt in 1 2 3 4 5 6; do
    adb_device shell uiautomator dump /sdcard/e2e_window.xml >/dev/null 2>&1
    # 영어 기기의 끄기 버튼 이름("Dismiss")이 디버그 광고 검증 창의 "Dismiss" 와 같다 > 가장 넓은 버튼을 고름
    center=$(adb_device shell cat /sdcard/e2e_window.xml | python3 -c '
import re, sys
xml = sys.stdin.read()
pattern = r"(?:content-desc|text)=\"(?:Dismiss|알림 끄기)\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\""
buttons = [tuple(map(int, m.groups())) for m in re.finditer(pattern, xml)]
if buttons:
    left, top, right, bottom = max(buttons, key=lambda box: box[2] - box[0])
    print((left + right) // 2, (top + bottom) // 2)
')
    [ -n "$center" ] && break
    # 1.61.2 게이트: app_updated 의 끄기 버튼만 못 찾음 > 시스템 응답 없음 창이 덮었을 수 있어 닫고 다시 찾음 (#428)
    dismiss_anr_dialogs
    sleep 3
  done
  if [ -z "$center" ]; then
    echo "[e2e] dismiss button not found"
    # 그때 화면을 CI 로그에 바로 남김 (아티팩트를 못 받아도 원인이 보이게)
    adb_device shell dumpsys activity activities 2>/dev/null | grep -m2 -E "topResumedActivity|mResumedActivity" | sed 's/^ */  /'
    adb_device shell cat /sdcard/e2e_window.xml 2>/dev/null | python3 -c '
import re, sys
xml = sys.stdin.read()
texts = [t for t in re.findall(r"(?:text|content-desc)=\"([^\"]+)\"", xml) if t.strip()]
print("  visible: " + " | ".join(texts[:25])[:600])
' 2>/dev/null || true
    # 화면이 왜 바뀌었는지 가릴 수 있게 앱 로그 끝부분도 남김
    read_log_since diagnostic.app.log 1970 | tail -15 | cut -c1-200 | sed 's/^/  /'
    # 실패 화면을 리포트에 남김 (마지막 덤프와 스크린샷)
    mkdir -p "$REPORT_DIR"
    adb_device pull /sdcard/e2e_window.xml "$REPORT_DIR/dismiss_failed_$(date +%H%M%S).xml" >/dev/null 2>&1 || true
    adb_device exec-out screencap -p > "$REPORT_DIR/dismiss_failed_$(date +%H%M%S).png" 2>/dev/null || true
    return 1
  fi
  # shellcheck disable=SC2086
  adb_device shell input tap $center
}

record_result() {
  local scenario="$1" check="$2" result="$3" evidence="$4"
  echo "| $scenario | $check | $result | $evidence |" | tee -a "$REPORT_FILE"
  if [ "$result" = "FAIL" ]; then FAILED=1; fi
}

# 판정 4단계: 엔진 결정 > 네이티브 발화 > 화면 승격 > 상태바 알림
# 각 단계는 시나리오 시작 뒤의 로그로 본다. 화면 승격은 네이티브 발화가 띄우므로,
# 네이티브 발화 줄은 승격 줄이 나온 뒤에도 다시 확인한다 (#428: 승격은 있는데 발화 확인만 시간 초과로 FAIL 난 적이 있음)
assert_alert_fired() {
  local scenario="$1" since="$2"
  local place_pattern="name=$PLACE_NAME"
  local decision_pattern="decision .*$place_pattern transition=entered -> alert"
  local native_pattern="alert started place=$PLACE_NAME"
  local promoted_pattern="alert session promoted place=$PLACE_NAME"
  local failed_before=$FAILED
  if wait_for_log diagnostic.bg.log "$decision_pattern" "$since" "$FIRE_TIMEOUT_SECONDS"; then
    record_result "$scenario" "engine decision" PASS "decision -> alert"
  else
    local last_decision
    last_decision=$(read_log_since diagnostic.bg.log "$since" | grep -E "decision" | tail -1 | cut -c1-160)
    record_result "$scenario" "engine decision" FAIL "last: ${last_decision:-none}"
  fi
  wait_for_log diagnostic.log "$native_pattern" "$since" "$NATIVE_FIRE_TIMEOUT_SECONDS"
  local promoted=0
  if wait_for_log diagnostic.app.log "$promoted_pattern" "$since" 30; then promoted=1; fi
  # 판정 > 발화 > 승격 시각: 발화가 판정보다 늦게 남는 정도를 근거로 남긴다
  local decision_time native_time promoted_time
  decision_time=$(first_log_time diagnostic.bg.log "$decision_pattern" "$since")
  native_time=$(first_log_time diagnostic.log "$native_pattern" "$since")
  promoted_time=$(first_log_time diagnostic.app.log "$promoted_pattern" "$since")
  if [ -n "$native_time" ]; then
    local lag="?"
    [ -n "$decision_time" ] && lag=$(seconds_between "$decision_time" "$native_time")
    # 늦은 발화는 확인 시점이 아니라 로그 시각 차이로 가른다 (확인 주기에 좌우되지 않게)
    if [ "$lag" != "?" ] && python3 -c "import sys; sys.exit(0 if float('$lag') > $NATIVE_FIRE_TIMEOUT_SECONDS else 1)"; then
      record_result "$scenario" "native fire" FAIL "alert started ${lag}s after decision (limit ${NATIVE_FIRE_TIMEOUT_SECONDS}s)"
    else
      record_result "$scenario" "native fire" PASS "alert started ${lag}s after decision"
    fi
  else
    record_result "$scenario" "native fire" FAIL "no alert started"
  fi
  if [ "$promoted" -eq 1 ]; then
    local promote_lag="?"
    [ -n "$native_time" ] && [ -n "$promoted_time" ] && promote_lag=$(seconds_between "$native_time" "$promoted_time")
    record_result "$scenario" "alert screen" PASS "session promoted ${promote_lag}s after fire"
  else
    record_result "$scenario" "alert screen" FAIL "no session promoted"
  fi
  if adb_device shell dumpsys notification --noredact | grep -q "pkg=$PACKAGE.*channel=ear_loc_alert_session"; then
    record_result "$scenario" "status bar notification" PASS "channel=ear_loc_alert_session"
  else
    record_result "$scenario" "status bar notification" FAIL "no session notification"
  fi
  # 단계별 시각은 늘 CI 로그에 남기고, 실패하면 기기 로그도 붙인다 (아티팩트를 못 받아도 원인을 볼 수 있게)
  print_alert_timeline "$scenario" "$since"
  if [ "$FAILED" -ne "$failed_before" ]; then
    print_failure_logcat "$scenario"
  fi
}

# 끄기 > 해제 확인 > 대기 위치 복귀
reset_after_scenario() {
  local scenario="$1" since="$2"
  dismiss_alert
  if wait_for_log diagnostic.app.log "session dismissed place=$PLACE_NAME" "$since" 20; then
    record_result "$scenario" "dismiss" PASS "session dismissed"
  else
    record_result "$scenario" "dismiss" FAIL "no session dismissed"
  fi
  walk_out
}

run_screen_off() {
  local since; since=$(device_now)
  send_screen_off
  walk_in
  assert_alert_fired screen_off "$since"
  reset_after_scenario screen_off "$since"
}

# 앱 프로세스 강제 종료 (메모리 부족·크래시와 같은 종료) 후 감시 복구 확인
run_process_killed() {
  local since; since=$(device_now)
  send_screen_off
  local process_id
  process_id=$(adb_device shell pidof "$PACKAGE" | tr -d '\r')
  if [ -n "$process_id" ]; then
    adb_device shell "run-as $PACKAGE kill -9 $process_id"
    record_result process_killed "process kill" PASS "killed pid=$process_id"
  else
    record_result process_killed "process kill" FAIL "app process not running"
  fi
  sleep 15
  settle_mock_position
  walk_in
  assert_alert_fired process_killed "$since"
  reset_after_scenario process_killed "$since"
}

# 마지막 걸음 직전에 DB 쓰기 잠금 > 잠긴 동안 진입
run_db_locked() {
  local since; since=$(device_now)
  send_screen_off
  walk_in 1
  adb_device shell am broadcast -n "$PACKAGE/.E2eDatabaseLockReceiver" --ei seconds "$DB_LOCK_SECONDS" >/dev/null
  set_position_step 0
  if wait_for_log diagnostic.log "db lock held seconds=$DB_LOCK_SECONDS" "$since" 10; then
    record_result db_locked "lock injected" PASS "held ${DB_LOCK_SECONDS}s"
  else
    record_result db_locked "lock injected" FAIL "debug receiver missing (release build?)"
  fi
  assert_alert_fired db_locked "$since"
  local retry_count
  retry_count=$(read_log_since diagnostic.bg.log "$since" | grep -c "decision retry reason=db_locked")
  record_result db_locked "lock retries (info)" INFO "retries=$retry_count"
  # 주입이 DB 를 깨뜨리면 이후 결과는 무의미 > 앱을 지우고 다시 준비해야 함
  if read_log_since diagnostic.bg.log "$since" | grep -q "database disk image is malformed"; then
    record_result db_locked "database intact" FAIL "malformed after injection, reinstall the app"
  else
    record_result db_locked "database intact" PASS "no malformed error"
  fi
  reset_after_scenario db_locked "$since"
}

# 강제 중지 > 앱 다시 열기 > 진입 (#428)
# 강제 중지 중에는 OS 가 지오펜스·브로드캐스트를 끊어 어떤 앱도 못 울림 > 다시 연 뒤 복구를 본다
run_force_stopped() {
  local since; since=$(device_now)
  adb_device shell am force-stop "$PACKAGE"
  record_result force_stopped "force stop" INFO "OS blocks alerts until the app is opened again"
  adb_device shell am start -n "$PACKAGE/.MainActivity" >/dev/null
  if wait_for_log diagnostic.app.log "geofence sync done registered=[1-9]" "$since" 30; then
    record_result force_stopped "reopen resync" PASS "geofences registered again"
  else
    record_result force_stopped "reopen resync" FAIL "no geofence sync after reopen"
  fi
  send_screen_off
  walk_in
  assert_alert_fired force_stopped "$since"
  reset_after_scenario force_stopped "$since"
}

# 이전 출시 위에 새 빌드 덮어쓰기 > 앱 안 열고 진입 (#425 사고 재현 경로)
# 전제: 이전 출시 빌드에 장소가 등록돼 있고 대기 위치(밖)에 있음
run_app_updated() {
  local new_apk="${E2E_NEW_APK:?E2E_NEW_APK (new debug apk) required}"
  local since; since=$(device_now)
  send_screen_off
  local version_before version_after
  version_before=$(installed_version)
  if adb_device install -r "$new_apk" >/dev/null; then
    version_after=$(installed_version)
    record_result app_updated "update install" PASS "$version_before -> $version_after (app not opened)"
  else
    record_result app_updated "update install" FAIL "install -r failed"
    return
  fi
  if wait_for_log diagnostic.log "recovery started reason=package_replaced" "$since" 30; then
    record_result app_updated "watch restarted" PASS "package_replaced recovery"
  else
    record_result app_updated "watch restarted" FAIL "no package_replaced recovery"
  fi
  sleep 10
  settle_mock_position
  walk_in
  assert_alert_fired app_updated "$since"
  assert_no_database_failure app_updated "$since"
  reset_after_scenario app_updated "$since"
}

# 지우고 새로 설치 > 장소 등록 > 진입
run_fresh_install() {
  local new_apk="${E2E_NEW_APK:?E2E_NEW_APK (new debug apk) required}"
  adb_device uninstall "$PACKAGE" >/dev/null 2>&1
  prepare_device "$new_apk"
  local since; since=$(device_now)
  if register_place; then
    record_result fresh_install "place registered" PASS "flows/add_place.yaml"
  else
    record_result fresh_install "place registered" FAIL "add_place flow failed (register by hand and rerun)"
    return
  fi
  sleep 20
  send_screen_off
  settle_mock_position
  walk_in
  assert_alert_fired fresh_install "$since"
  assert_no_database_failure fresh_install "$since"
  reset_after_scenario fresh_install "$since"
}

installed_version() {
  adb_device shell dumpsys package "$PACKAGE" | grep -m1 versionName | tr -d ' \r' | sed 's/versionName=//'
}

# 장소 등록 화면 조작 (Maestro): 최대 3회 시도, 실패하면 agent 가 직접 등록
# 시도마다 기기 상태를 확인 (CI 에뮬레이터가 부팅 직후 system_server 를 잃은 적이 있음)
register_place() {
  REGISTER_PLACE_CALL_COUNT=$((${REGISTER_PLACE_CALL_COUNT:-0} + 1))
  local call_number="$REGISTER_PLACE_CALL_COUNT"
  # 실패 원인 추적용: Maestro 출력·실패 화면을 리포트 폴더에 남김 (CI 아티팩트로 올라감)
  mkdir -p "$REPORT_DIR/maestro"
  local attempt
  for attempt in 1 2 3; do
    wait_device_ready
    if maestro --device "$DEVICE" test --debug-output "$REPORT_DIR/maestro/call${call_number}_attempt_$attempt" \
      "$ROOT_DIR/tool/e2e/flows/add_place.yaml" >"$REPORT_DIR/maestro/call${call_number}_attempt_$attempt.log" 2>&1; then
      return 0
    fi
    echo "[e2e] add_place attempt $attempt failed"
    adb_device exec-out screencap -p > "$REPORT_DIR/maestro/call${call_number}_attempt_${attempt}_screen.png" 2>/dev/null || true
    adb_device logcat -d -t 400 2>/dev/null | grep -E "flutter|ear_loc_alert|AndroidRuntime|FATAL|ANR in|Displayed|Activity" \
      > "$REPORT_DIR/maestro/call${call_number}_attempt_${attempt}_logcat.txt" || true
    print_place_failure "$REPORT_DIR/maestro/call${call_number}_attempt_$attempt.log"
  done
  return 1
}

# 장소 등록 실패 원인을 CI 로그에 바로 남김: Maestro 가 멈춘 단계 + 그때 화면에 보이던 글자·앞 화면
print_place_failure() {
  local maestro_log="$1"
  echo "  -- maestro (last steps)"
  grep -vE "^\s*$" "$maestro_log" 2>/dev/null | tail -15 | cut -c1-200 | sed 's/^/  /'
  echo "  -- screen"
  adb_device shell dumpsys activity activities 2>/dev/null | grep -m2 -E "topResumedActivity|mResumedActivity" | sed 's/^ */  /'
  adb_device shell uiautomator dump /sdcard/e2e_place.xml >/dev/null 2>&1
  adb_device shell cat /sdcard/e2e_place.xml 2>/dev/null | python3 -c '
import re, sys
xml = sys.stdin.read()
texts = [t for t in re.findall(r"(?:text|content-desc)=\"([^\"]+)\"", xml) if t.strip()]
print("  visible: " + " | ".join(texts[:25])[:600])
' 2>/dev/null || true
}

# 앱 예열: 한 번 띄워 첫 화면까지 기다린 뒤 종료 (부팅 직후 첫 실행의 느림을 미리 치름)
warm_up_app() {
  adb_device shell am start -W -n "$PACKAGE/.MainActivity" 2>&1 | grep -E "TotalTime|WaitTime|Status" || true
  sleep 30
  adb_device shell am force-stop "$PACKAGE"
}

# 실기기: 화면이 꺼져 있으면 화면 조작(Maestro)이 막힘 > 켜고 충전 중에는 유지 (에뮬레이터는 해당 없음)
keep_screen_awake() {
  [[ "$DEVICE" == emulator-* ]] && return 0
  # 처음 한 번만 원래 값을 기억 (0 끔, 1 AC, 2 USB, 3 AC+USB ...)
  if [ -z "${ORIGINAL_STAY_ON_VALUE:-}" ]; then
    ORIGINAL_STAY_ON_VALUE=$(adb_device shell settings get global stay_on_while_plugged_in | tr -d '\r')
  fi
  adb_device shell svc power stayon usb
  adb_device shell input keyevent KEYCODE_WAKEUP
  adb_device shell wm dismiss-keyguard
  sleep 2
}

# 종료 때 실기기의 화면 유지 설정을 원래대로
restore_screen_setting() {
  [[ "$DEVICE" == emulator-* ]] && return 0
  [ -n "${ORIGINAL_STAY_ON_VALUE:-}" ] || return 0
  adb_device shell settings put global stay_on_while_plugged_in "$ORIGINAL_STAY_ON_VALUE" >/dev/null 2>&1 || true
}

# CI 에뮬레이터 부하로 "Pixel Launcher isn't responding" 창이 앱을 덮으면 화면 조작이 막힌다.
# hide_error_dialogs 를 켜도 런처 ANR 창은 뜬 적이 있어(1.61.1 게이트), 보이면 "Wait" 를 눌러 닫는다 (#428)
dismiss_anr_dialogs() {
  local i target
  for i in 1 2 3; do
    adb_device shell uiautomator dump /sdcard/e2e_anr.xml >/dev/null 2>&1 || return 0
    target=$(adb_device shell cat /sdcard/e2e_anr.xml 2>/dev/null | python3 -c '
import re, sys
xml = sys.stdin.read()
if not re.search(r"isn.t responding|응답하지 않", xml):
    sys.exit(0)
m = re.search(r"text=\"(?:Wait|기다리기)\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", xml)
if m:
    a, b, c, d = map(int, m.groups())
    print((a + c) // 2, (b + d) // 2)
else:
    print("back")
' 2>/dev/null)
    [ -n "$target" ] || return 0
    echo "[e2e] system 'isn't responding' dialog on screen, dismissing ($target)"
    if [ "$target" = back ]; then
      adb_device shell input keyevent KEYCODE_BACK
    else
      # shellcheck disable=SC2086
      adb_device shell input tap $target
    fi
    sleep 3
  done
}

# 기기 준비 대기: 입력·패키지 서비스가 응답할 때까지 (최대 120초) + 안정화 5초
wait_device_ready() {
  local waited=0
  while [ "$waited" -lt 120 ]; do
    if adb_device shell service check input 2>/dev/null | grep -q "found" \
      && adb_device shell pm path android >/dev/null 2>&1; then
      keep_screen_awake
      sleep 5
      dismiss_anr_dialogs
      return 0
    fi
    sleep 3; waited=$((waited + 3))
  done
  echo "[e2e] device services did not come back within 120s"
  return 1
}

# 실패 분석용 기기 로그 (CI 아티팩트): 크래시·ANR·메모리 부족 줄과 마지막 구간
dump_device_diagnostics() {
  [ -n "${DEVICE:-}" ] || return 0
  restore_screen_setting
  mkdir -p "$REPORT_DIR"
  adb_device logcat -d -t 6000 2>/dev/null > "$REPORT_DIR/logcat_tail.txt" || true
  grep -E "FATAL EXCEPTION|ANR in|Watchdog|lowmemorykiller|has died|am_crash|am_anr|system_server" \
    "$REPORT_DIR/logcat_tail.txt" 2>/dev/null | tail -60 > "$REPORT_DIR/logcat_errors.txt" || true
}

# 판정 실패·DB 잠김 고착이 없어야 함 (#425)
assert_no_database_failure() {
  local scenario="$1" since="$2"
  local failure_count
  failure_count=$(read_log_since diagnostic.bg.log "$since" | grep -cE "decision failed|database is locked")
  if [ "$failure_count" -eq 0 ]; then
    record_result "$scenario" "no decision failure" PASS "0 failures"
  else
    record_result "$scenario" "no decision failure" FAIL "failures=$failure_count"
  fi
}

# 첫 실행 안내(코치마크)를 본 것으로 표시: 안내가 등록 버튼을 가리면 화면 조작이 막힌다 (디버그 빌드 run-as)
seed_first_run_flags() {
  adb_device shell "run-as $PACKAGE sh -c 'mkdir -p shared_prefs && cat > shared_prefs/FlutterSharedPreferences.xml'" <<'XML'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <boolean name="flutter.home_coach_mark.has_seen" value="true" />
</map>
XML
}

# 설치 > 권한 6종 > 절전 예외 > 대기 위치
prepare_device() {
  local apk_path="$1"
  # 덮어쓰기는 옛·새 APK 가 함께 있을 공간이 필요 > 모자라면 지우고 새로 (장소는 다시 등록)
  if ! adb_device install -r "$apk_path"; then
    echo "[e2e] replace install failed, reinstalling clean (places are removed)"
    adb_device uninstall "$PACKAGE" >/dev/null
    adb_device install "$apk_path" || { echo "[e2e] install failed"; exit 1; }
  fi
  local permission
  for permission in ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION ACCESS_BACKGROUND_LOCATION POST_NOTIFICATIONS; do
    adb_device shell pm grant "$PACKAGE" "android.permission.$permission"
  done
  adb_device shell appops set "$PACKAGE" SYSTEM_ALERT_WINDOW allow
  adb_device shell appops set "$PACKAGE" USE_FULL_SCREEN_INTENT allow
  # 실기기 모의 위치 주입 허용 (에뮬레이터는 geo fix 라 영향 없음)
  adb_device shell appops set "$PACKAGE" android:mock_location allow
  adb_device shell dumpsys deviceidle whitelist "+$PACKAGE" >/dev/null
  seed_first_run_flags
  adb_device shell settings put secure location_mode 3
  # CI 에뮬레이터는 부하로 "Pixel Launcher isn't responding" 창이 앱을 덮어 화면 조작이 막힌 적이 있다 (에뮬레이터만)
  if [[ "$DEVICE" == emulator-* ]]; then
    adb_device shell settings put global hide_error_dialogs 1
  fi
  set_position_step "$STEP_COUNT"
  echo "[e2e] prepared. next: register place \"$PLACE_NAME\" ($PLACE_LAT,$PLACE_LNG) via flows/add_place.yaml"
}

start_report() {
  mkdir -p "$REPORT_DIR"
  {
    echo "# 도착 알림 e2e $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo
    echo "device=$DEVICE app=$(adb_device shell dumpsys package "$PACKAGE" | grep -m1 versionName | tr -d ' \r')"
    echo
    echo "| 시나리오 | 확인 | 결과 | 근거 |"
    echo "|---|---|---|---|"
  } > "$REPORT_FILE"
  cat "$REPORT_FILE"
}

# 출시 전 필수 게이트 (#428): 이전 출시 설치 > 장소 등록 > 업데이트 > 나머지 > 새 설치
run_release_gate() {
  local previous_apk="$1"
  export E2E_NEW_APK="$2"
  trap dump_device_diagnostics EXIT
  wait_device_ready
  adb_device uninstall "$PACKAGE" >/dev/null 2>&1
  prepare_device "$previous_apk"
  warm_up_app
  start_report
  if register_place; then
    record_result setup "place on previous release" PASS "flows/add_place.yaml"
  else
    # 준비 단계(이미 출시된 이전 빌드에 장소 등록)는 시험 대상이 아니다: 지우고 다시 설치해 한 번 더
    # (부팅 직후 에뮬레이터에서 3회 모두 실패한 실행이 여럿, 같은 실행의 새 설치 등록은 매번 통과)
    echo "[e2e] setup retry: reinstall the previous release and register again"
    adb_device uninstall "$PACKAGE" >/dev/null 2>&1
    prepare_device "$previous_apk"
    warm_up_app
    if register_place; then
      record_result setup "place on previous release" PASS "flows/add_place.yaml (after reinstall)"
    else
      record_result setup "place on previous release" FAIL "add_place flow failed (also after reinstall)"
    fi
  fi
  sleep 20
  # CI 는 시간 때문에 일부만 돌린다: E2E_GATE_SCENARIOS="app_updated process_killed fresh_install"
  local scenario
  for scenario in ${E2E_GATE_SCENARIOS:-app_updated screen_off process_killed db_locked force_stopped fresh_install}; do
    run_scenario "$scenario"
  done
  write_gate_marker
}

# 릴리스 PR 에 붙일 결과 표식: 시험한 커밋과 통과 여부 (배포 게이트가 읽음)
write_gate_marker() {
  local result="PASS"
  [ "$FAILED" -ne 0 ] && result="FAIL"
  local tested_commit
  tested_commit=$(git -C "$ROOT_DIR" rev-parse HEAD)
  echo | tee -a "$REPORT_FILE"
  echo "<!-- earloc-e2e-gate sha=$tested_commit result=$result -->" | tee -a "$REPORT_FILE"
}

run_scenario() {
  case "$1" in
    screen_off) run_screen_off ;;
    process_killed) run_process_killed ;;
    db_locked) run_db_locked ;;
    force_stopped) run_force_stopped ;;
    app_updated) run_app_updated ;;
    fresh_install) run_fresh_install ;;
    *) echo "unknown scenario: $1 (screen_off | process_killed | db_locked | force_stopped | app_updated | fresh_install)"; exit 2 ;;
  esac
}

case "${1:-}" in
  prepare) prepare_device "${2:?debug apk path}" ;;
  run) start_report; run_scenario "${2:?scenario}" ;;
  all) start_report; run_scenario screen_off; run_scenario process_killed; run_scenario db_locked; run_scenario force_stopped ;;
  release) run_release_gate "${2:?previous release debug apk}" "${3:?new debug apk}" ;;
  *) sed -n 2,9p "$0"; exit 2 ;;
esac

if [ "${1:-}" != "prepare" ]; then
  echo; echo "report: $REPORT_FILE"
  exit "$FAILED"
fi
