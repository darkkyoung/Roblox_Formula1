# PHILAMENT · Breakwater GP — Rojo 개발 브랜치

**[Windows 설치 및 연결 가이드](docs/25_ROJO_DEVELOPMENT.md)** · [고정된 v2.7 출시 파일](https://github.com/darkkyoung/Roblox_Formula1/tree/release-breakwater-v2.7.0)

- `Start-Dev.cmd`: 기존 v2.7 기반 개발 파일 생성(최초 한 번) + Rojo 서버 실행
- `Watch-Dev.cmd`: 선택적 GitHub 최신 커밋 자동 반영(깨끗한 작업 트리에 fast-forward만)
- `Export-Model.cmd`: Blender 저장 파일을 런타임 메시 데이터로 변환
- 기존 출시 브랜치와 주행/모델/UI 소스는 그대로. 개발 브랜치에서 소스 중심으로 작업한다.

---

# PHILAMENT · Breakwater GP 2.7.0

**[Roblox Studio RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.7.0/dist/Formula-BreakwaterGP-v2.7.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.7.0/dist/Formula-BreakwaterGP-v2.7.0.zip) · [글로벌 매칭 테스트 방법](docs/24_BREAKWATER_V270.md) · [이전 v2.6.0](https://github.com/darkkyoung/Roblox_Formula1/tree/release-breakwater-v2.6.0)

v2.6의 레이싱과 로비 화면을 유지하고, 같은 Place의 공개 서버들에서 방 검색·빠른 참가·초대를 공유한다. 한 방은 전용 서버 하나에서 진행한다. 다른 참가자가 남아 있으면 비정상 이탈 후 최대 60초 동안 재접속 가능하다.

Studio에서는 로컬 매칭으로 실행한다. 글로벌 기능은 RBXLX를 테스트 경험의 시작 Place로 게시하고 서로 다른 공개 서버에서 확인한다. 실제 Roblox 서비스 연동은 실기 검증 전이다.

---

# PHILAMENT · Breakwater GP 2.6.0

**[Studio 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.6.0/dist/Formula-BreakwaterGP-v2.6.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.6.0/dist/Formula-BreakwaterGP-v2.6.0.zip) · [로비 및 테스트 가이드](docs/23_BREAKWATER_V260.md) · [이전 v2.5.0](https://github.com/darkkyoung/Roblox_Formula1/tree/release-breakwater-v2.5.0)

MULTIPLAYER → QUICK JOIN 또는 CREATE ROOM. 같은 서버에서 공개방과 PIN 방을 만들고, 최대 6대가 참가한다. 방장이 코스·랩·날씨·AI 충원을 정하고 참가자가 준비하면 출발한다. 경기 종료 후 같은 방에서 다시 달릴 수 있다.

혼자라면 AI FILL을 켜고 START RACE. 두 창을 사용하면 한쪽에서 공개방을 만들고 다른 쪽에서 JOIN ROOM → READY를 누른다. 실서버 초대 및 채팅은 실기 검증이 필요하다.

---

# PHILAMENT · Breakwater GP 2.5.0

**[Studio 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.5.0/dist/Formula-BreakwaterGP-v2.5.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.5.0/dist/Formula-BreakwaterGP-v2.5.0.zip) · [Blender 및 FBX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.5.0/dist/Breakwater-Cars-v2.5.0.zip) · [경기 규칙과 실행 방법](docs/22_BREAKWATER_V250.md)

**라이브 그랑프리** · 2~6명 · 3랩 · 3개 서킷 · 비접촉 · 차량 성능 평준화

Studio에서 RBXLX를 열어 싱글은 F5로 바로 시작한다. 멀티 테스트는 서버 한 개와 클라이언트 두 개 이상을 실행한다. 각 창에서 MULTIPLAYER → 같은 코스 선택 → READY를 누른다. 두 번째 참가자부터 8초간 대기한 뒤 5초 출발 신호가 시작된다. X는 로비 복귀다.

- 같은 서버에서 자동 매칭과 직접 초대를 지원한다. Roblox 친구 초대는 게임 참가와 코스 선택을 돕는다. 별도의 서버 간 매칭이나 좌석 예약은 없다.
- 연료·타이어·수리 전략과 자동 피트, 서버 순위 및 가산 시간, 중도 이탈 DNF, 완주 보상을 연결했다.
- 도색 상점과 코스별 3랩 랭킹을 추가했다. GLOBAL 조회에 실패하면 SERVER 기록을 표시한다.
- 모의 테스트용 빌드다. 실제 여러 기기에서의 동기화, 친구 초대, 공개 저장소와 오디오 권한은 실기 확인이 필요하다.

[기존 v2.4.0](https://github.com/darkkyoung/Roblox_Formula1/tree/release-breakwater-v2.4.0)

---

# PHILAMENT · Breakwater GP 2.4.0

**[Studio 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.4.0/dist/Formula-BreakwaterGP-v2.4.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.4.0/dist/Formula-BreakwaterGP-v2.4.0.zip) · [Blender 및 FBX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.4.0/dist/Breakwater-Cars-v2.4.0.zip) · [경기 규칙과 실행 방법](docs/21_BREAKWATER_V240.md)

주행 물리와 조작은 v2.3.0을 유지한다. Studio에서 RBXLX를 열고 F5를 누른 후 Enter로 그랑프리, P로 연습을 시작한다.

- 코너 진입과 주변 차량을 고려한 AI 추월, 접근하는 차에 대한 단일 방어, 피트 작업과 부스터 배분을 추가했다.
- 레이스에서 네 바퀴가 모두 이탈하면 경고가 누적된다. 3회마다 3초를 가산한다. 연습은 해당 랩만 무효다.
- I로 예상 정차 시간을 보고 Z로 추천안을 적용한다. T, Y, U로 타이어, 급유, 수리를 조정한다.
- 출발등 다섯 개와 신호음, 결승 카메라, 보정 시간 기준 포디움을 추가했다.

Lua 모의 경기와 패키지 검사를 거친 시승용 빌드다. Studio 실기와 실제 서버 동시 접속은 미검증이다. [v2.3.0 브랜치](https://github.com/darkkyoung/Roblox_Formula1/tree/release-breakwater-v2.3.0)도 그대로 받을 수 있다.

---

# PHILAMENT · Breakwater GP 2.3.0

**[Studio 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.3.0/dist/Formula-BreakwaterGP-v2.3.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.3.0/dist/Formula-BreakwaterGP-v2.3.0.zip) · [Blender 및 FBX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.3.0/dist/Breakwater-Cars-v2.3.0.zip) · [실행과 오디오 연결](docs/20_BREAKWATER_V230.md)

![Formula23 후면 Blender 렌더](docs/Car-v23.jpg)

[전면 렌더](docs/Car-v23-front.jpg) · Blender로 확인한 형상이다. Studio 렌더링과 차이가 있다.

- v2.2.3의 주행과 경기 규칙을 유지하고, 3개 코스별 조명과 랜드마크를 추가했다.
- Formula23은 배기구, 윙, 휠, 플로어와 디퓨저를 다시 모델링했다. 카본·고무·도장·금속 PBR 맵을 지원하며 기본 재질로 대체 가능하다.
- 10개 효과음 레이어, 제동 연기, 잔디 먼지, 물보라, 충돌 불꽃, 부스터 트레일을 적용했다.
- 로컬 테스트 빌드다. Studio 실기 확인과 공개 서버 오디오 ID 연결이 남아 있다.

---

# PHILAMENT · Breakwater GP 2.2.3

**[Studio에서 바로 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.3/dist/Formula-BreakwaterGP-v2.2.3.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.3/dist/Formula-BreakwaterGP-v2.2.3.zip) · [수정 안내](docs/19_BREAKWATER_V223.md)

- O 키 일시정지: ContextActionService와 UserInputService를 동시에 수신하고 중복 입력 방지. 연습/솔로 경기에서 O 또는 PAUSE 버튼, 다시 O 또는 RESUME.
- 차량, 타이머, 부스터, 타이어 상태 동결. 라이브 스프린트는 정지 불가.
- 기존 주행·텍스처·트랙 리밋 유지. 실제 Studio 키 입력 검증 필요.

---

# PHILAMENT · Breakwater GP 2.2.2

**[Studio에서 바로 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.2/dist/Formula-BreakwaterGP-v2.2.2.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.2/dist/Formula-BreakwaterGP-v2.2.2.zip) · [수정 안내](docs/18_BREAKWATER_V222.md)

- 검은 카본/타이어 텍스처 원본 RGB 수정. 기존 12개 메시 유지.
- 흰 선까지 유효, 네 바퀴의 접촉면이 모두 벗어나야 랩 무효. 잔디 감속은 별도로 유지.
- 자동 피트 경로, 기존 주행 물리와 부스터 충전 유지. 실제 Studio 렌더 확인 필요.

---

# PHILAMENT · Breakwater GP 2.2.1

**[Studio에서 바로 시승 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.1/dist/Formula-BreakwaterGP-v2.2.1.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.1/dist/Formula-BreakwaterGP-v2.2.1.zip) · [설정 및 업데이트 안내](docs/17_BREAKWATER_V221.md)

- **새 차량 메시 메모리 수정** — 재질별 메시를 순차 생성하고 정적 데이터 또는 고정 크기 메시로 변환한다. 기존 Formula22 모델을 유지했다.
- **작아진 HUD** — 좌상단 스톱워치와 순위표 등 기존 배치를 유지한다.
- **간소화된 시작 화면** — 경기 시작, 연습, 차고, 설정. 나머지 옵션은 SETTINGS(Tab)로 열고 조정한다.
- **자동 피트** — AUTO PIT 표시의 레인 안으로 들어오면 자동 감속 및 정비, 출차를 진행한다. 수동 휠건은 선택 보너스.

이전 배포본은 보존한다. 실제 Studio 테스트는 남아 있다.

---

# PHILAMENT · Breakwater GP 2.2.0

**[바로 시승하기 · RBXLX](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.0/dist/Formula-BreakwaterGP-v2.2.0.rbxlx)** · [전체 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.0/dist/Formula-BreakwaterGP-v2.2.0.zip) · [Blender 및 FBX 차량](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.2.0/dist/Breakwater-Cars-v2.2.0.zip) · [실행 및 메시 설정](docs/16_BREAKWATER_V22.md)

Studio에서 RBXLX를 열고 F5를 누른다. Enter로 그랑프리, P로 연습을 시작한다. 기본 코스의 첫 번째 우회전에서 항구를 볼 수 있다.

![항구 턴과 좌상단 스톱워치, 순위표 및 우상단 계기판 미리보기](docs/Harbor-v22.jpg)

*실제 게임 지형과 카메라, HUD 배치를 이용한 Blender 시각화. 차량 위치와 계기 수치는 예시이며 Studio 실기 화면과 차이가 있다.*

- 좌측 상단의 스톱워치와 세 섹터 아래에 순위표를 배치했다. 속도와 부스트, 연료는 오른쪽 상단에 모았다.
- [신형 차체 렌더](docs/Car-v22.jpg) · 검은 리어윙, 아이보리 중앙선, 측면 레터링과 15구 후미등을 적용했다.
- 2.1 RC1의 주행과 충돌, 코스 경로, 타이어와 피트 규칙을 유지했다. 기본 추적 카메라 구도와 서킷의 외관, 조명과 재질을 변경했다.

시승 빌드다. Studio 실기와 공개 서버에서의 권한별 동작은 아직 검증하지 않았다. 메뉴에 MESH FALLBACK이 표시되면 위 메시 설정 안내를 확인한다.

---

# PHILAMENT · Breakwater GP 2.1 RC1

**[전체 게임 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.1.0-rc1/dist/Formula-BreakwaterGP-v2.1.0-rc1.zip)** · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.1.0-rc1/dist/Formula-BreakwaterGP-v2.1.0-rc1.rbxlx) · [Blender/FBX 차량](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.1.0-rc1/dist/Breakwater-Cars-v2.1.0-rc1.zip) · [조작법 및 메시 설정](docs/15_BREAKWATER_V21.md)

![Blender에서 실제 제작 및 렌더한 차량](docs/Car-v21.jpg)

**2.1 변경사항:** 정차 후 후진, 1:1 재추월, 강한 잔디/타이어 마모 페널티, 피트 벽/진입/합류, O 일시정지 패널, 섹터 타이머 색상, 3종목만 선택, Blender 곡면 메시 차량. P 연습, E 종목, Enter 경기, I 피트 전략.

Studio 실제 실행 및 메시 권한 검증 전 RC입니다. 전체 설치 가이드와 제한은 위 문서에 있습니다.

---

# PHILAMENT · Breakwater GP 2.0 RC1

**[전체 게임 ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.0.0-rc1/dist/Formula-BreakwaterGP-v2.0.0-rc1.zip)** · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.0.0-rc1/dist/Formula-BreakwaterGP-v2.0.0-rc1.rbxlx) · [차량 6대](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.0.0-rc1/dist/Breakwater-Cars-v2.0.0-rc1.zip) · [조작법과 공개 전 점검표](docs/14_BREAKWATER_V20.md)

![출발 그리드와 경기 설정](docs/Grid-v20.jpg)

## 첫 경기

**Formula-BreakwaterGP-v2.0.0-rc1.rbxlx**를 Roblox Studio에서 열고 **F5**를 누른다. **Q**는 코스, **E**는 종목 선택이다. **Enter**로 경기를 시작하고 방향키 또는 WASD로 달린다. **Ctrl / Space**는 부스트, **C**는 시점, **G**는 유도선, **O**는 싱글 일시정지, **X**는 그리드 복귀다. 가볍게 주행하려면 **F → ↑**로 플라잉 스타트 연습을 시작한다.

| 코스 | 길이 | 주요 구간 |
|---|---:|---|
| Breakwater | 2.369 km | 등대와 항구, 복합 S자와 헤어핀 |
| Tideway | 2.192 km | 항만 크레인, 빠른 코너 |
| Iron Heights | 2.336 km | 철골 지붕과 후반 연속 코너 |

세 코스의 아스팔트는 경계선이 맞닿게 잘라서 같은 높이에 배치했다. 기본 추격 카메라 거리는 7.35 m에서 5.15 m로 줄였다. 부스트를 쓰면 화면 가장자리의 속도선과 시야각이 함께 바뀐다. **V**로 화면 효과를 줄일 수 있다.

![기본 추격 카메라와 부스트](docs/Boost-v20.jpg)

## 피트 전략

그랑프리에서 출발 전 **Y**로 LIGHT FUEL을 고르면 첫 랩에 급유를 시험하기 좋다. **T / Y / U**로 교체용 타이어와 급유, 수리를 선택한다. 마지막 랩 전에 결승선 앞 오른쪽 차로로 **100 km/h 이하**로 들어가면 정비팀이 대기한다. 게이지가 초록 구간을 지날 때 **Space**를 누르면 0.4초가 단축된다.

![피트 정비 시점과 타이밍 입력](docs/Pit-v20.jpg)

## 차고와 경기

**K**로 차고에 들어가 부품과 피트 크루를 강화한다. 라이선스를 올리며 스태프 특전과 도색을 해금한다. 그랑프리, 타임 어택, 1대1, 녹아웃, 게이트 러시, 코스트 컵을 플레이할 수 있다. Live Sprint는 같은 서버의 2~6명이 동일한 성능으로 달리는 비접촉 1랩 경기다.

![차고와 기록 도전](docs/Garage-v20.jpg)

**공개 전 검증 빌드**다. 위 이미지는 게임의 차량·코스와 카메라 데이터를 Blender로 렌더링하고 모의 실행한 UI를 결합한 미리보기다. 시작 화면의 NO AUDIO는 모의 실행에 오디오 장치가 없어서 나타난다. OGG 효과음 6개와 공개용 ID 연결 도구가 ZIP에 들어 있다. 실제 Roblox에서의 렌더링, 기기별 성능, 오디오 권한, 멀티플레이 및 저장은 [공개 전 점검표](docs/14_BREAKWATER_V20.md)를 참고한다.

## 버전별 다운로드

| 버전 | 즉시 다운로드 | 용도 |
|---|---|---|
| v2.0.0 RC1 | [ZIP](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.0.0-rc1/dist/Formula-BreakwaterGP-v2.0.0-rc1.zip) · [Studio 장소](https://github.com/darkkyoung/Roblox_Formula1/raw/refs/heads/release-breakwater-v2.0.0-rc1/dist/Formula-BreakwaterGP-v2.0.0-rc1.rbxlx) | 3코스, 피트 정비, 차고와 라이선스, 같은 서버 스프린트 |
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

- [v2.0 RC1 조작, 경기, 피트, 오디오 설정과 검증](docs/14_BREAKWATER_V20.md)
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
| 게임 모드: 싱글 연습 / 멀티플레이 레이스 | 싱글 적용, 같은 서버 스프린트 구현 및 실기 검증 대기 |
| 부품 업그레이드 | 6개 항목, 5단계 구현 |
| 특전과 기술 라이선스 | 특전 3종, 라이선스 5단계 구현. 수익화 미정 |
| 프로젝트 공식 명칭·비주얼 | 미정 |

시승판의 초기 설정은 테스트 대상이다. 대화로 결정된 사항은 확정/가설/미정으로 구분하여 갱신한다.
