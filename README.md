# PHILAMENT — Formula Racing
> Roblox 포뮬러 레이싱 | Driving Lab v0.3.0 | 작업명: **Formula Racing** (미확정)

## 다운로드 및 시승

| 버전 | 즉시 다운로드 | 용도 |
|---|---|---|
| **v0.3.0** | **[ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.3.0.zip)** · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.3.0.rbxlx) | **아케이드 직접 제어** |
| v0.2.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.2.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.2.0.rbxlx) | 접지 보정 실험 ([소스](https://github.com/darkkyoung/Roblox_Formula1/tree/be2cc1ad3328243dbf210c797b36e6118b0d7851)) |
| v0.1.0 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.1.0.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/main/dist/Formula-DrivingLab-v0.1.0.rbxlx) | 초기 강체 실험 ([소스](https://github.com/darkkyoung/Roblox_Formula1/tree/d77a538d0454ce998a0b89e65844590f1bca43a6)) |

ZIP을 풀고 각 버전의 `.rbxlx`를 Roblox Studio에서 열어 **F5**. v0.3은 WASD/방향키, Space/Ctrl 부스트, R 복귀, X 새 주행, C 시점 전환, H 실시간 계측을 지원한다. [v0.3 아케이드 설계 및 시승 안내](docs/06_ARCADE_V03.md).

![Breakwater 출발선의 테스트 차량](docs/Breakwater.jpg)

*게임 내 도형과 배치 데이터를 이용한 Blender 렌더. Studio 화면에서는 조명과 재질이 다르다.*

모든 빌드는 단독 시승용이다. v0.2 시승 피드백 이후 물리력/슬립/관성을 없애고 v0.3 아케이드 직접 제어로 전환했다. 이전 버전은 비교용이다. v0.3은 로컬 수치 시험과 모의 실행을 거쳤으며 Studio 실주행은 확인 전이다.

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
| 속도·방향 직접 제어, 노면 및 벽 쿼리, 수동 제동 | v0.3 적용·시승 대기 |
| 물리 모델·수치·키 배치·조작 보조 및 난이도 세부 설정 | 논의 중 |
| 차량 시대: 현대 포뮬러 차량 우선 (구세대 도입은 보류) | 소유자 방향 확정 |
| 게임 모드: 싱글 연습 / 멀티플레이 레이스 | 소유자 방향 확정 |
| 차량별 장단점 및 부품 업그레이드 | 방향 확정 |
| 퍽·기술 라이선스 검토, 멀티 세부 규칙·성장 수치·수익화 | 미정 |
| 프로젝트 공식 명칭·비주얼 | 미정 |

시승판의 초기 설정은 테스트 대상이다. 대화로 결정된 사항은 확정/가설/미정으로 구분하여 갱신한다.
