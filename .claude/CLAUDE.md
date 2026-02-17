# Roguelike Dungeon - Project Context

> 구구단 퀴즈를 활용한 로그라이크 던전 크롤러 게임
>
> **Version**: 1.0.0
> **Engine**: Godot 4.6
> **Developer**: indibery (bery@indischool.com)

---

## Project Overview

교육적 요소(구구단 퀴즈)를 결합한 전통적인 로그라이크 던전 크롤러입니다. 플레이어는 절차적으로 생성된 던전을 탐험하며, 적을 물리치고 퀴즈 기반 아이템을 활용하여 더 깊은 레벨까지 진행합니다.

### Target Platforms
- **macOS**: Native build (primary development platform)
- **Windows**: Cross-platform build
- **Web**: HTML5 export with Korean font support

---

## Technical Architecture

### Core Systems

#### 1. Map Generation (`src/Map/`)
- **DungeonGenerator**: BSP(Binary Space Partitioning) 알고리즘 기반 던전 생성
- **MapData**: 타일 데이터 관리 (FLOOR, WALL)
- **FOV**: Field of View 시스템 (Recursive Shadowcasting)
- **Grid Utility**: 월드 좌표 ↔ 그리드 좌표 변환

#### 2. Entity System (`src/Entities/`)
- **Player** (`Actors/player.gd`):
  - WASD/방향키 이동, Space/J 공격
  - Inventory 컴포넌트 보유
  - 발사체 기반 원거리 공격
- **Enemy** (`Actors/enemy.gd`):
  - 추적 AI (플레이어 감지 시)
  - 근접 공격 패턴
- **Health Component**: 모든 Actor의 HP 관리
- **Hitbox/Hurtbox**: Area2D 기반 충돌 검사
- **Portal** (`portal.gd`): 레벨 진행 트리거

#### 3. Item System (`src/Entities/Items/`)
- **ItemData**: Resource 기반 아이템 정의
  - `Type`: HEAL, WEAPON, SHOES
  - 퀴즈 실패 시 패널티 메커니즘 포함
- **Inventory**: 최대 5개 슬롯 (1~5번 키)
- **ItemPickup**: 필드 아이템 (FOV 가시성 연동)

#### 4. UI System (`src/UI/`)
- **MainMenu**: 타이틀 화면
- **HUD**:
  - HP 바, 레벨/점수 표시
  - 인벤토리 슬롯 시각화
  - 미니맵
  - 메시지 로그 (MessageBus 연동)
- **PauseMenu**: ESC 일시정지
- **GameOver**: 통계 표시 (점수, 킬, 아이템 사용, 플레이 타임)

#### 5. Utilities (`src/Utils/`)
- **MessageBus**: 전역 이벤트 버스 + 로그 메시지
- **SceneTransition**: 페이드 전환 효과
- **Grid**: 16px 타일 기반 좌표 변환

---

## Code Conventions

### GDScript Style
- **Indentation**: Tabs (Godot 기본)
- **Naming**:
  - Classes: PascalCase (`DungeonGenerator`)
  - Variables/Functions: snake_case (`player_grid_pos`, `_update_fov()`)
  - Private functions: `_` prefix
  - Constants: SCREAMING_SNAKE_CASE (`TILE_SIZE`)
- **Signals**: Past tense naming (`died`, `health_changed`, `item_used`)
- **Type hints**: 가능한 모든 곳에 사용 (`var map: MapData`)

### File Organization
```
src/
├── Entities/
│   ├── Actors/       # Player, Enemy, Health component
│   ├── Items/        # ItemData, Inventory, Pickup
│   └── Projectiles/  # Bullet
├── Game/             # Main game loop (game.gd)
├── Map/              # Dungeon generation, FOV
├── UI/               # All UI scenes
└── Utils/            # Singletons, helpers
```

### Scene Structure
- `.tscn` files은 `.gd` 파일과 동일 디렉토리에 위치
- `.uid` files은 Godot가 자동 관리 (Git 추적 O)

---

## Game Design Parameters

### Constants
- `TILE_SIZE`: 16px
- `FOV_RADIUS`: 8 tiles
- Resolution: 480x270 (internal), 1280x720 (window)

