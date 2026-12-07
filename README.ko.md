# tandem-skills

**기획은 agy, 설계와 리뷰는 Claude, 코드는 워커(Claude Sonnet 또는 지정한 다른 에이전트).** Claude Code를 위한 에이전트 팀 스킬.

[English README](README.md)

탠덤 자전거처럼 — 한 명은 방향을 잡고, 한 명은 페달을 밟습니다. 저장소에서 Claude Code를 열고
`/team <작업>`이라고 치면:

```
Antigravity CLI(agy)가 제품 기획 초안 작성 — 흐름, 정책, 예외 상황, 열린 사업 질문
  (헤드리스·읽기 전용, 사용자에게 보이는 변경일 때만). 사업 질문은 사람이 답함
  → Claude가 설계 초안 작성
  → 읽기 전용 Claude 리뷰어가 설계를 깨뜨리려 시도 (저장소를 직접 읽고 파일:라인 인용)
     돈·인증(출시 뒤에는 데이터를 바꾸는 마이그레이션·고객 데이터도)이면 위험 전담 리뷰어가 함께 검토
  → Claude가 항목별로 근거를 들어 반박/수용하고 문서 수정      (최대 2라운드)
  → ★ 사람이 설계 승인 ★
  → 워커가 구현: Claude Sonnet, 또는 지정한 다른 Orca 에이전트(예: agy)
     (자기 터미널 탭에서 도는 감독받는 Orca 워커)
  → 리뷰어가 설계 대비 diff 검토 + Claude가 테스트 재실행 + ponytail-review로 과설계 점검
                                                                  (최대 2라운드)
  → 같은 워커가 수정 → 보고
```

서비스를 처음부터 만드나요? `/team foundation <서비스>`가 먼저 서비스 정본(charter), 되돌리기 비싼
결정, 마일스톤 지도를 정하고 — 그다음 마일스톤 단위로 만듭니다. 마일스톤마다 설계·검토·승인을 한 번씩
하고, 그 안의 슬라이스를 연달아 만듭니다.

