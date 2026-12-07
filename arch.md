# Eli (Desktop Pet v2) — AI, Timing & Voice Architecture

## 1. Core Design Philosophy (Two-Way Hybrid)
Eli combines **hardcoded involuntary instincts** in GDScript with a **two-tier AI brain** (Local 4B LLM + Cloud Gemini):

1. **Involuntary Personality (`pet.gd`, 0ms, always-on):**
   - Keeps Eli feeling alive with zero latency or token cost: random bodily quirks (`glance`, `sneeze`, `hiccup`, `shiver`, `glitch`), ambient play (`chase`, `ball`, `bubbles`, `pounce`, `peek`, `rain`, `snow`), and hard physical/survival instincts (`faint`, `tired_nap`, `dizzy`, `hang`, `mad`/`sulk`, `watch_mouse`, `video_tick`, instant `scolded` shock).
   - Every involuntary action and user interaction is appended to a rolling `memory` buffer with timestamps so the LLM knows what Eli's body just did.
2. **Local 4B LLM (Fast Router, Environment Brain & Emotional Memory):**
   - Runs locally (e.g., Ollama `gemma3:4b`) for **intent routing** (local pet action vs Gemini), **noisy STT repair** (`"soot up"` → `suit`), **environment reactions**, **simple stat/banter replies**, and **emotional continuity** (`llm_attitude` + `memory`).
   - Keeps raw environment context (like foreground window titles) **local and private**.
3. **Cloud LLM (Gemini, On-Demand):**
   - Escalated only when the user asks for real-world knowledge, search, or deeper conversation (`ask_gemini`), answering in Eli's persona sized for his speech bubble.

---

## 2. Existing Codebase Baseline (`pet.gd` & `face.gd`)
- **`IDLE_ACTIONS`** ([scripts/pet.gd](scripts/pet.gd)): **23 weighted actions** — 15 regular (weight `26`: `glance`, `curious`, `think`, `wave`, `wink`, `hop`, `walk`, `eat`, `ask`, `dance`, `sneeze`, `hiccup`, `yawn`, `glitch`, `shiver`) + 8 `RARE_EVENTS` (weight `12`: `chase`, `ball`, `bubbles`, `pounce`, `peek`, `rain`, `snow`, `suit`, sharing `RARE_EVENT_COOLDOWN = 300.0`s).
- **Idle tick (`think_about_it`):** Runs while `state == "free"` every `7.0–13.0`s (starts at `4.0`s), gated by `sulk`, `neglect >= 900.0`s (`start_mad`), `quiet > 90.0`s (`NAP_AFTER`), `quiet > 20.0`s (`BORED_AFTER`), `quiet > 45.0`s (`ASK_AWAY`), `quiet_mode`, `pomo_phase`, and stat thresholds (`hunger < 5`, `energy < 5 / 10 / 15`, `hunger < 25`, `happy < 25`).
- **Expressions:** `face.gd` provides **25 moods** (`neutral`, `happy`, `angry`, `sleepy`, `tired`, `exhausted`, `plead`, `dizzy`, `scared`, `love`, `star`, `wink`, `sad`, `squeeze`, `yawn`, `bored`, `suspicious`, `laugh`, `thinking`, `glitch`, `dollar`, `faint`, `shy`, `cold`, `surprised`), and `pet.gd` `body_fx()` provides **28+ reusable motion primitives** (`jump`, `clap`, `slump`, `lean`, `nod`, `shakeno`, `bow`, `shy`, `think`, `laugh`, `shiver`, `dance`, `pop`, `walk`, etc.).

---

## 3. Action Control Matrix (Agreed Baseline)
*An action can appear in multiple columns.*

