# 03 — Vehicle Physics / Driving Lab
작성일: 2026-12-22 (KST) | 상태: 기술 설계 초안 (소유자 검토 전, 수치 미실측)

## 1. 목표 및 확정 사항
- 현대 포뮬러 차량의 심케이드 주행. New Star GP는 주행/전략의 기준점이며 내부 물리나 수치의 복원은 목표가 아니다.
- 기본 조작: 가속, 브레이크, 좌/우, 부스트. 자동 변속.
- **소유자 확정: 부스트는 매 랩 충전.** 게이지 용량·출력·소모와 키는 튜닝 대상이다.
- 접지·관성·제동·코너링으로 반복 주행하고 싶어지는 경험을 먼저 검증. 차량의 강제 CFrame 이동·직접 속도 설정·자동 레이싱라인 추적을 정상 주행의 기반으로 사용하지 않는다.
- 싱글 연습과 멀티 레이스가 같은 피직스 코어 및 차량 설정을 사용하도록 설계한다.

## 2. 구현 대안과 추천
| 대안 | 설명 | 장점/난점 |
|---|---|---|
| Roblox 기본 차량 | VehicleSeat 등의 기본 제어와 바퀴 | 시작이 쉽지만 세밀한 타이어 특성 및 성능 곡선 통제 한계 |
| 물리 제약 바퀴 | HingeConstraint, SpringConstraint 등으로 바퀴/현가장치 연결 | 자연스러운 접촉·반작용, 고속/멀티에서 복잡한 조립체·솔버 튜닝 |
| **커스텀 4점 Raycast + Roblox 강체** (추천) | 4개 현가장치 기준점에서 지면 탐지, 타이어와 공력 계산 후 강체에 힘 적용 | 노면·조향·접지력 및 업그레이드 튜닝 용이. 얇은 연석과 접지 이탈, 급격한 충돌은 별도 테스트 필요 |

### 구조
- 단일 비고정 강체 조립체, 간결한 차체 충돌 프록시 및 적절한 질량/무게중심/관성. 장식 파츠 massless/비충돌. 실제 바퀴 메시와 표시는 물리 힘 발생부와 분리.
- 각 바퀴의 기준점에서 차체 아래 방향으로 raycast. 지면 필터는 주행 가능한 표면/terrain으로 한정하며 자기차량·상대차량·시각효과를 제외. 지면을 잃으면 그 바퀴의 마찰력/스프링력 0.
- Raycast 결과의 지면 법선에 현가 및 접선 힘을 적용. 급경사/벽 법선은 접지로 인정하지 않으며 연석 및 경계에서 테스트. 접지 순간의 과대 힘은 제한하고 bump-stop을 부드럽게 적용.
- VectorForce 4개를 world 기준, ApplyAtCenterOfMass=false, 바퀴 접촉점에 대응하는 attachment 위치에서 적용하도록 구성(접지 시 위치 갱신); 별도 앞뒤 공력 및 항력. Rigidbody의 위치·회전과 충돌은 Roblox solver에게 위임. ApplyImpulseAtPosition 대안은 힘×실제 dt의 임펄스로 전환하며 VectorForce와 중복 적용 금지.
- RunService.PreSimulation에서 힘 갱신, PostSimulation에서 계측, PreRender에서 카메라/시각 효과. PreSimulation은 fixed tick이 아님. dt 사용 및 저FPS·dt 급증 대응, 30/60/120 FPS와 Roblox adaptive physics stepping 검증. 물리 서브스텝마다 새 힘을 계산한다고 가정하지 않는다.
- 지면 스트리밍 누락 대비, 차량 주행 영역의 collision geometry 준비 확인 및 boundary 테스트.

