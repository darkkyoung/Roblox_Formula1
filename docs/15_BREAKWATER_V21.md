# Breakwater GP v2.1.0-rc1 — owner feedback build
## 실행
ZIP을 풀고 Formula-BreakwaterGP-v2.1.0-rc1.rbxlx를 Roblox Studio로 연다. F5(Play). 이전 버전 보존.
- ↑/W 가속, ↓/S 브레이크; 정차 후 0.22초 계속 누르면 후진 R (최대 36km/h), 가속을 누르면 후진을 정지한 뒤 전진. ←/→ 또는 A/D 조향.
- Ctrl/Space 부스트. 유효/무효 랩 모두 충전. C 시점, O 일시정지(싱글만), R 복구, X 그리드.
- P 연습, F 플라잉 스타트. Enter 경기. E는 Grand Prix(3랩, AI 5대), Head to Head(2랩, AI 1대), Live Sprint(같은 서버 2~6인, 비접촉 1랩)만 순환한다. 나머지 종목 코드는 과거 기록 호환용으로 보존하고 UI/새 경기 서버에서 숨김.
- I 또는 PIT 버튼으로 피트 전략 창. T 타이어, Y 급유, U 수리 선택. 결승선 118~99m 전의 오른쪽 진입로에서 100km/h 이하로 들어가면 정비 절차 시작. 정비 게이지 초록 구간에 Space. 완주 랩에서도 필요하면 연습 중 피트 가능.
- K 차고. 부품, 라이선스, 스태프 및 도색 유지.
## 변화
- 잔디 전체 진입: 가속 저항 및 약 45km/h 상한, 부스트 차단. 한쪽/일부 타이어 이탈은 비례 페널티. 마모는 28% 이후 점진적으로 감속, 하드/소프트의 수명 차이. 실 테스트(모듈, 기본 건조, 새 차 300km/h 시작, 3초 가속) 0% 307.9, 50% 237.9, 80% 151.6, 100% 98.6 km/h. 라이브 멀티는 공정하게 동일 사양(마모/정비 제외).
- 1대1의 추월 경로 선점 및 직선 추월 시 부스트 허용. 117m의 32m/s 플레이어, 100m의 44m/s 상대라는 고정 테스트에서 2.37초 뒤 8m 이상 재추월, 충돌 0. 실제 거리와 속도 제한을 지키며 순간이동 없음.
- 분리 콘크리트 피트 벽(68m), 펜스, 진입/합류 경계, 계측된 피트 구간 속도. 유효 여부는 랩 전체에서 감시.
- HUD: 독립적인 원본 디자인, 좌측 위치/랩/타이어 및 미니맵, 우측 속도/기어/부스트 및 랩타임, 하단의 섹터 스트립. 보라=세션 최고, 초록=개인 개선, 노랑=개선 없음, 빨강=무효. 멀티의 세션 상대 섹터 기록은 아직 동기화하지 않음.
- O는 우선순위 높은 ContextActionService 액션, 별도 일시정지 패널 및 버튼. 멀티 중에는 일시정지 금지.
## 메시 차량
assets/Formula21.blend는 Blender에서 제작한 원본, Formula21.fbx는 실제 메시 교환 파일. 물리 루트/충돌 크기는 그대로이며 차체/윙/헤일로/헬멧/서스펜션/휠을 곡면과 단면으로 만들었다. 12개의 재질 그룹을 플레이 시 MeshPart로 생성 후, 6대의 도색과 회전 가능한 휠에 재사용. Blender의 재질 조명 렌더는 docs/Car-v21.jpg (인게임 화면 아님). 고유 스폰서 UV 텍스처/각 팀별로 다른 바디는 없음.
### EditableMesh 허용 및 우회
Runtime MeshPart는 AssetService:CreateEditableMesh, CreateMeshPartAsync(Content.fromObject(mesh)) 필요. 지원하지 않거나 경험 권한/기기의 메모리 제한이 있을 때 기존 파츠 모델로 자동 대체하고 메뉴의 MESH FALLBACK 표시 및 Output 경고를 보여 준다. Roblox Studio의 실제 실행은 아직 확인하지 못했으므로 출시 전 반드시 PC에서 확인한다.
권한 제한 해결: 공개 경험에서 Roblox의 Mesh & Image APIs 사용 설정과 계정 자격 조건을 확인한다. 또는 Studio의 3D Importer로 assets/Formula21.fbx를 가져와 12개 MeshPart를 각각 유지하고(병합하지 않음), 가져온 모델을 선택한 뒤 tools/install_meshes.lua를 Studio Command Bar에서 실행한다. ReplicatedStorage/FormulaMeshTemplates에 정규화된 템플릿이 저장되고 다음 Play에서는 EditableMesh 생성 대신 해당 MeshPart를 사용한다. FBX Importer는 그룹 이름과 축을 검증하는데 실제 가져오기 작업은 아직 검증하지 못했다.
## 배포 전 확인
Lua 5.3 모듈/클라이언트 모의 구동과 RBXLX 구조 및 ZIP 무결성 검사 포함. Studio 실제 기기/실서버 멀티/메시 권한과 성능, 사운드 에셋 권한, HUD 해상도 점검이 남음. 출시 승인판이 아닌 사용자 테스트 RC.
