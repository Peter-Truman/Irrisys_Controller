# RESUME HERE — Irrisys Firmware Refactor

> **Update 2026-12-17: the new hardware has arrived.** One Rev 3 main board and one
> Rev 3 display board are flashed with PG-Ver_B-1.1.3 and verified, but not yet
> powered up or tested. This is the intended release version if testing passes.
> **Start with the release candidate checklist in
> [../OPEN_ITEMS.md](../OPEN_ITEMS.md)**, then section B below. The notes that
> follow were written on 2026-09-14, before the boards arrived.

**Suspended:** 2026-09-14 — **project closed pending new hardware.**
**Branch:** `refactor/control-core` — pushed, working tree clean, local == remote
**Hard restore point:** tag `pre-refactor-restore` (pushed to GitHub)

Previous suspension was 2026-07-14 at `f0afe02`; the sections below marked *(from
2026-07-14)* are carried forward unchanged and some have been overtaken — read the
staleness warnings before acting on them.

---

## ⏭️ PICK UP HERE

**The project is blocked on hardware, not on software.** Two lists follow: what
can be finished at the desk while the boards are on order, and what has to wait
for one.

### A. Desk work — needs no hardware

Ordered so each is a self-contained session, cheapest and highest-value first.
Full reasoning for every item is in **CLAUDE.md → Engineering Standards** and the
*Reliability hardening* list in [../OPEN_ITEMS.md](../OPEN_ITEMS.md).

1. **Clear the 24 compiler warnings, then add `-Werror` to the build scripts.**
   11 implicit narrowing conversions, 7 unused variables, 3 NUL-byte literals,
   3 misc. The flags (`-Wall -Wextra -Wconversion -Wshadow -Wundef`) went in on
   2026-09-14; `-Werror` cannot follow until the 24 are gone, so **P7 is intent
   rather than a gate until this is done.** The 7 unused variables also give back
   program space, which matters at 93.8%.

2. **Fix the 3 literal NUL bytes in `menu.c`** (lines 1107, 1187, 1251 — `'\0'`
   was meant). Git and grep classify the file as **binary** today, so every
   search across this repository silently skips its largest source file and its
   diffs are unreadable. Half an hour, and it makes every later session easier.

3. **Persist the reset cause.** `RCON` is captured at boot and decoded to the
   debug UART — into a connector that, on a sealed unit, nobody ever opens.
   Written to the fault log instead, it turns "the customer says it sometimes
   restarts" into a brown-out tally with dates. Cheapest real reliability win
   available.

4. **Run `cppcheck --enable=all --addon=misra` and triage it.** Never been run.
   Every finding fixed or recorded with a reason.

5. **Tag this release and archive its artefacts.** The only tag in the repo is
   `pre-refactor-restore`. Tag, archive `.hex` + `.map` + build log, and record
   **peak stack depth** from the map — 31 hardware levels, `STVREN` turns an
   overflow into a reset, so the trend is the early warning. (Already flagged
   under Housekeeping as "check peak stack before release".)

6. **Apply the warning flags and P1-P17 to the display board.**
   `display/build.bat` still carries none.

7. **`control.c` extraction — ARCHITECTURE_MAP step 6.** Still the original goal,
   and now also the thing that unblocks **host-side unit tests**: a module with no
   register access is a module a PC can run, which is the only way to prove **R1**
   across all 6 sensor types and both directions without a board and a pump. It
   also carries the **C7 live safety bug** (a setpoint of exactly 0 silently
   disables monitoring for that direction).

Deferred deliberately — flash-hungry and lowest value for this product: the
IEC 60730 Class B **flash CRC**, **RAM test** and **CPU-register test**. Reasoning
and ranking in CLAUDE.md; do not start these before items 1-7.

### B. Needs hardware — resume when the new boards arrive

**Continue [TEST_PLAN.md](TEST_PLAN.md) at §6 (Timing).** Sections 1-5 PASS.

**§6.2 is the key test:** set runtime 00:05:00, start RUN, then *continuously spin
the encoder and navigate menus* while it counts down. It must **not lose time**.
That single test validates the whole tick-counter + interrupt-priority effort
(previously a long loop pass silently dropped whole seconds → bypass timers ran
slow → trips fired late).

Then **§7 (bypass → relay trip)** and **§9 (shortest-timer-wins)** — these are the
actual pump protection and are **still completely unverified**.

> The chip was last flashed from `f0afe02` (2026-07-14), which includes the boot
> EEPROM config dump on the debug UART, RB6 @ 9600. **Reflash before testing** —
> HEAD has moved a long way since, through Rev 74-93 and the tick_1hz extraction.

---

## Session close, 2026-09-14

Documentation and build-tooling only — **no firmware change, no version bump.**

- **Coding Rules P1-P10** added to CLAUDE.md: NASA/JPL *Power of Ten* adapted to
  this target. Two rules changed on their merits (runtime assertions in every
  function do not fit at 93.8% flash, and halting is the wrong failure mode for a
  device whose job is to keep watching a pump; the length and nesting limits apply
  to new code rather than as a retrofit). Three added that bare metal needs and
  the original list omits: no recursion, no dynamic allocation, and atomic access
  to ISR-shared data.
- **Engineering Standards P11-P17** added, measuring the product against
  **IEC 60730-1 Annex H Class B**, MISRA C:2012, NAMUR NE43 and the AS/NZS EMC
  standards, with a measure-by-measure status table.