## 3. 단위 규약
표준 Roblox 단위를 기준으로 내부 차량 구성·텔레메트리는 SI로 통일. 1 stud = 0.28 m, 1 RMU = 21.952 kg.
- v_m/s = v_stud/s × 0.28; v_km/h = v_stud/s × 1.008.
- mass_RMU = mass_kg / 21.952; force_Roblox = force_N / (21.952×0.28).
- 800 kg = 36.44 RMU. 기본 중력 196.2 stud/s²는 SI 스케일에서 54.936 m/s²와 같으므로 전용 Driving Lab의 Workspace.Gravity를 9.81/0.28 = 35.04 stud/s²로 지정하는 방안 추천. 로비/캐릭터 이동과 혼재할 때는 장소 분리 또는 다른 일관된 스케일을 검토한다.
- 차체의 실제 AssemblyMass를 측정·검증하고 밸러스트 배치로 질량 분포 조정. 중력 보상이나 다운포스가 중복 적용되지 않게 한다. 커스텀 공력이 있으면 기본 유체 공력 기능의 중복도 확인한다.

## 4. 초기 샌드박스 파라미터 (제안, 실측/벤치마크값 아님)
| 변수 | 초기값 |
|---|---:|
| 질량 (기준, 연료 가변 제외) | 800 kg |
| 축거 / 윤거 | 3.30 m / 1.60 m |
| 바퀴 유효 반경 | 0.35 m |
| 정적 전:후 하중 | 45:55 |
| 지면에서 무게중심 높이 | 0.34 m |
| 구동 | 후륜구동(RWD) |
| 서스펜션 자유 길이 / 최대 유효 압축량 | 0.20 m / 0.15 m (지면 거리 및 rig 기준점 별도 정의) |
| 바퀴당 spring k | 45,000 N/m |
| 바퀴당 damper c | 4,500 N·s/m |
| 초기 공기밀도 rho | 1.225 kg/m³ |
| 항력 면적 CdA | 1.20 m² |
| 다운포스 면적 ClA (양의 크기) | 2.40 m² |
| 공력 앞:뒤 분배 | 45:55 |
| 최대 제동 요구력 합 | 16,000 N (하중/마찰 한계로 제한) |
| 전:후 제동 입력 분배 | 60:40 |
| 구름저항 계수 | 0.015 |
| 기준 코너링 강성 (바퀴당) | 35,000 N/rad |
| dry / curb / grass / gravel / wet 마찰 계수 | 1.35 / 1.05 / 0.55 / 0.65 / 0.80 (초기 게임 튜닝값) |

> 정적 800kg 하중은 약 7.85kN, 평균 바퀴당 1.96kN. k=45kN/m이면 평균 정적 압축 약 0.044m. 정적 sag와 고속 aero 압축을 측정해 travel 및 bump-stop을 조정한다. 하중 불균형, 질량중심, 다운포스를 실제 힘으로 처리해 중복 수동 하중 추가 금지.

## 5. 타이어 / 서스펜션 계산
각 바퀴에 대해 ray distance에서 바퀴 반경을 제외하여 현가 길이 L을 구하고 x = clamp(L_free - L,0,x_max). 압축 속도 x_dot는 접지 이력과 dt로 추정하거나 현가축 상대속도로 산출(첫 접지 시 derivative spike 제거).
- Fz = max(0, k*x + c*x_dot + F_bump), 수직 힘은 노면 법선 방향. 접지 없음이면 0.
- 접촉점의 속도를 GetVelocityAtPosition으로 얻고 필요 시 지면 속도를 뺀다. 조향된 바퀴 전방 방향을 지면 접선 평면에 투영하고 lateral 방향을 만든다.
- 진행 속도 u와 횡속도 w를 구함. 간소화 slip angle alpha = atan2(w, abs(u)+1.5m/s). 후진/저속/정지 전이는 별도 안정화. Fy_requested = -C_alpha*alpha (저속에서 속도를 자연스럽게 감쇠시키고 과대 보정을 방지).
- Fx_requested = rear drive 또는 전/후 brake 및 rolling resistance. 제동은 현재 진행 반대 방향이며 0 근처에서 부호 진동·역가속 방지. 저속 정지 유지 로직 필요.
- friction circle: F_limit = mu(surface, tire state, weather)*Fz; lambda=min(1,F_limit/sqrt(Fx_requested²+Fy_requested²)) (0분모 안전 처리), 실제 Fx/Fy는 각각 lambda 곱.
- 타이어 힘과 현가 힘을 접촉점에 적용; 차체 yaw·pitch·roll 및 하중 이동은 강체/힘 위치로 발생. 구동륜마다 접지 상태 고려. 초기 단순화는 타이어 각속도 상태·실제 slip ratio 미시모델/캠버를 생략하고, 추후 주행 감각이 필요할 경우 확장한다.
- 의도: 제동·가속과 조향이 같은 접지 예산을 공유하므로 풀 브레이크/풀 스로틀에서 급조향하면 회전 한계를 경험한다. 노면 이탈도 차량 속도를 순간적으로 강제 변경하지 않는다.

