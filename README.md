# PHILAMENT — Breakwater GP v1.6.0

**[시승판 ZIP 다운로드](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.zip)** · [Studio 장소만 받기](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.rbxlx) · [조작법과 시험 결과](docs/12_BREAKWATER_V16.md)

![Breakwater 출발 그리드](docs/Breakwater-Grid-v16.jpg)

## 빠른 시작

ZIP을 풀고 Roblox Studio에서 `Formula-BreakwaterGP-v1.6.0.rbxlx`를 열어 **F5**를 누른다. 편집 모드에서는 출발 구역만 보인다.

| 시승 | 입력 |
|---|---|
| 정면 충돌 | **3 → ↑**. 차가 짧게 밀려난다. 가속을 놓고 방향을 돌려 탈출한다. |
| 비스듬한 충돌 | **2 → ↑** 45°, **1 → ↑** 15°. 테스트 중에도 숫자 키로 재시작한다. |
| 자유 연습 | **F → ↑** 220 km/h 출발 또는 **P → ↑** 정지 출발 |
| 6대 3랩 로컬 경기 | **Enter → ↑** 또는 가속 키를 누른 상태로 시작 |

왼쪽 위에서 벽과의 각도, 충돌 직전 속도, 밀려난 거리를 읽는다. 일반 주행에서는 랩과 구간 기록을 확인할 수 있다. 방향키 또는 WASD로 운전하고 Ctrl 또는 Space로 부스트를 사용한다. C는 네 시점 순환, G는 유도선, R은 복귀, X는 메뉴다.

![플라잉 스타트 직후의 추격 시점](docs/Breakwater-Chase-v16.jpg)

*두 그림은 게임 코드에서 추출한 차량, 배경과 카메라 배치를 Blender로 렌더링했다. Studio 캡처와는 조명, 재질, 일부 표기와 HUD가 다르다.*

v1.5.0과 같은 비충돌 입력을 80,640단계 비교했다. 조향, 속도 변화, 기어, 부스트가 동일했다. 벽에 닿은 직후에만 반발과 재가속 전환을 적용한다. 연습, AI 5대와 달리는 로컬 레이스, 피트와 무효 랩 부스트 충전을 지원한다. 실제 Studio 주행과 기기별 성능은 검증 전이다.

## 버전별 다운로드

| 버전 | 즉시 다운로드 | 용도 |
|---|---|---|
| **v1.6.0** | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/preview-breakwater-v1.6.0/dist/Formula-BreakwaterGP-v1.6.0.rbxlx) | 충돌 계측 · 해안 서킷 · 플라잉 스타트 · 구간 기록 |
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
