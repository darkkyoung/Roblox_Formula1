# PHILAMENT · Breakwater GP v1.6.1

**[게임과 모델 다운로드](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Formula-BreakwaterGP-v1.6.1.zip)** · [Studio 장소만 받기](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Formula-BreakwaterGP-v1.6.1.rbxlx) · [차량 6대만 받기](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Breakwater-Cars-v1.6.1.zip) · [조작법과 시험 기록](docs/13_BREAKWATER_V161.md)

![01 PHILAMENT 출발 그리드](docs/Grid-v161.jpg)

## 바로 달리기

ZIP을 풀고 Roblox Studio에서 **Formula-BreakwaterGP-v1.6.1.rbxlx**를 열어 **F5**를 누른다. 게임에 차량이 들어 있으므로 따로 삽입할 필요가 없다.

| 모드 | 메뉴 입력 |
|---|---|
| 정면충돌 | **3 → ↑**로 출발한다. 뒤로 튕긴 속도와 거리를 확인하고 ← 또는 →로 탈출한다. |
| 사선충돌 | **2 → ↑**로 45°, **1 → ↑**로 15°를 비교한다. |
| 자유 연습 | **P → ↑**로 정지 출발, **F → ↑**로 220 km/h 출발 |
| 6대 3랩 경기 | **B**로 Club 또는 Pro, **T**로 타이어를 선택한다. **Enter → ↑**로 시작한다. |

방향키나 WASD로 조작하고 Ctrl 또는 Space로 부스트를 쓴다. C는 시점 전환, G는 유도선, R은 복귀, X는 출발 메뉴다. 무효 랩을 완주해도 부스트가 충전된다.

## v1.6.1에서 달라진 점

- **벽과 차량 접촉**에 반발, 마찰, 접촉 위치에 따른 회전을 적용했다. 150 km/h 정면충돌의 초기 후퇴 속도는 30 km/h다. 충돌이 없는 80,640단계에서 v1.6.0과 이동량, 속도, 조향, 변속과 부스트가 일치했다.
- **AI 5대**가 커브 진입 전 제동과 추월 시점을 판단한다. 동일한 60 Hz 기준 주행에서 3랩 선두 기록이 Club 177.20초에서 160.05초로, Pro 147.58초에서 139.86초로 단축됐다.
- **6대의 차량**을 새로 조립했다. 전체 ZIP의 Cars 폴더에 차체와 바퀴가 분리된 편집용 Roblox 모델도 포함했다.

![01 PHILAMENT와 08 MIRA, 23 SOL, 44 NIKO, 72 JIN, 95 RIO](docs/Lineup-v161.jpg)

*두 이미지는 게임이 생성한 부품을 Blender에서 렌더링했다. 두 번째 이미지는 모델 비교를 위해 여섯 대를 모아 놓은 장면이다. 시험 기록은 Lua 모의 실행 결과이며 실제 Studio 플레이 및 기기별 성능은 미검증 상태다.*

## 버전별 다운로드