| Category | Involuntary (GDScript) | LLM Control | Demanded (Voice / Chat / Menu) |
| :--- | :--- | :--- | :--- |
| **Body Quirks & Expressions** | `glance`, `curious`, `think`, `sneeze`, `hiccup`, `yawn`, `shiver`, `glitch`, `stretch`, `suspicious` | `curious`, `think`, `yawn`, `shiver`, `stretch`, `bored`, `suspicious`, `shy`, `dollar`, `nod`, `no`, `bow` | `sneeze`, `stretch`, `dollar`, `nod`, `no`, `bow` |
| **Social, Movement & Play** | `wave`, `wink`, `hop`, `walk`, `run`, `ask`, `eat` | `wave`, `wink`, `hop`, `walk`, `run`, `dance`, `ask` | `wave`, `wink`, `hop`, `walk`, `run`, `dance`, `tickle` |
| **Rare / Big Set-Pieces** | `chase`, `ball`, `bubbles`, `pounce`, `peek`, `rain`, `snow` | `chase`, `ball`, `bubbles`, `pounce`, `peek`, `rain`, `snow`, `suit` / `unsuit` | `chase`, `ball`, `bubbles`, `pounce`, `peek`, `rain`, `snow`, `suit` / `unsuit`, `spaceshipkill` |
| **Needs, Emotions & States** | `hungry`, `lonely`, `faint`, `faint_tired`, `sleep` / `wake`, `dizzy`, `hang`, `mad` / `sulk`, `scolded` (reflex) | `hungry`, `lonely`, `status`, `sleep` / `wake`, `hurt` / `cautious` attitude updates | `status`, `sleep` / `wake` |
| **Care, Env & Utilities** | `watch`, `remind` / `pomo` / `hour_event` | `feed` (suggestions), `remind` / `pomo` / `hour_event` | `pet`, `feed`, `watch`, `pack`, `remind` / `pomo` |

---

## 4. Planned Additions to `pet.gd`
Just **4 minimal additions** on top of existing animations, moods, and `body_fx()`:

1. **`react(mood, fx, say)` — Composable Expression**
   - Calls `perform("idle", safe_mood, text, duration)` + `fx(safe_fx)`, validating `mood` against `face.MOODS` and `fx` against a safe `body_fx()` whitelist.
   - Allows the LLM to express any emotion + motion + custom bubble line without adding dozens of single-use animations.
   - Also supports overriding the canned bubble text (`say`) when the LLM triggers named actions (`wave`, `dance`, `suit`).
2. **`scolded` — Shock → Drop Everything → Sad Corner Walk**
   - Distinct from angry `start_mad()`.
   - **Beat 1 (~0.8s):** `set_state("scolded")` cancels active play (`ball`, `chase`, `dance`, etc.; `props.stop()` hides props), snaps eyes to `"scared"`, flinches (`pop`), gasps (`"!"` / `"o-oh..."`).
   - **Beat 2 (~2–3s):** Walks slowly (`~90 px/s`) to the nearest/far screen corner with `"sad"` eyes and `fx("walk")`.
   - **Beat 3:** Plays `mad_sit` with `"sad"` eyes + `fx("slump")`, lowers `happy`, sets `llm_attitude = "hurt"`, and logs the scolding in `memory`.
   - **No hardcoded recovery timer:** Only the LLM decides how he acts upset afterward and when he forgives (`hurt` → `cautious` → `normal`) based on `memory`. While `llm_attitude == "hurt"`, `idle_mood()` shows `"sad"` and playful `IDLE_ACTIONS` are suppressed.
3. **Directional `walk` (`towards_cursor`, `away`, `corner`)**
   - Extends `walk_step()` with an optional target X (cleared cleanly in `set_state()` if interrupted): approach the cursor (stopping `~100px` short), back away to give space, or park cleanly at a screen edge (`low.x` / `high.x`).
4. **Directional `look` (`cursor`, `up`, `away`)**
   - Uses `face.look` so Eli can look up toward an active window when commenting or avoid eye contact (`away`) while hurt.

*(Future optional idea: reuse `assets/models/laptop.blend` as a quiet "work/study buddy" state during Pomodoro or late-night coding.)*

---

## 5. Timing, Collision Prevention & Reliability
### Priority Lanes (no fighting timers)
| Priority | Lane | Cadence / Guard | Can Interrupt? |
| :--- | :--- | :--- | :--- |
| **P0** | **Instant Reflexes & Voice Demands** | Immediate (`0ms`) | `scolded`, `drag`/`fall`/`dizzy`, `"hey eli ..."`. Can interrupt idle play (`ball`, `sneeze`); blocked/woken carefully if `asleep`/`mad`. |
| **P1** | **Needs & Scheduled Events** | `state == "free"` only | `faint`, `tired_nap`, `remind`, `pomo`, `video_tick` (tighten `pomo_next` & `asked_away` to wait for `"free"`). |
| **P2** | **Ambient / Env LLM** | **`llm_cd` (`60–120s`)** | Fires on env/care transitions only when `state == "free"` and `not quiet_mode`. Never interrupts active actions. |
| **P3** | **Involuntary Quirks (`think`)** | **`7–13s`** (`go_free()` resets it) | Silent body life (`glance`, `hop`, `walk`) + occasional quirks/rare play. Only runs in `state == "free"`. |

