# PHILAMENT · Breakwater GP v2.3.0

Studio에서 Formula-BreakwaterGP-v2.3.0.rbxlx를 열고 F5로 시작한다. P는 연습, Enter는 경기, Tab은 설정, Q는 코스 순환, N은 날씨, V는 효과 간소화, O는 싱글 일시정지다. C로 시점, G로 유도선, M으로 음소거를 전환한다. Ctrl 또는 Space로 부스터를 사용한다.

## 코스별 시승

- Breakwater는 맑은 오후의 해안 서킷이다. 출발 직선 왼편에 관람차와 표지탑이 보인다.
- Tideway는 따뜻한 석양과 항만 조명, 후반 직선의 사장교와 컨테이너가 특징이다.
- Iron Heights는 차가운 아침빛, 제철소 굴뚝과 배관이 가로지르는 구간을 추가했다.
- 코너 접근 표지와 바깥 자갈 구역의 사선 도색을 추가했다. 도로와 충돌벽 좌표, 공략선과 트랙 리밋은 v2.2.3 기준이다.
- 비가 오면 하늘과 그림자가 흐려지고 뒷바퀴에 물보라가 생긴다. 강한 제동 때 연기, 잔디나 자갈 위에서 먼지, 부스터 사용 중 윙 양끝에 빛의 궤적이 보인다. V로 효과를 줄일 수 있다.

## 차량

Blender로 생성한 Formula23을 12개 재질 그룹과 4개 데이터 모듈로 내장했다. 그룹 원본 기준 10,774 정점과 18,914 삼각형이다. 바퀴는 좌우에 복제한다. 기본 빌드에서 FBX를 따로 가져올 필요는 없다. Blender 앞뒤 렌더는 형상 확인용이며 Studio 캡처와는 조명과 재질 차이가 있다.

첫 실행 시 Output에서 Formula mesh ready와 Formula23 PBR groups를 확인한다. 12 baked 또는 고정 크기/가져온 메시 포함 총 12개, PBR 4/4가 정상 경로다. 가용 메모리와 API 지원에 따라 기본 재질 또는 파츠 차체가 사용될 수 있다. 만약 필요한 경우 ZIP의 assets/Formula23.fbx를 12개 그룹을 합치지 않고 가져온 후 해당 모델을 선택하고 tools/install_meshes.lua를 Command Bar에서 실행한다. 원본 모델은 장면에서 치우고 저장한다.

## 오디오와 배포

기존 6종에 RPM 연동 흡기음, 풍절음, 노면음과 변속음을 더했다. Studio 내장 샘플 경로가 작동하지 않으면 NO AUDIO가 표시된다. 공개 플레이용 ID는 기본값 0이다. 배포하는 계정 또는 그룹으로 audio 폴더의 OGG 10개를 등록하고 해당 경험의 사용 권한 및 승인 상태를 확인한다. tools/audio_ids.json을 채운 후 전체 ZIP을 푼 폴더에서 다음 명령을 실행하면 원본을 남기고 별도 사본을 생성한다.

```
python tools/bind_audio.py Formula-BreakwaterGP-v2.3.0.rbxlx tools/audio_ids.json
```

기존 6개 ID만 적용한 경우 추가 4개 레이어가 생략된다. Studio에서 직접 수정하려면 ReplicatedStorage → DrivingLab → AudioIds를 사용한다.

## 검증 범위

저장소에서 Python 3, Lua 5.3 또는 texlua로 python build.py를 실행한다. 배포본은 Lua 모의 실행과 XML 및 ZIP 무결성 검사 대상이다. Blender 원본은 blender -b --python tools/model_formula.py로 재생성할 수 있다. tools/foley23.py는 NumPy와 ffmpeg를 사용한다. Studio 실기 렌더링, 모바일 프레임률, 공개 서버 자산 권한과 실제 스피커 재생은 미검증이다. v2.2.3은 별도 브랜치에 보존했다.
