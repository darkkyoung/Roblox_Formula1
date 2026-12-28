# Breakwater GP — Rojo 개발 환경

기준: v2.7.0, a1f80f5770baa9036c0c7a83aa439fab12fb6ad7.
개발 브랜치: `develop-rojo`. 기존 버전 브랜치와 dist 파일을 변경하지 않는다.
주행, UI, 멀티플레이, 카메라, 모델, 텍스처 자체를 변경하지 않은 개발환경 전환이다.

## 1. 최초 설치 (Windows)

1. Git이 없다면 PowerShell에서 `winget install --id Git.Git --exact` (이미 설치되어 있으면 생략).
2. [Rojo 공식 CLI v7.6.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.6.1)의 Windows x86_64 바이너리를 내려받아 PATH에 있는 폴더에 압축 해제한다. 또는 `winget install --id Rojo.Rojo --exact`로 Rojo 7 CLI를 설치한다. Rokit 사용자라면 소스를 받은 뒤 `rokit install`로 저장소의 고정 버전을 설치할 수 있다. VS Code 확장만 설치한 경우 CLI가 PATH에 없을 수 있다.
3. 새 PowerShell을 열어 `git --version`, `rojo --version` 실행. Rojo 7.x를 확인한다.
4. Roblox Studio를 닫고 `rojo plugin install` 실행 후 Studio를 다시 연다. 이는 Git과 Studio를 연결하는 Rojo 자체 플러그인이다. 별도의 ChatGPT 연동은 사용하지 않는다.

