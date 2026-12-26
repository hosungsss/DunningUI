<p align="center"><img src="Icon.png" width="96" height="96" alt="DunningUI"></p>

# DunningUI · Season 3

**v3.0.1** · World of Warcraft Retail · Midnight 12.1.7.71586 · Interface 120107

[한국어](#ko) · [English](#en) · [변경 이력 / Changelog](#changes) · [폴더 구조 / Folder structure](#tree) · [Download ZIP](https://github.com/hosungsss/DunningUI/archive/refs/heads/main.zip)

<a id="ko"></a>
## 한국어

더닝UI는 블리자드 기본 화면에 필요한 기능을 골라 더하는 한밤 전용 애드온입니다. 기본 배치를 유지한 채 상점 자동화만 쓰거나, 플레이어와 대상 프레임을 대칭으로 놓고 행동 단축바를 세 줄로 정리할 수 있습니다.

**제작자** 아즈샤라 호드 더닝 · [공식 블로그](https://dunui.tistory.com/) · [구글에서 ‘더닝UI’ 검색](https://www.google.com/search?q=더닝UI)

### 특장점

- **선택형 설정** — `/dui`에서 기본 설정, 추가 기능, 프로필, 화면 배치, 진단을 관리합니다.
- **일상 편의 기능** — 회색 아이템 판매와 개인·길드 수리를 선택할 수 있습니다. 상인을 열 때 Shift를 누르면 자동 판매와 수리를 건너뜁니다.
- **화면 정리** — 좌우 독수리 장식을 배경·테두리·매크로 이름과 별도로 제어합니다. 지도 좌표와 정렬용 격자도 제공합니다.
- **설정 복구와 진단** — 사용자 설정 한 세트를 저장하고 직전 변경을 되돌릴 수 있습니다. 오류 기록과 성능 측정 명령을 제공합니다.
- **간편한 설치** — LibStub과 AceLocale을 포함하며 한국어를 비롯한 9개 언어 파일을 제공합니다.

### 설치와 첫 실행

1. 게임을 종료하고 기존 `DunningUI` 폴더와 계정의 `SavedVariables/DunningUI.lua`를 백업합니다.
2. 위 ZIP을 풀고 **안쪽 `DunningUI` 폴더만** `World of Warcraft/_retail_/Interface/AddOns/` 아래에 복사합니다. 최종 경로는 `AddOns/DunningUI/DunningUI.toc`입니다.
3. 캐릭터 선택 화면에서 DunningUI를 켭니다. 접속 후 전투 밖에서 `/dui`를 열고 옵션을 선택한 뒤 `/rl`로 다시 불러옵니다.

독수리만 숨기려면 배경·테두리·이름 숨김 옵션은 끄고 `/dui gryphon hide`를 실행하세요. 블리자드 기본 모드에서는 장식 변경이 적용되지 않습니다.

<a id="en"></a>
## English

DunningUI is a modular addon for World of Warcraft Retail: Midnight. Keep Blizzard’s layout and enable only the conveniences you want, or arrange the player and target frames symmetrically above three action bars.

**Author** Dunning · Horde, Azshara (KR) · [Project blog](https://dunui.tistory.com/) · [Search Google for 더닝UI](https://www.google.com/search?q=더닝UI)

### Highlights

- **Selectable features** — Manage general settings, extras, profiles, layout and diagnostics in `/dui`.
- **Merchant tools** — Choose gray-item selling and personal or guild repairs. Hold Shift when opening a merchant to skip both automation features.
- **Layout controls** — Toggle the gryphons independently of the bar background, borders and macro names. Map coordinates and an alignment grid are available.
- **Recovery and diagnostics** — Save one custom snapshot, undo the last change, inspect recorded errors and sample performance.
- **Self-contained installation** — Includes LibStub, AceLocale and nine locale files.

### Installation and first use

1. Close WoW. Back up your existing `DunningUI` folder and account-level `SavedVariables/DunningUI.lua`.
2. Extract the ZIP above. Copy **only the inner `DunningUI` folder** into `World of Warcraft/_retail_/Interface/AddOns/`. Check for `AddOns/DunningUI/DunningUI.toc`.
3. Enable DunningUI at character selection. Outside combat, open `/dui`, choose your options and reload with `/rl`.

To hide only the gryphons, leave the background, border and name option off and run `/dui gryphon hide`. Stock mode leaves Blizzard artwork untouched.

## 명령어 / Commands

| Command | 한국어 | English |
|---|---|---|
| `/dui` | 설정 열기 | Open settings |
| `/dui gryphon hide` · `/dui gryphon show` | 독수리 숨김 · 표시 | Hide or show gryphons |
| `/dui save` · `/dui custom` | 사용자 설정 저장 · 불러오기 | Save or load the custom snapshot |
| `/dui undo` | 직전 변경 취소 | Undo the last change |
| `/dui stock` · `/dui restore` | 기본 모드 전환 · 복귀 | Enter or leave stock mode |
| `/dui status` · `/dui errors` · `/dui perf` | 상태 · 오류 · 성능 | Status, errors and performance |
| `/align` · `/rl` | 격자 전환 · UI 다시 불러오기 | Toggle grid or reload UI |

<a id="changes"></a>
## 변경 이력 / Changelog

### 3.0.1

- **한국어** — 한밤의 `MainActionBar.EndCaps` 구조를 지원합니다. 좌우 독수리를 기본으로 숨기고 전투 종료 및 편집 모드 변경 후 다시 적용합니다. 별도 버튼과 명령어를 추가하고, 경험치바 우선순위 함수 누락과 손상된 오류 기록을 처리했습니다. 제작자·버전·검색 안내를 추가했습니다.
- **English** — Added support for Midnight’s nested `MainActionBar.EndCaps`. Gryphons are hidden by default, with a separate button and commands. Their visibility is reapplied after combat and layout edits. Added safeguards for missing status-bar priorities and malformed error records, plus author, version and search information.

### 3.0.0

- **한국어** — 한밤용 시즌 3 정식판입니다. 블리자드 설정 메뉴에 선택형 편의 기능, 클래식 배치, 사용자 설정 저장·복구 및 진단 도구를 통합했습니다.
- **English** — Season 3 release for Midnight. Added a unified Blizzard settings panel for optional conveniences, the classic layout, configuration snapshots, recovery and diagnostics.

<a id="tree"></a>
## 애드온 폴더 구조 / Folder structure

```text
DunningUI/
├── DunningUI.toc           버전·로드 순서 / Metadata and load order
├── DunningUI.lua           이벤트·설정·편의 기능 / Events, settings and utilities
├── Modules/
│   ├── Classic.lua         행동바·유닛 배치 / Action bar and unit layout
│   └── Control.lua         설정 복구·진단 / Recovery and diagnostics
├── Locales/
│   ├── Locales.xml         언어 로드 순서 / Locale loading order
│   └── DunningUI-*.lua     언어별 번역 / Translations by locale
├── Media/
│   └── Icon.tga            게임 내 아이콘 / In-game icon
├── Libs/
│   ├── Load_Libraries.xml  라이브러리 로드 / Library loader
│   ├── LibStub/            라이브러리 등록 / Library registry
│   └── AceLocale-3.0/      다국어 지원 / Localization
└── README_koKR.txt         한국어 안내 / Korean guide
```

## 검증 및 제보 / Testing and feedback

3.0.1은 Lua 5.1 모의 환경에서 검사했습니다. 실제 한밤 클라이언트에서 독수리 표시와 전투 중 보호 동작은 추가 확인이 필요합니다. [오류 제보](https://github.com/hosungsss/DunningUI/issues) 시 게임 빌드, 재현 순서, 오류 문구를 알려 주세요.

Version 3.0.1 was tested with Lua 5.1 and simulated WoW APIs. Gryphon visibility and protected actions still need live-client verification. Please include your game build, reproduction steps and error text in [bug reports](https://github.com/hosungsss/DunningUI/issues).