### Balancing
- **Initial enemies per room**: 2
- **Enemy scaling**: `min(2 + (level-1)/2, 5)`
- **Score per kill**: 10 (L1), 15 (L2), 20 (L3+)
- **Item drop chance**: 70% per room
- **Item distribution**:
  - 25% Potion (HP +30)
  - 35% Sword (ATK quiz)
  - 40% Shoes (SPD quiz)

### Quiz System
- Sword: 정답 시 공격력 +1, 오답 시 -1
- Shoes: 정답 시 속도 +1%, 오답 시 -1%
- 구구단 범위: 2~9단 (구현은 향후 확장 가능)

---

## Asset Management

### Graphics (`assets/images/`)
- 모든 스프라이트: 직접 제작
- `*_old.png`: 레거시 버전 (사용 안 함, 참고용)
- Pixel art style (16x16 기본)

### Audio (`assets/audio/`)
- **BGM**:
  - `menu_theme.wav`: 메인 메뉴
  - `dungeon_theme.wav`: 게임 플레이
- **SFX**: hit, shoot, pickup, portal, death, correct, wrong

### Fonts (`assets/fonts/`)
- **DungGeunMo.ttf**: 한글 지원 픽셀 폰트 (웹 빌드 필수)

---

## Build & Export

### Export Presets (`export_presets.cfg`)
- **macOS**: `.app` bundle
- **Windows**: `.exe` (64-bit)
- **Web**: HTML5 with SharedArrayBuffer support
  - Custom HTML template for Korean font loading
  - `build/web/` 디렉토리에 출력

### Build Process
1. Godot Editor에서 "Export" 메뉴 사용
2. Web build는 별도 HTTP 서버 필요 (`python -m http.server`)
3. `.gdignore`를 통해 빌드 파일 제외

---

## Development Guidelines

### When Adding Features
1. **New Enemy Types**:
   - `enemy.gd` 상속 또는 변형
   - AI 로직은 `_physics_process`에 구현
2. **New Items**:
   - `ItemData.Type` enum에 추가
   - `game.gd`의 `_random_item()` 수정
   - Inventory 슬롯 제한 고려
3. **UI Changes**:
   - `ui_theme.tres` 스타일 활용
   - `MessageBus.log_msg()` 사용 권장

### Known Limitations
- FOV는 직사각형 격자 기반 (대각선 가시성 근사치)
- 적 AI는 단순 추적만 구현 (장애물 회피 없음)
- 세이브/로드 시스템 미구현 (향후 추가 예정)
- 모바일 터치 컨트롤 미지원

### Testing Notes
- F11: 전체화면 토글
- ESC: 일시정지 메뉴
- 웹 빌드 테스트 시 CORS 정책 확인 필요

---

## Deployment Status

### Current State (v1.0.0)
- ✅ 코어 게임플레이 완성
- ✅ 3개 플랫폼 빌드 생성됨
- ✅ 한글 UI/폰트 지원
- ⏳ Git 저장소 초기화 완료 (2026-02-17)
- ⏳ 원격 저장소 연결 대기

### Next Steps (Post-Release)
- 사운드/음악 추가
- 더 많은 아이템 타입
- 보스 몬스터
- 난이도 선택 옵션
- 도전과제 시스템

---

## Important Notes for Claude

### Godot-Specific Syntax
- Signals: `signal_name.emit(args)` (Godot 4.x)
- Node paths: `$NodeName` shorthand
- Preload vs Load: `preload()` 사용 (컴파일 타임)
- `@export`: Inspector 노출 변수
- `@onready`: `_ready()` 시점 초기화

### Autoload Singletons
- **MessageBus**: 전역 로그 시스템 (`MessageBus.log_msg()`)
- **SceneTransition**: 씬 전환 (`SceneTransition.fade_to()`)

### Debugging
- `print()` 대신 `MessageBus.log_msg()` 권장
- Godot 콘솔에서 에러 스택 트레이스 확인
- Web build는 브라우저 개발자 도구 사용

### Korean Language Support
- 모든 UI 텍스트는 한글
- 주석/커밋 메시지: 한글/영어 혼용 가능
- 변수명: 영어 (GDScript 컨벤션)

---

**Last Updated**: 2026-02-17 by Claude Sonnet 4.5
