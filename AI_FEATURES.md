# AI features in CaseWise

CaseWise has three AI-generated features. All three call the same local LLM endpoint
(an OpenAI-compatible `/v1/chat/completions` server — see `com.srmist.casewise/AI/AIConfig.swift`
for how the base URL and model name are resolved) through `AIChatClient`
(`com.srmist.casewise/AI/AIChatClient.swift`). Each feature has its own dedicated generator file
and its own system prompt — prompts are never shared between features, even though they follow
the same template (strict grounding in the given case text → JSON-only response, no prose, no
markdown fences → an explicit instruction not to invent facts/statutes/section numbers it isn't
sure of).

## 1. Case summaries (IRAC / ISAC)

- **Generator**: `com.srmist.casewise/AI/CaseSummaryGenerator.swift` — `AICaseSummaryGenerator`
- **System prompt**: same file, `static let systemPrompt` (around line 46)
- **What it does**: fills `issues`, `rule`, `statute`, `application`, `conclusion` from one
  case's own facts/issue/judgment/legal principle. Never persisted back into `Data/Cases.json` —
  it's shown as an alternative draft, not saved.
- **Wired into**: `CaseAnalysisView`'s "Generate with AI" button (`com.srmist.casewise/CaseLibrary/CaseAnalysisView.swift`).
  "Use verified summary" reverts to the statically-authored fields.

## 2. Practice questions per case

- **Generator**: `com.srmist.casewise/AI/CaseQuestionGenerator.swift` — `AICaseQuestionGenerator`
- **System prompt**: same file, `static let systemPrompt` (around line 36)
- **What it does**: writes MCQs (question, 4 options, correct index, explanation, hint, citation)
  grounded only in one case's own text.
- **Wired into**:
  - `GeneratedQuizStore` (`com.srmist.casewise/Quiz/GeneratedQuizStore.swift`) generates a case's
    quiz automatically the first time it's needed (opening a case study, the daily plan's quiz
    step, case detail) and persists it on-device — see "Persistence" below.
  - `CaseStudyView`'s "Generate more questions with AI" button appends more to that saved set.

## 3. IPC → BNS transition questions (Critical Thinking)

- **Generator**: `com.srmist.casewise/AI/StatuteComparisonQuestionGenerator.swift` — `AIStatuteComparisonQuestionGenerator`
- **System prompt**: same file, `static let systemPrompt` (around line 28)
- **What it does**: writes questions testing the 2023 recodification (IPC→BNS, CrPC→BNSS,
  Evidence Act→BSA), anchored on one case's own cited statute. Explicitly told to write about
  "what changed in substance" instead of guessing a corresponding section number it isn't sure of.
- **Wired into**: the "IPC → BNS" mode button in `CriticalThinkingQuizView 2.swift`, anchored on
  studied cases that cite a transition-era statute (`StatuteReference.era`,
  `com.srmist.casewise/CaseLibrary/LegalSubject.swift`), falling back to the whole catalogue
  before anything's been studied.

Each generator's `userPrompt(for:...)` function (defined right below its `systemPrompt` in the
same file) is what actually injects that case's facts/issue/judgment/statutes text — the system
prompt alone carries no case content.

## Structured output: why prompt wording alone wasn't enough

Early versions of these system prompts just said "respond with JSON only, no prose" in plain
English. Live testing against a 3B-parameter model (`GSMS-B/Indian-Legal-Llama-3.2-3B`, served via
vLLM) showed that instruction being ignored outright — asked for a case summary, the model
answered in its own plain-text bullet format (`"ISAC:\n- Issue: ...\n- Section: ..."`) instead,
every single time, with `finish_reason: stop` (not truncation — it just chose a different format).
Small models' learned response habits from fine-tuning routinely beat a system-prompt instruction
asking them to do something else; this isn't a wording problem, more emphatic phrasing doesn't
reliably fix it.

The actual fix, verified against the same live server: `response_format: {"type": "json_schema",
"json_schema": {...}}` in the request body. This is OpenAI's structured-outputs convention, which
vLLM (and most serving engines) implement as *constrained decoding* — the server restricts which
tokens the model is allowed to sample at each step, so it is structurally incapable of emitting
anything that doesn't match the schema. That's a hard constraint, not a request the model can
ignore.

- `AIJSONSchema` (`com.srmist.casewise/AI/AIChatClient.swift`) is a small Sendable enum describing
  just enough JSON Schema (`string`, `integer`, `array`, `object`) to express each generator's
  payload shape.
- `AIChatClient.completeStructured(system:user:schemaName:schema:)` is the protocol method that
  carries a schema through to the request. It has a default implementation that just falls back to
  plain `complete(system:user:)`, so existing fakes in tests didn't need to change.
- `OpenAICompatibleChatClient` is the only conformer that actually uses the schema — it builds
  `response_format` and sends it alongside the usual messages.
- Each generator defines its own schema (`AICaseSummaryGenerator.outputSchema`,
  `AICaseQuestionGenerator.outputSchema(count:)`, reused by `AIStatuteComparisonQuestionGenerator`)
  mirroring its private `GeneratedXPayload` decode target field-for-field.
- Verified against the live server both via raw `curl`/Swift scripts outside the app and via
  `AIChatClientTests.structuredRequestIncludesSchema()` inside it — the server now reliably returns
  valid, correctly-shaped JSON instead of its own free-text format.

This only forces the *shape* to be right. It does not make the *content* more accurate — see
"Grounding / validation limits" below, which still applies in full.

## Persistence (quizzes only)

Unlike the other two features, generated quizzes are saved on-device by `GeneratedQuizStore`
(same file-backed pattern as `SyllabusStore`/`VaultStore`, written to
`Application Support/GeneratedQuizzes/quizzes.json`). A case's quiz is generated once; retaking it
re-answers the same saved questions rather than calling the model again. **There is no bundled
fallback** — `Data/Quizzes.json` was removed; if generation fails, that case simply has no quiz
yet. Case summaries and IPC→BNS questions are not persisted — they're regenerated each time the
corresponding button is tapped.

## Grounding / validation limits

Every generator's output goes through `CaseRepository.validate(_:caseIDs:)`
(`services/Caserepository.swift`) before reaching the student: it rejects a dangling case
reference, an out-of-range answer index, or blank hint/citation text. **It does not check that the
generated content is actually legally correct** — it only checks that the shape isn't
blank/malformed. Confirmed in testing: a live run against a 3B-parameter model
(`GSMS-B/Indian-Legal-Llama-3.2-3B`) produced a factually wrong description of IPC section 300
(described it as a sentencing provision and conflated it with a BNS citation) that still passed
validation, since nothing here checks generated legal content against the source judgment for
accuracy. Treat generated content as a draft that needs a human check, not a verified answer.

## Testing these features locally

1. Have a local OpenAI-compatible server running (see `CLAUDE.md`'s "Local AI dev endpoint"
   section for the resolution order — defaults to `http://localhost:8000/v1`, overridable via a
   gitignored `Config.local.json`).
2. Unit tests (`CaseWiseTests/CaseSummaryGeneratorTests.swift`,
   `CaseQuestionGeneratorTests.swift`, `StatuteComparisonQuestionGeneratorTests.swift`,
   `AIChatClientTests.swift`) use a fake `AIChatClient` and need no server.
3. To see real model output: build and run the app with a server reachable, then either tap the
   buttons above by hand, or run `CaseWiseUITests` — several (e.g.
   `testTodaysPlanMarksProgressRegardlessOfQuizAvailability`,
   `testLeavingAQuizMidwayAsksForConfirmation`) exercise real generation as a side effect and are
   written to pass whether or not the server answers in time.
