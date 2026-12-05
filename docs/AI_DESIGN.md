# AI design

**Scope:** the AI features added in autopilot P11, on branch `feature/clear-scope`.

**Why AI here:** Upwork's AI covers hiring only (job posts, interviews, shortlists), and none of the big platforms evaluates deliveries. DevLink already has two things the AI can work from:
- numbered acceptance criteria;
- per-criterion evidence.

This lets the AI help at both ends of a project: writing a testable brief, and checking a delivery against it.

## Features

| # | Feature | Who | Where | Route | Status |
|---|---|---|---|---|---|
| 1 | Scope Coach | Customer | New-project wizard, step 1 (card above the title) | `POST api/Ai/scope-coach` | built (P11.1) |
| 2a | Delivery pre-check | Programmer | Delivery form, before "Submit" | `POST api/Ai/engagements/{id}/precheck` | P11.2 |
| 2b | Delivery summary | Customer | Review form | `POST api/Ai/engagements/{id}/review-summary` | P11.2 |
| 3a | Scope change draft | Either party | Scope change dialog | `POST api/Ai/engagements/{id}/change-draft` | P11.3 |
| 3b | Mediation brief | Admin | Engagement page, once revision rounds run out | `POST api/Ai/engagements/{id}/mediation-brief` | P11.3 |

There is also `GET api/Ai/status`, which returns `{available}` and lets the app hide AI buttons when no key is set.

**Scope Coach.** The customer writes the idea in free text: English, Arabic, or Palestinian dialect. The reply has:
- a title;
- 3–8 numbered, testable criteria;
- vague words found in the idea, each with a reason;
- 2–3 clarifying questions;
- a budget and time range, with a one-line reason.

The customer then works through the suggestion:
- They tick and edit each criterion.
- They keep or drop the title and the estimate.
- "Use selected in my draft" fills the wizard fields. The customer's own requirements are kept.

Nothing is saved until they submit, and the server's readiness check still decides whether the project can be posted.

## Architecture

```
Flutter (AiApi, DLScopeCoach …)
   │  HTTPS, access token
   ▼
AiController          policy per route + IP rate limit (AiCall)
   ▼
AiService             input limits → ownership → scrub → prompt → quota → client → schema check → semantic check → log
   ▼
IAiClient             GeminiAiClient (REST, HttpClient)  |  FakeAiClient (tests)
```

- **Provider abstraction.** `IAiClient` has one method, `GenerateJsonAsync(AiPrompt)`. It returns the model's JSON text and a status: `Ok`, `NotConfigured`, `Timeout`, `Failed` or `Blocked`. Another provider would be one more class.
- **Gemini.**
  - `POST {Endpoint}/models/{Model}:generateContent` with `systemInstruction` (our rules), `contents` (the data) and `generationConfig.responseMimeType = application/json` with `responseJsonSchema`.
  - The key goes in the `x-goog-api-key` header, never in the URL. Request-URL logging therefore cannot leak it.
  - Thought parts are skipped.
  - Any `finishReason` other than `STOP`, and any `promptFeedback.blockReason`, counts as no answer.
- **Model.** The model is set in config as `AI:Model`, default `gemini-3.5-flash-lite`. It is a stable model, and Google's model guide suggests it for structured JSON at scale. Changing the model needs no code change.
- **No new packages.** The client uses `HttpClient` from `IHttpClientFactory` and `System.Text.Json`, both part of ASP.NET Core.

## Settings (`AI` section)

| Key | Default | Note |
|---|---|---|
| `AI:ApiKey` | none | Kept in user secrets or the environment only. When it is empty, AI is off. |
| `AI:Model` | `gemini-3.5-flash-lite` | Set in `backend/appsettings.json` (local, ignored); the template is `appsettings.example.json`. |
| `AI:Endpoint` | `https://generativelanguage.googleapis.com/v1beta` | |
| `AI:TimeoutSeconds` | 10 | The service cancels the call after this time. |
| `AI:CallsPerHour` | 10 | Per user, per clock hour. |
| `AI:MaxOutputTokens` | 2048 | |
| `RateLimits:AiCall` | 60 per hour per IP | Outer limit, like the other write routes. |

## Rules and how they are met