## 6. 자동 변속/엔진
초기 테스트 곡선(토크 단위 Nm): RPM 3000:260, 6000:390, 8500:480, 10500:520, 12000:460, 12500:380. 보간 처리. 초기 8단 기어비 [3.20,2.48,2.02,1.70,1.45,1.23,1.08,0.95]; final drive 4.8; drivetrain efficiency 0.92.
- RPM = wheel_speed / (2*pi*r) * gear_ratio * final_drive * 60. wheel_speed는 접지 지면 진행 선속도 기반 추정. 아이들 및 출발 클러치 근사(0-저속 구간 rpm 과대/과소 방지), 리미터.
- 엔진 토크 곡선과 throttle, 변속 중 torque cut을 사용. Fdrive = T_engine × gear_ratio × final_drive × efficiency / r.
- 뒤 두 바퀴에 구동 요구력을 분배 후 타이어 한계 적용. 초기에 간이 LSD/traction-friendliness 조정 가능, 실제 디퍼렌셜은 미구현.
- 자동 상향 shift ~12,000 rpm, 하향 shift ~8,000 rpm(변속 후 예상 rpm과 상하향 hysteresis 확인), 변속 딜레이 0.10 s 제안, 변속 중 토크 일시 감쇄. 엔진 브레이크는 초기 별도 약한 감속으로 검토.
- 브레이크와 가속 동시에는 브레이크 우선, 후진은 별도 보조 입력으로 추후 결정.
- 자연스러운 제한 최고속도는 출력곡선과 항력이 결정한다; 순간 속도 강제 고정은 사용하지 않는다.

## 7. 조향 / 공기역학 / 부스트
- 입력 keyboard -1/0/+1은 dt 기반 완화 후 전륜 조향. 조향 최대각 후보: 0km/h 26°, 100km/h 13°, 200km/h 7°, 300km/h 4.5°. 선형 보간. 조향 증가/복귀 time constant ~0.10/0.08s 후보. 고속에서 최대각을 제한해 작은 입력에 과도한 반응 방지, 회전 자체는 타이어 힘으로 결정.
- D = 0.5*rho*CdA*speed², 속도 반대 방향으로 항력.
- L = 0.5*rho*ClA*speed², 차체 아래 방향 다운포스, 앞뒤 공력 위치에 분배. 접지압은 서스펜션이 반응해 발생하며 Fz에 L을 다시 더하지 않는다. 공중/전복/저속에서 발생하는 공력의 비정상 힘 방지를 위해 유효 조건 설정.
- 부스트 랩마다 full refill 확정. 기본 제안: 100% = 총 5초, 가속 중 활성화 시 엔진 토크 +15%, 실제 접지 한계·항력·변속 제한을 받음. 게이지 소모 dt 기반, 고정 속도/텔레포트 방식 금지. 가속·접지 등 소모 조건, hold/toggle 선택, 기간/출력은 미확정.
- 레이스 시작 full은 제안. 통과해야 할 체크포인트와 올바른 방향을 확인한 정상 랩 완료 시 1회만 충전. 다중 통과, 역주행, 리셋, 불완전 랩에서는 충전 금지. 멀티 랩 및 게이지의 권위는 서버.