| 버전 | 즉시 다운로드 | 용도 |
|---|---|---|
| **v1.6.1** | [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Formula-BreakwaterGP-v1.6.1.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Formula-BreakwaterGP-v1.6.1.rbxlx) · [모델 6대](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v1.6.1/dist/Breakwater-Cars-v1.6.1.zip) | 충돌 물리 · 추월 AI · 신규 차량 |
| v1.6.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.rbxlx) | 충돌 계측 · 해안 서킷 · 플라잉 스타트 · 구간 기록 |
| v1.5.1 시승판 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-rebound-v1.5.1/dist/Formula-BreakwaterGP-v1.5.1-preview.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-rebound-v1.5.1/dist/Formula-BreakwaterGP-v1.5.1-preview.rbxlx) | 반발 거리와 수동 탈출 비교 |
| v1.5.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.5.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.5.0.rbxlx) | 벽 자동 조향 제거 · 오프로드 감속 |
| v1.4.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.4.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.4.0.rbxlx) | 벽 충돌 · 랩 부스터 · 두 시점 · 최적화 |
| v1.3.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.3.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.3.0.rbxlx) | 조향 반응 · 벽 접촉 · 레이싱 라인 |
| v1.2.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.2.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.2.0.rbxlx) | 짧은 조향 입력 정밀도 및 기본 추격 카메라 개선 |
| v1.1.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.1.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.1.0.rbxlx) | v1.2 비교용 이전 버전 |
| v1.0.1 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.0.1.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.0.1.rbxlx) | 이전 주행 버전 |
| v1.0.0 | **[ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.0.0.zip)** · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-BreakwaterGP-v1.0.0.rbxlx) | **Breakwater GP · 6대 3랩 + 자유 연습** |
| v0.3.0 | **[ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.3.0.zip)** · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.3.0.rbxlx) | **아케이드 직접 제어** |
| v0.2.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.2.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.2.0.rbxlx) | 접지 보정 실험 ([소스](https://github.com/darkkyoung/Roblox_Formula1/tree/be2cc1ad3328243dbf210c797b36e6118b0d7851)) |
| v0.1.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.1.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.1.0.rbxlx) | 초기 강체 실험 ([소스](https://github.com/darkkyoung/Roblox_Formula1/tree/d77a538d0454ce998a0b89e65844590f1bca43a6)) |

## 프로젝트 목적
- Galactic Racing 개발에 앞서, 지면을 달리는 차량의 주행 재미를 깊게 연구하고 검증한다.
- 포뮬러 레이싱을 소재로 한 독립적인 Roblox 게임을 만든다.
- 벤치마크: New Star GP. 소유자는 NSGP의 주행 경험을 강한 기준점으로 삼기로 결정했다. 현 단계에서는 심레이싱 요소보다 단순한 아케이드 직접 제어를 우선하며, 주행 및 전략은 독립적으로 설계하고 고유한 차량·트랙·UI·브랜드를 제작한다.
- 실제 F1 공식 라이선스나 제휴는 전제하지 않는다. 출시 이름 및 팀·차량 디자인은 추후 결정한다.

## 개발 우선순위 (소유자 확정)
1. 아케이드 레이싱의 공통 기반(주행·레이스·성장)을 독자적으로 구축하고 검증한다.
2. 기반이 안정화된 다음 필라멘트만의 추가 차별화 시스템과 콘텐츠를 논의한다.
3. 차별화를 서두르지 않되, 코드·데이터·트랙·아트·UI는 독자적인 구현을 사용한다.

## 문서

- [v1.6.1 충돌, 레이스, 차량과 시험 기록](docs/13_BREAKWATER_V161.md)
- [v1.6.0 시승 방법과 모의 시험 수치](docs/12_BREAKWATER_V16.md)
- [v1.5.1 반발 시승판](docs/11_REBOUND_PREVIEW.md)
- [v1.5.0 벽 및 오프로드 감속](docs/10_DRIVING_V15.md)
- [v1.4.0 충돌, 시점, 부스트 충전 및 최적화](docs/09_DRIVING_V14.md)
- [v1.0.0 Breakwater GP 경기와 테스트](docs/07_BREAKWATER_GP.md)
- [벤치마크 및 초기 기획 노트](docs/01_DISCOVERY.md)
- [차량 성장 및 세팅](docs/02_PROGRESSION.md)
- [차량 물리 및 Driving Lab 설계](docs/03_VEHICLE_PHYSICS.md)
- [v0.1 시승 방법과 검증 범위](docs/04_TEST_DRIVE.md)
- [v0.2 주행감 설계 및 시승 계획 (이전 실험)](docs/05_DRIVING_LAB_V02.md)
- [v0.3 아케이드 직접 제어 및 시승](docs/06_ARCADE_V03.md)
  
## 의사결정 상태
| 항목 | 상태 |
|---|---|
| Roblox 기반 포뮬러 레이싱 프로젝트 | 소유자 방향 확정 |
| Galactic Racing의 선행 프로젝트 | 소유자 방향 확정 |
| New Star GP 참고 | 소유자 방향 확정 |
| 주행: 직접 제어 아케이드 우선, 실제 타이어/관성 시뮬레이션 보류 | 소유자 최신 방향 |
| 기본 조작: 가속, 제동, 좌/우 조향, 부스트; 자동 변속 | 방향 확정 |
| 부스트 매 랩 충전 | 소유자 확정 |
| 4점 Raycast + Roblox 강체 기반 주행 모델 | v0.1/v0.2 이전 실험 |
| 접지력 제한 조향·요 및 횡속도 보정 | v0.2 이전 실험 |
| 속도·방향 직접 제어, 노면 및 벽 쿼리, 수동 제동 | v0.3부터 적용 |
| 물리 모델·수치·키 배치·조작 보조 및 난이도 세부 설정 | 논의 중 |
| 차량 시대: 현대 포뮬러 차량 우선 (구세대 도입은 보류) | 소유자 방향 확정 |
| 게임 모드: 싱글 연습 / 멀티플레이 레이스 | 싱글 적용, 멀티 계획 |
| 차량별 장단점 및 부품 업그레이드 | 방향 확정 |
| 퍽·기술 라이선스 검토, 멀티 세부 규칙·성장 수치·수익화 | 미정 |
| 프로젝트 공식 명칭·비주얼 | 미정 |

시승판의 초기 설정은 테스트 대상이다. 대화로 결정된 사항은 확정/가설/미정으로 구분하여 갱신한다.