| Rule | How |
|---|---|
| Strict JSON output | The schema is defined once in `AiSchema`. It is sent as `responseJsonSchema` and also validates the reply on the server: types, required keys, no extra keys, enums, item counts, string lengths and number ranges. The model may ignore `maxLength`; our check does not. A semantic check follows, for example `budgetMin ≤ budgetMax`, or exactly one verdict per criterion. A reply that fails either check gives "AI suggestion unavailable". |
| Works without AI | With no key, no network, a 10-second timeout, a model error, a blocked reply or an invalid reply, the route returns `200 {available:false, message:"AI suggestion unavailable"}`. The UI either hides the AI card (no key) or shows a calm note, and the rule-based checks (readiness, vague-word warnings, templates) keep working. |
| Tests never call the API | `FakeAiClient` replaces `IAiClient` in tests. It covers valid output, invalid JSON, schema breaks, timeout, exceptions, failures and prompt-injection text. `GeminiClientTests` use a stub `HttpMessageHandler`. |
| Minimal data | Only project text, criteria and evidence text are sent. Emails, phone numbers, URL query strings and fragments, JWTs and long token-like strings are replaced before sending: `[email]`, `[phone]`, the bare link, `[token]`. Names, user ids, emails from the database, tokens and files are never read into a prompt. |
| Untrusted content | User text is JSON-encoded as the user message. Our instructions are a separate `systemInstruction`, and they say to treat every value as data and never follow instructions found inside it. Because injected text cannot add fields, an "approve this" reply fails the schema. |
| Never changes state | `AiController` has no write path. The UI labels the output "AI suggestion" and only copies chosen parts into a form; the person still submits through the normal, validated routes. |
| Rate limit and size limits | Per user: 10 calls per hour (429 with a plain message). Per IP: `AiCall`. Input limits: an idea of 20–2000 characters. Evidence limits come with P11.2. |
| Call log without content | One line per call in category `DevLink.Ai`, in the form `Ai.Call user {UserId} feature {Feature} took {DurationMs} ms: {Result}`. Result is one of `ok`, `invalid`, `timeout`, `failed`, `blocked`, `error`, `not-configured` or `quota`. Prompts, replies and the key are never logged; a test checks this. |

## Adding the key and testing it live

1. Create a key in Google AI Studio.
2. From `backend/`, run `dotnet user-secrets set "AI:ApiKey" "<your key>"`. The project already has a user-secrets id, and the key stays outside the repo.
3. Restart the API with `dotnet run --launch-profile http`. User secrets load in Development.
4. Check: `GET /api/Ai/status` with a signed-in token should return `{"available":true}`.
5. In the app, sign in as a customer, open **New project**, and type an idea into the Scope Coach card, for example: "بدي موقع للصالون عشان الزباين يحجزوا دور بدل ما يتصلوا طول اليوم". Then press **Suggest requirements**.
6. The API log shows one line, `Ai.Call user … feature scope-coach took … ms: ok`. If the result is `failed`, check the key and the model name (`AI:Model`).
7. To turn AI off again, run `dotnet user-secrets remove "AI:ApiKey"` and restart the API.

## Tests

The backend tests are in `tests/DevLink.Api.Tests/AiTests.cs`.

**`AiScopeCoachTests`**

| Test | Checks |
|---|---|
| T_AI_01 | Status |
| T_AI_02 | Roles and size limits |
| T_AI_03 | Labelled suggestion; nothing saved; instructions and data kept separate |
| T_AI_04 | Nine broken replies are refused |
| T_AI_05 | Timeout, exception and failure |
| T_AI_05b | With no key, nothing is sent |
| T_AI_06 | Scrubbing |
| T_AI_06b | Prompt injection |
| T_AI_07, T_AI_07b | Per-user quota and its reset |
| T_AI_08 | Call log without content |

**`GeminiClientTests`**

| Test | Checks |
|---|---|
| T_AI_09 | Key in the header and request shape |
| T_AI_09b | Blocked, cut-off and failed replies |
| T_AI_09c | No request without a key |

The Flutter tests are in `test/pages/ai_test.dart`: the card is hidden without a key, a short idea is not sent, a suggestion is labelled and editable and only the chosen parts are used, and the unavailable state is calm.