## 8. 모듈 구성 (파일 명칭은 제안)
Shared/VehicleConfig (SI units, validated config) / InputState / Powertrain / Steering / Boost / WheelContact / Suspension / TireModel / Aero / PhysicsController / Telemetry / RaceLap.
- 차체 힘은 단일 controller가 생성; 원본 베이스 config를 부품/퍽/노면/기상 modifier가 변경하는 명확한 API, Phase 1에서는 modifier 미구현.
- 운전자가 점유 시 클라이언트 물리를 사용할 경우 즉시 반응성 확보 가능하나 Roblox network ownership은 신뢰 경계가 아님. 추후 멀티에서 서버 권위 lap, checkpoint, boost, 차량 config, 부품/재화/기록, 속도/위치/가속 허용범위 및 이탈 검증, 필요 시 ownership 회수. 클라이언트가 업그레이드나 lap 결과를 선언해 신뢰하지 않는다. 차량 대 차량 충돌의 소유권/지연/보정 테스트 필요. Phase 1 싱글 vs 추후 멀티의 simulation ownership 선정은 별도 검증.
- 프레임별 임시 인스턴스 생성 X; 4 raycasts/car/update 기준. 필요 시 경계에서 추가 probe/shapecast 비교. 비용 실측, 모바일 프레임 예산은 기기 확보 후 평가.

## 9. Driving Lab (테스트 전용 원본 환경)
- 1대 현대형 원본 차량, 단일 루프 시험 트랙: 직선 가속/최고속도, 제동 마커, radius 25/60/120m의 코너 구간 또는 별도 skidpad, S, 연석·잔디·경사/요철, 체크포인트와 랩.
- 표시: speed km/h, RPM, gear, boost%, steering, throttle/brake, 4 wheel contacts, Fz, Fx/Fy, friction utilization, slip angle, acceleration g, lap time (debug overlay toggle).
- 테스트 목표(가설; NSGP 또는 실제 F1 측정치 아님):
  - 기본 dry, flat, boost OFF: 0–100 km/h 약 3.0–3.8s; 0–200 약 7–9s; 최고속도 약 310–335km/h; 100–0 약 25–36m; 200–0 약 90–125m.
  - 연속 3랩의 조작/제동 지점이 예측 가능하며 연석·노면 이탈 후 복귀 가능. 무리한 조향과 과속에는 접지 손실, 물리 폭주/비정상 비행·회전·벽 통과는 불합격.
  - 30/60/120 FPS 및 dt 변동 시 동일 조작 재현에서 랩타임/가속·제동/정적 차고의 일관성 비교. 정량 허용범위는 시승 결과로 확정.
  - 부스트는 정상 랩에서만 1회 충전, 사용량은 시간이 아닌 실제 사용 dt를 누적, 부스트 ON/OFF 동일 straight 비교. 정지·공중·역주행 시험 포함.
  - 4개 바퀴의 접지/힘이 정상적으로 분리되어 작용하며 노면 변화와 차량 손쉬운 회복 사이 밸런스 확인.
- 시승 후 조향·그립·출력·브레이크·공력 순차 튜닝; 여러 변수를 한꺼번에 바꾸지 않고 config 버전을 기록한다.

## 10. 채택/미정/보류
확정: 심케이드, 현대 차량 우선, 가속/제동/좌우/부스트, 자동 변속, 매 랩 부스트 충전, 싱글 연습/멀티 경쟁.
제안: 하이브리드 4 raycast & rigid body, SI 스케일, 전체 초기 튜닝값, 모듈 분리, 시승 PoC 방식.
미정: 키 배치, 카메라, 보조 조향/TC/ABS 여부 및 수준, boost hold/toggle 및 실제 충전량/출력, 후진·복구, 첫 트랙 구성, 성능 목표의 최종 수치.
보류: 타이어 마모/온도, 연료 변화, 날씨, 피트, 슬립스트림, 차량 손상과 성장/퍽/라이선스의 본격 설계는 주행 PoC 검증 후. 단, 데이터 연결 지점은 미리 고려.

## 참고 자료 (Roblox 공식 문서)
- [Roblox units](https://create.roblox.com/docs/physics/units)
- [Workspace.Gravity](https://create.roblox.com/docs/reference/engine/classes/Workspace#Gravity)
- [Raycasting](https://create.roblox.com/docs/workspace/raycasting)
- [VectorForce](https://create.roblox.com/docs/physics/constraints/vector-force)
- [BasePart API](https://create.roblox.com/docs/reference/engine/classes/BasePart)
- [RunService.PreSimulation](https://create.roblox.com/docs/reference/engine/classes/RunService#PreSimulation)
- [Network ownership](https://create.roblox.com/docs/physics/network-ownership)