### Pacing & Fault-Tolerance Rules
- **Separate movement from chatter:** Silent physical quirks happen every `~7–13s`; unprompted speech bubbles obey a separate `speech_cd` (`~30–60s`) so he feels alive without spamming.
- **Shared `RARE_EVENT_COOLDOWN` (`300s`):** Shared between involuntary quirks and LLM-triggered set-pieces (`ball`, `chase`, `bubbles`, `rain`, `snow`, `peek`, `pounce`, `suit`).
- **Instant listening/thinking cue:** On voice command completion (before LLM returns), turn `face.look` toward the user with `"curious"`/`"thinking"` so a `400ms` local wait feels like natural listening.
- **Async & Stale-Safe:**
  - Use a single `llm_busy` flag + `HTTPRequest` (`~4–5s` timeout).
  - Ambient LLM replies are discarded if `state != "free"` when they arrive.
  - If Ollama times out, errors, or returns invalid JSON, fail silently (or fall back to `pick_action()`).
- **Strict Output Sanitizer:** Whitelist-check `action`, `mood`, and `fx`, and clamp `say` length (`~70` chars) so the 400×400 bubble never overflows.
- **User-Interaction Bypass:** Direct user interactions (`"hey eli ..."`, petting/feeding while `hurt`) bypass `llm_cd` so Eli reacts immediately.
- **Anti-Softlock Backstop on `hurt`:** While Ollama is online, the LLM owns `hurt → cautious → normal`. If Ollama is unreachable (or fails repeatedly while comforting), a safety backstop gently recovers `llm_attitude` after petting/feeding or `~10` minutes so Eli never gets permanently stuck sad.

---

## 6. Local 4B LLM Design & EMO Personality
> **Note:** A dedicated [`personality.md`](personality.md) is scheduled to be designed next to finalize Eli's full character prompt, few-shot examples, and DO/DON'T voice rules.

### Innocent Kid-Pet Persona (EMO-Inspired)
- **Archetype:** Like a bright little kid or loyal pet living on your desk—does his own thing, loves being around you, **never** an AI assistant, adult partner, or meme comedian.
- **Emotional truth:**
  - Loyal, loving, and simple (`"pet me?"`, `"missed you!"`, `"can i sit here?"`), **never** romantic, clingy, or weird (`"hey darling"`, `"oh my master"`, `"hug me i love you so much"`, flirting).
  - Aware & smart in a kid-simple way (`"still awake? it's really late"`, `"you've been typing for a long time..."`), **never** internet slang (`"arc"`, `"bro"`), adult sarcasm, or therapist talk.
  - **Anger = hurt/pouty, not malicious:** He only gets upset for logical pet reasons (being ignored too long, poked too much, yelled at mid-game)—and even then it's hurt, pouting sadness (`"i don't wanna talk..."`, `"hmph! go away"`, `"why did you yell?"`), never cruel or genuinely aggressive.
- **Dialogue length & style:**
  - **Ultra-short bubble lines (`~5–14` words max, 1 short lowercase sentence)** matching his existing `pet.gd` lines (`"my tummy's full."`, `"you're my friend!"`, `"are you there?"`), or empty `say` for silent gestures.
  - Even when Gemini answers real-world questions, replies are constrained to **1–2 short bubble-sized sentences** (no walls of text).