공식 문서: [설치](https://rojo.space/docs/v7/getting-started/installation/), [Live sync](https://rojo.space/docs/v7/getting-started/new-game/), [동기화 제한](https://rojo.space/docs/v7/sync-details/).

## 2. 개발 브랜치 받기 (최초 한 번)

PowerShell에서 원하는 개발 폴더를 선택한다. 예:

```powershell
cd D:\Game_Making\Roblox
git clone --branch develop-rojo --single-branch https://github.com/darkkyoung/Roblox_Formula1.git Formula1-Dev
cd Formula1-Dev
```

기존 폴더는 덮어쓰지 않는다. 저장소 액세스가 필요하면 Git Credential Manager/GitHub Desktop의 정상 로그인 흐름을 사용한다.

## 3. Studio 연결

1. 복제한 폴더의 `Start-Dev.cmd`를 더블클릭. 최초에만 v2.7 RBXLX를 `.local/Breakwater-Dev.rbxlx`로 복사하고, Rojo 서버를 localhost:34872에서 실행한다.
2. Roblox Studio에서 **그 개발용 파일**을 연다. 기존 원본이나 출시된 게임에 바로 연결하지 않는다.
3. Play를 종료한 편집 모드에서 Plugins → Rojo → Connect (localhost / 34872). 초기 변경 목록을 검토하고 연결한다.
4. Explorer에서 ReplicatedStorage > DrivingLab, ServerScriptService > Lab, StarterPlayer > StarterPlayerScripts > Drive 확인. Output의 예상 메시: Formula mesh ready (12 그룹, baked/fixed/imported 합계), Formula23 PBR groups (지원 시 4/4).
5. Play로 연습 주행 및 로컬 멀티 테스트. 앞으로 스크립트가 수정되면 편집 모드에서 sync된 뒤 Play를 다시 시작한다.

Rojo는 DrivingLab 폴더를 소스가 관리하는 영역으로 취급하고, 외부/알 수 없는 인스턴스는 상위 서비스에서 보존한다. Workspace, Lighting, 카메라, StarterGui 등 전체 서비스를 강제 동기화하지 않는다. 해당 장면은 기존 시드의 설정 및 실행 시 코드에 의해 만들어진다. Studio에서 관리 영역 내부를 직접 수정하면 이후 소스가 덮어쓸 수 있으므로, 코드는 Git checkout의 src/에서 수정한다. Studio 저장은 개발용 파일에만 한다. Rojo 연결만으로 출시된 게임이 업데이트되지는 않는다.

## 4. 이후 개발 (매번 파일 다운로드 불필요)

- 일반 모드: 새 커밋 후 프로젝트 폴더에서 `git pull --ff-only`. Rojo 서버가 수정된 소스를 편집 모드에 동기화한다.
- 자동 모드: `Watch-Dev.cmd`를 별도 창에서 실행. 기본 20초마다 공식 origin/develop-rojo를 확인하고, 작업 폴더가 깨끗하고 fast-forward 가능한 경우만 최신 커밋을 받는다. 작업 중인 변경 또는 브랜치 차이가 있으면 자동 반영을 멈춘다. 네트워크 오류는 재시도한다. Ctrl+C로 종료. 강제 리셋/삭제/자동 커밋/배포 없음.
- 매번 Play Stop → Studio 동기화 확인 → Play. 실행 중 생성된 모델, 캐시된 require 모듈, 서버 상태는 자동 재실행된다고 가정하지 않는다.
- 새로운 Lua 파일을 추가/삭제/이름 변경할 때는 `python tools/rojo_project.py`를 실행해 default.project.json도 커밋. 프로젝트 매핑 변경 시 Rojo 서버 재시작 및 재연결 권장.
- 원격 커밋을 가져오기 전, 관리되는 Studio 스크립트에서 직접 작업하던 내용은 별도로 소스에 저장해야 한다. Git은 Studio 내부의 미저장 편집을 감지할 수 없다.
- 실제 글로벌 멀티플레이는 게시된 별도 테스트 경험에서 확인한다. 게시와 실제 출시 브랜치 갱신은 별도 승인 단계다.

## 5. 모델 자동 반영

이 프로젝트는 기존 Blender 차량의 12개 이름 지정 그룹을 MeshFactory가 런타임에 EditableMesh로 생성한다. 따라서 FBX 수동 임포트나 새 RBXLX를 반복할 필요 없이 코드 데이터 파일로 형상 변경을 전달할 수 있다.

```text
assets/Formula23.blend
  -> tools/export_live_mesh.py (Blender background)
  -> src/MeshData1.lua ... MeshData4.lua
  -> GitHub commit -> Git pull -> Rojo -> Studio Play restart
```

### ChatGPT가 모델을 수정하는 경우
Blender 원본과 갱신된 4개 MeshData 모듈을 함께 커밋한다. 일반 코드와 동일하게 Git/Rojo로 내려오고, Play를 다시 시작하면 모델이 생성된다.
생성된 데이터는 직접 손으로 편집하지 않는다. 트랙/라이팅/이펙트는 Scenery, Circuit, Marina, Materials 등 소스 코드가 변경되면 같은 방식으로 반영된다.

### 사용자가 Blender에서 직접 모델을 수정하는 경우
1. [Blender](https://www.blender.org/download/) 설치(기존 모델은 4.3.2로 검증). `assets/Formula23.blend` 열기.
2. 모델을 편집하고 저장. 12개 객체 이름 유지: Paint, Trim, Accent, Carbon, Alloy, Visor, Helmet, Light, TireF, TireR, RimF, RimR. RHS 바퀴는 표시용 복제이므로 원본 바퀴 메시를 편집한다. Blender의 X 우측, Y 전방, Z 위, 단위 m를 유지. 바퀴의 차량 배치/축은 물리 코드가 관리하며 별도 수정하지 않는다.
3. `Export-Model.cmd` 더블클릭. 설치 위치가 특이하면 `Export-Model.cmd "C:\path\to\blender.exe"` 또는 아래 명령을 실행한다.

```powershell
blender -b assets/Formula23.blend --python-exit-code 1 --python tools/export_live_mesh.py
```

4. 데이터 생성 성공 후 Studio Stop → 동기화 → Play. Git에 반영할 경우 .blend와 생성된 MeshData 모듈을 같은 커밋으로 검토한다. 로컬 수정이 있으면 Watch-Dev가 자동 갱신을 중지하는 것이 정상이다.
5. 배포용 FBX를 사용하는 경우에는 Blender에서 별도로 내보내어 assets/Formula23.fbx도 갱신한다. Export-Model은 런타임용 형상 데이터만 갱신한다.

### 범위와 한계
- 모델 변환은 메시 형상/삼각형/일반 정점 노멀을 지원한다. 평가된 Blender 모디파이어를 사용하며 기존 게임의 재질 그룹/자동 UV/팀 컬러를 유지한다. Blender 전용 셰이더 노드, 임의 UV, 텍스처 이미지 자체, 리깅/애니메이션, Terrain/CSG, MeshPart.MeshId는 이 경로로 그대로 전송되지 않는다. 실제 외부 텍스처와 게시용 메시 자산은 Roblox에 업로드하고 경험 소유 권한에 맞는 ID를 연결해야 한다.
- 기존의 선택적 ReplicatedStorage/FormulaMeshTemplates가 있으면 해당 imported 모델이 런타임 데이터보다 우선한다. **자동 메시 테스트는 그 폴더가 없는 v2.7 개발 사본에서 진행**한다. 기존 임포트된 모델을 사용하는 경우 자동 생성 경로 대신 임포트 자산을 별도 갱신한다.
- EditableMesh 사용 가능 여부, 디바이스 메모리에 따라 기존 MeshFactory의 고정 크기/기본 파츠 대체 경로가 동작한다. 실제 엔진 렌더링 검증은 Studio에서 필요하다. Exporter는 프로젝트의 보수적 19,500개 전체 삼각형, 그룹당 10,000개, 모듈당 200KB 미만을 검증하고 실패하면 소스 쓰기를 시작하지 않는다.
- 자동 업데이트와 모델 생성은 편집 주기를 단축하지만, 신규 모델 디자인/텍스처 제작 자체가 즉시 완료되는 것은 아니다.

## 6. 테스트 및 출시

개발만 하는 사용자에게 Python/Lua는 필수가 아니다. 개발자/CI는 다음으로 검증한다:

```text
python tools/rojo_project.py --check
python tests/rojo_seed_parity.py    # 최초 마이그레이션 시드와 소스의 일치 검증 전용
blender -b assets/Formula23.blend --python-exit-code 1 --python tools/export_live_mesh.py -- --check
texlua tests/mesh_budget23.lua
```

기존 v2.7 정식 빌드 경로는 `python build.py` (Python과 Lua/texlua 필요). 후속 버전은 버전 번호와 해당 릴리스 검증/가이드를 갱신한 뒤 별도로 RBXLX/ZIP을 만들고 보관한다. `rojo build`로 만든 파일은 이 프로젝트의 전체 기존 편집 미리보기/장면 설정을 포함하는 출시 빌드가 아니다.

이번 확인: 44개 기존 스크립트의 경로/클래스/내용이 RBXLX 시드와 일치, Blender 원본에서 12개 그룹/18,914 삼각형 기존 데이터 바이트 단위 재현, 임시 형상 변경의 해당 그룹 재생성, 기존 메시 메모리 모의 테스트 통과. Linux 작업 환경에 Rojo CLI 및 Windows Studio 실행은 없으므로 실제 플러그인 연결과 Windows 실행은 첫 설정 후 확인 필요하다.