- **Build scripts** gained `-Wall -Wextra -Wconversion -Wshadow -Wundef`.
- **The documented build command was broken** — it still listed `src\pca9535.c`,
  removed with the PCA9535 in Rev 74, so it failed outright. Fixed.
- **Build size figure was stale.** Real figure is **93.8% program / 70.8% data**,
  not Rev 63's 89.9%. The next feature of any size needs something removed first.

What the review did *not* find is worth recording too: the watchdog is
hardware-enabled rather than `SWON` so no code path can disable it, `STVREN` and
BOR are on, every I2C wait is timeout-bounded, every ISR-shared variable is
`volatile` with GIE guards on the multi-byte reads, and compile-time size
assertions are already in use. Most of what a review like this normally finds was
already done.

---

## State of play  *(from 2026-07-14)*

### Test plan progress (on Rev 1 hardware)
| § | Status |
|---|---|
| 1. Boot & Watchdog | ✅ PASS (boot trimmed 8.3s → 3.3s) |
| 2. Display | ✅ PASS (found + fixed a real bug) |
| 3. Encoder & Button | ✅ PASS |
| 4. Menus & Editing | ✅ PASS (found + fixed C8) |
| 5. Config Persistence | ✅ PASS (C3 fix holding) |
| **6. Timing** | ⬅️ **NEXT** |
| 7-12 | pending (7 and 9 are the product) |

### Refactor progress
- **Done:** Steps 1-5 — dead code removed, persistence hardened (C3/C5), i2c timeout (C4),
  RTC tick counter (C1), IPEN interrupt priorities (R4), atomic encoder read (C6),
  watchdog ON @ 2.05s (R5) + WatchDog reset safe-state, non-blocking buzzer (R3).
- **NOT done:** **Step 6 — `control.c` extraction** (the original goal), including
  **C7 fix** (zero setpoint silently disables monitoring — live safety bug) and
  explicit **R1** (first-timer-to-zero wins).
- **Reverted:** 5b LCD interrupt-driven TX (broke the display). Needs a careful redo.

---

## Bugs found by testing (both fixed)  *(from 2026-07-14)*
1. **Display self-heal** (`f692b60`) — the display link is one-way with no ACK, and the
   change-detection cache suppressed a missed frame **forever**. Main screen never
   appeared after boot. Fixed with a periodic full-screen re-assert. *This would have
   bitten in the field on line noise, not just at boot.*
2. **C8** (`44fdb47`) — UTILITY menu edit indices off-by-one; editing Pwr Detect visibly
   corrupted the Menu T/O row above it. Display-only (saved values were always correct).

---

## Open items (do not lose these)  *(from 2026-07-14)*

### Firmware
- **C7 — live safety bug.** A setpoint of exactly **0** silently disables monitoring for
  that direction (magic-zero guard in `main.c`). Fix during the control.c extraction.
- **Per-block EEPROM checksums — recommended.** *(now **P13**; also in OPEN_ITEMS under Reliability hardening)* A power cut *during* the ~512ms config
  write still wipes the ENTIRE config to factory defaults. Per-block checksums (8 spare
  bytes; ~510 free) would contain the damage to one input instead of everything.
  Losing a commissioned pump's whole config to a power blip is a real field risk.
- **Redo the LCD de-block (R3)** — 5b was reverted. The self-heal refresh now in place
  makes a retry safer.
- `DEBUG_EEPROM_DUMP` is currently **1** — set to 0 for production (costs ~1.3s of boot).

### Hardware / next prototype — see [DEVELOPMENT_PATH.md](DEVELOPMENT_PATH.md)

> **Stale — overtaken by events.** This section still describes Ver_B_Rev_2 as
> 220R and "in design, NOT ordered". The burden went **100R → 220R → 180R** and
> Rev 2 firmware support landed in Ver 3 Rev 9 (2026-08-22); CLAUDE.md is the
> current record for the front end. Re-read it against the boards that actually
> arrive before acting on M1/M2/M3 below.
- **We develop on Ver_B_Rev_1 (100R burden). The current firmware scaling is CORRECT for
  Rev 1.** Rev 2 (220R) is still in design, NOT ordered.
- **M2 — biggest unknown:** is the **MAX22193 (U5)** on Rev 2 parallel or **SPI**? Decides
  whether Rev 2 digital inputs are an afternoon or a fortnight. **Answer before the Rev 2
  design freezes.**
- **M1** — 220R burden puts 20mA at 4.40V, above the 2.048V FVR → ADC saturates at ~9.3mA.
  Must move VREF to VDD and rescale. Safety-critical, Rev 2 only.
- **M3** — confirm RTC part actually fitted (BOM says DS3231MZ+ = matches driver; the July
  design review queries RV-8803).
- **Rev 2 BOM is stale** — still lists the removed U7 EEPROM and the 100R burden. Fix
  before sending to PCBCart.

### Spec gaps (S1-S8 in DEVELOPMENT_PATH.md)
Notion specifies things the firmware doesn't do — relay "Not Used" mode, Display Show/Hide,
`WAIT` pulse display, **bypass countdown on the input line** (recommended), stop timer,
stop-code re-arm semantics. Each needs a build-it-or-change-the-spec decision.

---

## Key reference docs
- [TEST_PLAN.md](TEST_PLAN.md) — the acceptance routine, with results so far
- [DEVELOPMENT_PATH.md](DEVELOPMENT_PATH.md) — Rev 1 vs Rev 2, migration checklist, spec gaps
- [ARCHITECTURE_MAP.md](ARCHITECTURE_MAP.md) — full codebase map + design requirements R1-R5
  and the ranked findings C1-C11