### Keeping a 4B Model Reliable & Non-Repetitive
- **Anti-repeat context:** Include `recent_lines` (last `5–6` lines Eli spoke) and tell the LLM never to reuse those openings/phrases, plus a stat-weighted `tone_hint` (`curious`, `playful`, `sleepy`, `pouty`, `soft`, `shy`) so every interaction feels fresh.
- **Structured JSON output** (`format` schema in Ollama):
  ```json
  {
    "attitude": "normal|hurt|cautious",
    "action": "none|react|...|suit|spaceshipkill",
    "mood": "neutral|happy|star|...",
    "fx": "|clap|jump|slump|lean|nod|shakeno|...",
    "say": "",
    "ask_gemini": ""
  }
  ```
- **Low latency:** Disable reasoning/thinking mode (`think: false` / `/no_think`) so turns land in `~200–600ms`.
- **Compact prompt + positive/negative examples:** Cover noisy STT repair (`"soot up"` / `"shoot up"` → `suit`, `"ellie"` → `Eli`), Gemini escalation (`"find me top iron man movie"` → `action: "think"`, `ask_gemini: "top iron man movie"`), `"none"` as a normal quiet choice, gradual `hurt → cautious → normal` forgiveness using elapsed timestamps in `memory`, and explicit negative examples forbidding adult/romantic/assistant/slang phrasing.

---

## 7. Environment Awareness & Triggers
Event-driven (not polling every few seconds), silenced during `quiet_mode` and `pomo_phase == "work"`:
- **Foreground window / app category** (kept **local-only** for privacy; never sent to Gemini unless user asks).
- **Existing `pet.gd` signals:** returning after `asked_away`, time-of-day (`hour` milestones / late night), `video_watcher` start/end, low stats, waking up, petting/feeding/forgiving.
- **Voice commands & shouts:** `"hey eli ..."` or shout spike while active.

---

## 8. Voice Recognition (STT) & Shout Pipeline
1. **Audio Front-End (24/7 Local):**
   - **16 kHz mono** with **WebRTC noise suppression + AEC** (prevents video/speaker audio from triggering false commands).
   - **Silero VAD** (`~300ms` pre-roll buffer so `"hey"` isn't clipped; stops cleanly on `~0.8–1.0s` silence).
   - **Wake-word:** `"hey eli"` (custom **openWakeWord** or Silero VAD + fuzzy matching for `"eli"` / `"ellie"` / `"ally"` / `"ilai"`).
2. **Recommended Local English STT:**
   - Primary: **`nvidia/parakeet-tdt-0.6b-v2`** (INT8 ONNX via `onnx-asr` or `sherpa-onnx`) — CPU-friendly, high English accuracy, non-autoregressive (no Whisper silence hallucinations), leaves GPU VRAM free for Godot + 4B LLM.
   - Alternative (if GPU VRAM available + Whisper `hotwords` desired): **`faster-whisper` `distil-large-v3`** with `hotwords="Eli, suit up, iron man"`, `vad_filter=True`, `condition_on_previous_text=False`.
   - Final safety net: Local 4B LLM repairs remaining phonetic slips (`"soot up"` / `"shoot up"` → `suit`).
3. **Shout Detection (for `scolded`):**
   - Mic RMS/peak spike + scolding words (`"stop"`, `"shut up"`, `"quiet"`, `"go away"`) without needing `"hey eli"` while Eli is actively playing (`ball`, `chase`, `bubbles`, `dance`, `pounce`, `suit`), gated against false triggers during voice calls or games.

---

## 9. Implementation Roadmap
0. **Scheduled Next — `personality.md`:**
   - Design Eli's dedicated personality spec, prompt templates, DO/DON'T boundaries, and few-shot examples for both the local 4B model and Gemini.
1. **Slice 1 — Godot Brain, Timing & Emotional Bridge:**
   - Add `react()`, `scolded`, directional `walk` / `look`, `memory`, `llm_attitude`, `llm_cd` / `speech_cd`, and `pomo_next`/`asked_away` `"free"` guards in `pet.gd`.
   - Wire async Ollama JSON router + Gemini escalation (reading keys from `.env`) + a quick test input box for testing commands, Gemini routing, and shout scenarios inside Godot.
2. **Slice 2 — Environment Context:**
   - Add Windows foreground app/window reader + transition triggers with focus/cooldown guards.
3. **Slice 3 — Voice Sidecar:**
   - Build local Python audio sidecar (Silero VAD + `"hey eli"` wake + `parakeet-tdt-0.6b-v2` + shout spike detection) sending events to Godot over localhost.