MCP도, 데몬도, 스크립트도 없습니다. `SKILL.md` 2개, 리뷰어 서브에이전트 하나, agy용 읽기 전용 기획 에이전트 하나가 전부입니다. 구현자는
[Orca](https://github.com/stablyai/orca) 워커로 띄웁니다. Orca가 없으면 승인된 설계를
`claude --model sonnet`에서 구현한 뒤 리뷰를 받으러 돌아오면 됩니다.

> 이전 버전은 Claude와 Grok을 짝지었습니다(Grok이 구현과 교차 검토). 그 구성은 git 이력의 `5e159ff`까지에
> 남아 있습니다.

## 왜

한 컨텍스트에서 설계하고, 만들고, 자기 작업을 채점하는 에이전트는 자기 실수를 잘 못 찾습니다. 그래서
역할을 나눕니다. 드라이버(MCP 서버, 웹 검색, 프로젝트 메모리, 그리고 사용자가 함께 있는 대화형 Claude Code
세션)가 설계하고, 새 컨텍스트에서 편집 권한 없이 반대하는 게 임무인 리뷰어가 설계를 공격하고, 코드 한 줄이
쓰이기 전에 사람이 승인하고, 별도의 워커가 구현하고, 그 코드를 작성한 모델과 다른 모델의 리뷰어가 설계 대비로
검토합니다.

## 구성

| 스킬 | 하는 일 |
|---|---|
| `/team` | 기능: 위의 기획 → 설계 → 적대 검토 → 승인 → 구현 → 코드 리뷰 루프. 기초 설계: 정본 → 결정 기록 → 마일스톤 지도 → 검토 → 승인. 마일스톤 실행: 마일스톤마다 설계·승인 한 번, 그다음 슬라이스를 연달아 구현·리뷰, 끝에 마일스톤 전체 검토 한 번 |
| `/debate` | Claude가 초안을 쓰고, 다른 모델(드라이버가 Opus면 Sonnet)의 읽기 전용 반론자가 라운드로 공격하고, Claude가 각 항목을 코드로 검증해 합의안 보고. 설계 결정에 단독으로 사용 |

## 요구사항

- [Claude Code](https://code.claude.com) (`claude` PATH, 로그인; 테스트한 버전은 아래)
- [ponytail](https://github.com/DietrichGebert/ponytail) — Claude Code에 필요. 없으면 `/team`이 시작하지
  않음 (설치 참고)
- [Orca](https://github.com/stablyai/orca) — 터미널 탭이 보이는 감독받는 워커에 필요. 없으면
  `claude --model sonnet`에서 직접 구현하고 리뷰를 받으러 돌아오면 됨. 설계·리뷰·기초 설계 모드는 없어도 동작
- 권장: [Antigravity CLI](https://antigravity.google) (`agy` PATH, 확인 창 없이 실행되도록 로그인) — 제품 기획용.
  없거나 실패하면 Claude가 기획을 쓰고 게이트에 그 사실을 적음. 기획 단계는 저장소에서 읽은 내용을 Google로 보냄
- 권장: [context7](https://github.com/upstash/context7) 플러그인 — 설계의 최신성 확인용
  (`/plugin install context7@claude-plugins-official` 후 `/mcp`로 한 번 로그인). `/team`은 설계 전에
  context7과 프로젝트의 DB MCP가 연결돼 있는지 확인하고, 인증이 풀려 있으면 인증을 요청함
- 선택 (`/team` 속도 영향 없음):
  - [ast-grep](https://github.com/ast-grep/ast-grep) (`brew install ast-grep`) — 조사·리뷰 참조 수집 시
    `grep`보다 먼저 쓰는 AST 기반 심볼·호출부 검색
  - [Plannotator](https://github.com/backnotprop/plannotator) (`--minimal` 단독 바이너리, 자동 훅 없음) —
    긴 설계서나 큰 diff에 브라우저 인라인 주석을 달고 싶을 때만 수동으로 `plannotator annotate docs/design/<파일>.md`
    또는 `plannotator review` 실행
  - 프론트엔드 온디맨드 스킬([modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance),
    [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills)의 `react-best-practices` ·
    `web-design-guidelines`)을 `~/.agents/skills/`에 설치 — UI 작업 때만 로드되어 백엔드 실행을 늦추지 않음

Claude Code 2.1.273–2.1.286 (Claude Opus 5 / 5.5 드라이버, Sonnet 5.5 워커), Orca 1.4.204–1.4.220,
Antigravity CLI 1.5, macOS에서 테스트.

## 설치

```bash
git clone https://github.com/sungminpark-biz/tandem-skills.git
cd tandem-skills && ./install.sh          # ~/.claude/ 와 agy의 ~/.gemini/config/ 양쪽에 복사 설치
# 또는: ./install.sh --link               # 심볼릭 링크 — git pull 하면 바로 반영
# 또는: ./install.sh --claude / --agy     # 한쪽 CLI에만 설치
```

ponytail (필수 — agy는 `install.sh`가 함께 설치하며, Claude Code에서는 아래 프롬프트 두 번에 나눠서 설치):
```
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail
```

확인: 새 Claude Code 또는 agy / Orca IDE 세션을 열고 `/team` 또는 `/debate`를 입력. `--claude`는 Claude의
`/team`이 제품 기획에 쓰는 읽기 전용 agy 에이전트 `team-planner`도 설치합니다(`agy agents`로 확인). `--agy`는
agy판 스킬을 `~/.gemini/config/`에 설치하며(100% Vertex AI 크레딧 기반 Gemini 4 Neon + Hydrogen —
`~/.gemini/config/skills/team/run-agent.sh --preflight`로 검증), 셸이 없는 읽기 전용 `team-reviewer`와
`team-survey` 에이전트를 위해 지휘자가 diff, `ast-grep` / `grep -rn` 참조, 절대 경로 파일 목록을 파일로 만들어 넘깁니다.
예전 Gemini CLI판을 쓰던 경우: `install.sh`는 이제 `~/.gemini/skills`, `~/.gemini/agents`,
`~/.gemini/policies`를 건드리지 않으니 쓰지 않는 것은 지우세요.

## 사용법

### 기능 (기본)

Orca 워크트리 안의 Claude Code에서:

```
/team auth 서비스에 refresh-token 로테이션 추가
```

Claude가:
1. agy를 백그라운드로 띄워(`agy -p --agent team-planner`, 파일 읽기와 웹 검색만 가진 에이전트로)
   제품 기획 초안을 받는 동안 코드 조사(넓은 코드베이스면 영역별 병렬 Explore 에이전트, Sonnet으로).
   기획은 흐름, 정책과 예외 상황, 다른 제품들의 방식, 안 만드는 것, 열린 사업 질문. 범위를 바꾸는 사업 질문은
   사용자에게 묻고, `docs/design/<날짜>-<slug>.md` 작성(확정된 기획, 범위, 시그니처, 순서, 완료 기준, 일부러
   안 만드는 것). 리팩터링처럼 사용자에게 보이지 않는 변경은 기획 없음
2. 읽기 전용 `team-reviewer` 서브에이전트에게 적대 검토를 받고(치명 / 누락 / 모호 / ponytail 사다리로 뺄 것,
   근거 첨부) — 돈, 인증, 그리고 출시 뒤에는 데이터를 바꾸는 마이그레이션과 고객 데이터면 위험 전담 리뷰어도
   함께 — 항목별로 코드를 확인해 문서 수정, 반박, 또는 실제 피해가 없는 것은 이유를 적고 넘김
3. **멈추고 요약을 보여줌 — "승인"이라고 할 때까지 아무것도 구현하지 않음**
4. Orca에 워커를 띄우고(`worker-start --spec … --agent claude --model sonnet`, 다른 에이전트를 지정했으면
   `--agent antigravity`(agy), `--agent codex` 등 — 그 에이전트 자체 설정의 모델로 동작) 질문에 답함.
   워커는 설계 범위 안에서 ponytail로 코드를 씀
5. diff 리뷰(Spec 체크: 누락, 요청 안 한 것, 잘못 구현 — 각각 설계 문서 인용, 그리고
   실제 경우에 깨지는 설계 줄 자체; 적대적 `Break it` 체크: 경계/정렬·실패 상태/동시성·diff 바깥
   호출부 및 CSS 캐스케이드/레이아웃; 테스트 체크: 새 테스트마다 변경을 되돌리면 실패하고 실제 입력과
   실제 동작 검증을 쓰는지) + 워커 보고를 믿지 않고 완료 기준을 직접 재실행 + `ponytail-review`,
   승인될 때까지 같은 워커에게 수정 지시 (최대 2라운드), 그다음 전체 테스트를 한 번 (전체 테스트
   수정 라운드가 돌면 통합 diff 재검토 1회 추가)
6. 보고: 먼저 요청의 목표마다 달성 여부(충족 / 일부 / 미충족, 근거 첨부), 그다음 검토로 바뀐 것, 변경 파일,
   테스트, 남은 운영 단계, 넘긴 지적

"너가 직접 구현해"라고 하면 워커 대신 Claude가 직접 구현하고, 리뷰
단계는 똑같습니다. `sonnet`은 별칭이어서 워커가 항상 최신 Sonnet을 따라갑니다.

Orca가 띄울 수 있는 다른 에이전트로 구현하려면 요청이나 승인 단계에서 말하면 됩니다("구현은 agy").
그 기능이나 마일스톤 실행 동안 유지되고, 그 코드는 Opus가 리뷰합니다. 그런 에이전트는 저장소의 CLAUDE.md를
스스로 읽지 않으므로 작업 지시에 읽으라는 줄이 들어갑니다. 모델 응답 한 단계에서 대기 두 번
연속 멈춰 있는 워커(모델 시간 제한이 없는 에이전트가 있음)는 멈추고 같은 워크트리에서 한 번 다시 띄웁니다.

Orca가 없으면? Claude가 1~3단계까지 하고, `claude --model sonnet`에서 설계를 구현한 뒤 리뷰를 받으러
돌아오라고 안내합니다.

ponytail은 워크플로의 일부입니다. 그 사다리(필요한가? → 재사용 → 표준 라이브러리 → 네이티브 → 한 줄)가 설계가 제안하는
것과 코드 작성 방식을 정하고, `ponytail-review` 삭제 목록은 모든 코드 리뷰에서 돌며 Claude가 걸러서 반영합니다. 상시
모드는 켜 둬도 됩니다. team 프로세스와 부딪히는 곳에서는 team 규칙이 이깁니다 — 설계 문서의 모든 섹션은 빠짐없이 쓰고,
승인 게이트는 건너뛰지 않으며, 구현자는 설계에 있는 것을 빼기 전에 먼저 묻습니다.

### 기초 설계 (서비스를 처음부터)

Claude Code에서:

```
/team foundation 셀러와 바이어가 각자 쓰는 메신저로 거래하는 B2B 도매 마켓
```

Claude가:
1. agy가 정본(charter) 초안 작성 — 누가, 핵심 흐름, 성공/실패 신호, 설계 상한, 하지 않는 것,
   사용자에게 보이는 기능 단위의 마일스톤 후보 — Claude가 코드와 대조해 바로잡고
   `docs/design/foundation/charter.md`로 씀. 모르는 건
   전부 질문으로 바꾸고, 사업 판단은 사용자가 정함
2. 되돌리기 비싼 결정마다 기록 하나 (`decisions/NNN-<slug>.md`: 데이터 모델, 식별, 외부 연동,
   돈 흐름, 런타임…) — 버린 선택지와 날짜가 찍힌 출처 포함
3. `slices.md` 작성: 마일스톤마다 슬라이스 2~4개, M1은 모든 결정을 끝에서 끝까지 한 번씩 거치는 가장 얇은
   뼈대, 그다음은 위험 순서. 슬라이스는 리뷰어 한 명이 한 번에 볼 수 있는 크기
4. 기초 설계 전체에 대해 리뷰어와 위험 전담 리뷰어의 적대 검토 (모순, 빠졌거나 잘못 분류된 결정, 설계 상한
   대비 과설계)
5. **승인을 받으려고 멈춤**, 그다음 M1을 제안

그다음 마일스톤 단위로 만듭니다: `/team M3` (마일스톤이나 슬라이스 이름). 사용자에게 보이는
마일스톤이면 agy가 먼저 기획합니다. Claude가 마일스톤 전체의 설계 문서 하나(기획과 공유
인터페이스 먼저, 그다음 슬라이스별)를 쓰고, 검토를 한 번 받고, 사용자가 한 번 승인합니다. 그 뒤
슬라이스를 연달아 만듭니다. 서로 의존하는 슬라이스는 워커 하나가 차례로, 독립 슬라이스는 각자 하위 워크트리의
워커가 동시에 만들고, 슬라이스마다 코드 리뷰와 로컬 커밋을 거칩니다. 마지막 슬라이스가 들어가거나 부분 실행에서
2개 이상 슬라이스를 마치면 전체 테스트를 돌리고, 같은 때에 새 리뷰어가 최대 셋까지 통합 diff 전체를 읽습니다 —
슬라이스 사이에 있는 것, 깨지는 설계 줄, 넘긴 지적, 그리고 전체 마일스톤 완료 시 운영에 필요한 단계와 낡은 문서까지.
받아들인 지적은 수정 한 라운드로 고칩니다.
보고는 끝에 한 번이고, 다툼이 남은 치명 문제, 2라운드 안에 승인되지 않은 코드 리뷰, 고친 뒤에도 실패하는
테스트, 기초 설계 변경, 사업 판단, 목록 밖의 일이 생길 때만 중간에 멈춥니다.

기초 설계 문서는 무엇을 만드는지와 거기서 나온 안전 규칙(예: "출시 전까지 메시지는 시험 번호로만")의
정본입니다: 기능 설계는 이를 인용만 하고 덮어쓰지 않습니다. 출시 전에는 데이터가 시험 데이터라 이런 규칙은
가볍게 둡니다. 규칙마다 슬라이스당 드는 비용을 적고, 시험 데이터만 지키는 규칙은 승인 요청에서 밝히고 따르지
않습니다. 일하는 방식(누가 구현하나, 승인, 리뷰, 테스트를 얼마나
자주 돌리나, 보고)은
항상 스킬을 따릅니다. 그래서 스킬을 고치면 모든 서비스에 반영되고, 기초 설계나 CLAUDE.md, 거기서 연결한 안내
문서에 그런 규칙이 적혀 있으면 승인 요청에서 밝히고 따르지 않습니다. 슬라이스에서 결정이
틀렸다고 드러나면 그 슬라이스를 멈추고, 대체하는 결정 기록을 새로 써서 검토·승인한 뒤 재개합니다.

### 논의만

```
/debate 세션 저장소를 Redis에서 Postgres로 옮겨야 할까?
```

### Antigravity CLI (`agy`) — Gemini 4 Neon + Hydrogen (`agy/`)

`./install.sh --agy`(또는 `./install.sh`)는 Orca IDE 안의 Antigravity CLI를 위해 `agy/` 에디션을 `~/.gemini/config/`에 설치합니다:
- **100% Vertex AI 과금 안전장치:** `run-agent.sh --preflight`와 모든 서브프로세스 호출에서 `GOOGLE_GENAI_USE_VERTEXAI=true` 및 `GOOGLE_CLOUD_PROJECT` 설정, `GEMINI_API_KEY` / `GOOGLE_API_KEY` 미설정, `~/.gemini/antigravity-cli/settings.json`의 Vertex `gemini-4-neon-*` / `gemini-4-hydrogen-*` 모델 구성을 강제(Hard Block, Carbon 비활성화)합니다.
- **Neon + Hydrogen 역할 분담:** `gemini-4-neon-high`가 지휘·기획·에스컬레이션/통합 후 수정 워커와 모든 일반 코드·설계 리뷰(설계·Step 6 코드·조건부 통합 전체 diff·파운데이션·마일스톤 코드 영역·재검토)를 맡고, `gemini-4-neon-xhigh`가 고난도(Hard/Risk) 단위 및 위험(Risk) 전담 렌즈·파운데이션·변경·출시 보안 리뷰를 맡습니다. `gemini-4-hydrogen-xhigh`가 기본 Orca 구현 워커(Hydrogen 구현 → Neon 이종 모델 리뷰)를, `gemini-4-hydrogen-high`가 병렬 `team-survey` 코드 탐색과 다중 영역 분할 마일스톤의 문서·운영 단계 영역 리뷰를 맡습니다.
- **병렬 Orca 하위 워크트리 · `## Not checked` 게이트 · 백지(Fresh-eyes) 2라운드:** 기능 설계가 겹치지 않는 파일 범위를 병렬 구현 단위(`U1..Uk`, 동시에 최대 4개 하위 워크트리, `git add -N` + `git diff --binary` + `git apply --check`로 상위 워크트리에 미커밋 통합)로 나누고, 마일스톤 실행은 얇은 공통 계약 슬라이스를 먼저 커밋한 뒤 독립 슬라이스를 동시에 최대 5개까지 병렬로 만듭니다. 병렬 유닛 통합 및 2개 이상 슬라이스를 마친 부분(또는 전체) 마일스톤 실행은 전체 테스트와 병렬로 통합 diff 재검토를 실행하며(30파일 또는 1,500 diff줄 초과 시 영역 분할, 45/60 tool-call 상한), 전체 테스트 실패 후 수정 라운드가 돌면 수정 직후 통합 diff 재검토를 1회 수행한 뒤 실패·영향 테스트를 재실행합니다(전체 테스트가 통과한 단일 유닛 기능은 추가 라운드 0회). `## Not checked`에 미확인 코드가 남아 있으면 검증·해소 전까지 승인하지 않고, 대규모 1라운드 수정(≥100 diff줄, ≥3파일, 또는 미확인 코드 존재)은 2라운드를 백지 컨텍스트 전체 diff 스윕으로 자동 전환합니다.
- **정확한 모델 지정 읽기 전용 서브프로세스(`run-agent.sh`):** Orca 상위 훅을 제거한 헤드리스 `agy --agent <team-reviewer|team-survey> --model <gemini-4-neon-*|gemini-4-hydrogen-*>`를 호출해 `invoke_subagent` 내부 모델 티어 매핑을 우회하면서 읽기 전용 도구 목록을 강제합니다.

## 설계 품질 기준

설계 단계는 네 가지 규칙을 지키고, 적대 검토가 각각을 확인합니다: **재작성 전에 재사용**(기존 자산 인벤토리
먼저), **오늘 날짜 기준 최신**(설계가 새로 고르는 것은 기억이 아니라 웹과 공식 문서에서 찾아봄 — 모델의 기억에는 빈틈이 있음; 플랫폼의 현재 권장 방식을 근거와 함께; 인증·큐·cron 은 손수 짜지 말고 플랫폼
기본 기능), **추측 대신 측정**(읽기 전용 DB·인프라 수치; 새 서비스는 정본의 설계 상한), **오버엔지니어링 금지**
(모든 구성요소를 실측 규모로 정당화, 일부러 안 만든 것을 문서에 명시).

## 안전장치

| 대상 | 방식 | 효과 |
|---|---|---|
| 리뷰어와 debate 반론자 | `team-reviewer` 서브에이전트: `Write`, `Edit`, `NotebookEdit` 금지 | 편집 도구가 없음. 저장소를 읽고 명령을 실행 (Bash는 sandbox가 아님 — 한계 참고) |
| 기획자 | agy 헤드리스 + `team-planner` 에이전트(도구는 파일 읽기와 웹 검색뿐; 없는 에이전트 이름은 기본 에이전트로 넘어가지 않고 오류) | 편집, 셸, MCP 도구 없음. 저장소 파일 목록은 파일로 받음 |
| 워커 | Orca 워커 지시서: 설계의 변경 범위, "커밋 금지", 질문은 Orca의 `ask`로 | 변경이 승인된 범위 안에, 커밋되지 않은 채로 리뷰를 기다림 |
| 승인 게이트 | 스킬 규칙 | 설계(그리고 기초 설계) 확정 후 드라이버는 턴을 끝내고 기다려야 함 |

실제 실행에서 나온 세부 사항:
- 설계 방법은 "뼈대를 먼저 쓰고 채워라"라고 하고 조사를 10분으로 제한합니다 — 높은 effort의 Opus는
  그러지 않으면 한 글자 쓰기 전에 20분 넘게 탐색합니다.
- 테스트는 슬라이스마다 좁게(바꾼 곳이 건드리는 것만 한 번), 전체는 끝에 한 번 돕니다. 실제 실행에서 슬라이스마다
  전체 테스트와 "3회 연속" 확인이 이정표 시간의 큰 몫을 썼습니다.
- 리뷰어는 Claude가 돌리는 테스트를 다시 돌리지 않습니다. 실제 실행에서 코드 리뷰는 모두 테스트를 돌렸는데, 대부분
  Claude가 막 돌린 것이었고(한 번에 1분 안팎), 한 번은 단위 테스트 전체를 18분 동안 돌렸습니다. 한 가지를 확인할 때는 여전히 돌립니다. 예: 변경을
  되돌린 사본에서 그 테스트가 실패하는지.
- 슬라이스 리뷰는 슬라이스 하나를 설계와 대조하므로, 설계 자체나 슬라이스 사이의 실수는 모두 통과합니다. 실제
  실행에서 마일스톤 전체를 새로 본 리뷰가 그런 것 여럿(조건이 빠진 설계 규칙, 슬라이스가 뜻을 바꿨지만 아무도
  손대지 않은 함수, 슬라이스 경계를 이유로 넘긴 지적, 빠진 운영 단계)을 12분쯤에 찾았습니다. 전체 테스트는
  23~35분 걸리므로 둘을 함께 돌립니다.
- 워크트리가 이 작업이 합쳐질 브랜치(보통 최신 main)보다 뒤처져 있기만 하고 자기 것이 없으면, 조사 전에 그
  브랜치에서 새로 땁니다. 실제 실행에서 워크트리가 승인 뒤까지 main보다 93커밋 뒤처져 있어서, 리뷰어가 main에만
  있는 사실을 2라운드에서야 찾았고 그에 맞춰 다시 쓴 운영 단계는 검토를 받지 못했습니다.
- 리뷰어는 기본 `Plan` 에이전트가 아니라 커스텀 서브에이전트입니다. `Plan`은 한 번 실행하고 끝나서(agent ID
  없음) 2라운드 검토를 보낼 수 없고, `CLAUDE.md`도 읽지 않습니다.
- Orca는 `You have N orchestration message…` 알림을 드라이버 터미널에 사용자 입력처럼 넣습니다. 스킬은
  드라이버가 그래도 사용자의 언어로 답하게 합니다.

## 한계

- 제품 기획은 agy가 맡습니다. 기획은 Claude가 코드와 대조하는 초안이고, 기술 선택은 모두 Claude가
  합니다.
- 리뷰어와 반론자는 Claude 모델이고, 워커는 다른 에이전트를 지정하지 않으면 Claude Sonnet입니다. 코드
  리뷰는 항상 모델을 건너갑니다(Opus가 Sonnet이나 다른 에이전트의 코드를, Sonnet이 Claude가 직접 짠
  코드를 검토). `agy/`판은 Vertex AI 위에서 `run-agent.sh`로 Gemini 4 Neon(지휘자, Hard/Risk·에스컬레이션
  워커, 일반 `high` 리뷰 및 위험·출시 보안 전담 `xhigh` 리뷰)과 Gemini 4 Hydrogen(기본 `xhigh` 구현
  워커, 병렬 `team-survey` 탐색기, 다중 분할 마일스톤 문서 영역 리뷰)을 나눠 써 기본 코드의 이종 모델
  교차 검증을 유지합니다.
- 긴 실행은 컨텍스트가 압축됩니다. Claude Code는 스킬의 앞 약 5,000토큰만 다시 붙입니다. 스킬이 압축 뒤에
  자신을 다시 읽으라고 지시하지만(agy는 description으로), 게이트처럼 모델이 지켜야 하는 규칙입니다.
- Claude가 아닌 구현 에이전트는 아직 마일스톤 전체를 돌려 보지 않았습니다. 사람 없이 돌아가야 하므로, 확인
  창에서 멈추거나 실행 중에 로그인이 만료되는 에이전트는 사람이 처리해야 합니다.
- 리뷰어의 Bash는 sandbox가 아닙니다. "리뷰만, DB·외부 서비스에 쓰지 말 것"은 프롬프트 규칙입니다. 운영
  환경에 닿는 Claude Code 허용 규칙이 있는지 확인하세요.
- 승인 게이트는 모델이 지키는 규칙이지, 하드 블록이 아닙니다.
- 감독받는 워커는 Orca가 필요합니다. 없으면 `claude --model sonnet`에서 직접 구현합니다. 설계·리뷰·기초
  설계 모드는 어디서든 동작합니다.
- 여기 적힌 마일스톤 실행(마일스톤당 설계 하나, 독립 슬라이스는 하위 워크트리에서 병렬)은 아직 전체 실행
  전 — 첫 실행을 지켜보세요.
- 마일스톤 전체 검토는 적힌 그대로는 아직 돌려 보지 않았습니다. 완료 보고가 끝난 마일스톤에 손으로 한 번
  해 본 것이 전부입니다.
- 워커가 사람만 답할 수 있는 프롬프트(plan 모드 진입, 질문 카드)에서 멈출 수 있음. 스킬이 `worker-show`의
  `agentWait`로 감지해 답하지만 탭을 지켜보세요.
- Orca는 2026년 9월 말부터 에이전트를 띄우는 폴더를 미리 신뢰 처리합니다. 그 전 버전에서는 새 워크트리의
  Claude 워커가 폴더 신뢰 확인 창에서 종료됩니다.

## 구조

```
skills/
  team/SKILL.md          경로, 규칙, 기능 흐름, Orca 워커 명령, 템플릿 (Claude Code)
  team/foundation.md     기초 설계 / 마일스톤 실행 / 변경   (그 경로를 탈 때만 읽음)
  debate/SKILL.md        논의 루프 (Claude Code)
agents/
  team-reviewer.md       Claude Code용 읽기 전용·재개 가능한 리뷰어/반론자 서브에이전트
agy/
  skills/team/           Antigravity CLI (및 Orca IDE)용 /team 스킬, foundation.md, run-agent.sh
  skills/debate/         agy용 /debate 스킬
  skills/ponytail/       agy용 ponytail 스킬
  skills/ponytail-review/ agy용 ponytail-review 스킬
  agents/team-reviewer.md agy용 리뷰어/반론자 에이전트: 파일 읽기와 웹 검색만
  agents/team-survey.md   agy의 /team 병렬 코드 탐색 에이전트: 파일 읽기만
  agents/team-planner.md  Claude의 /team이 agy로 띄우는 제품 기획자: 파일 읽기와 웹 검색만
install.sh
CLAUDE.md                이 저장소 편집 규칙: 이식, 압축 뒤 남는 부분
```

## 라이선스

MIT
