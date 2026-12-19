# Sprint 002 - Implement global setup mode

Roadmap: [ROADMAP_2026_12.md](ROADMAP_2026_12.md)
Sprint goal: Implement global setup mode so the Baba prompt system loads in every session via global opencode.jsonc and kilo.json, alongside the existing per-project sync.ps1 deployment.
Target date: 2026-12-17 (1 week from 2026-12-17).
Selection: ICE priority order GLB-03 -> GLB-04 -> GLB-02 -> GLB-05 -> GLB-01. All items sized S or smaller; no split required.

## Selected items (from Backlog, in pull order)

- GLB-03 -- Global kilo.json with Baba system instructions [M1-global] [S]
- GLB-04 -- AGENTS.md updated with both deployment modes [M2-docs] [S]
- GLB-02 -- Global opencode.jsonc with Baba system instructions [M1-global] [S]
- GLB-05 -- Verify sync.ps1 -All regression [M3-regression] [XS]
- GLB-01 -- Add -Global switch to sync.ps1 [M1-global] [M]

Deferred to next sprint: none.

## Board

- To do: GLB-03, GLB-04, GLB-02, GLB-05, GLB-01
- In progress: none
- Done: none

## Completion criteria

- GLB-03: `%USERPROFILE%\.kilo\kilo.json` exists and loads AGENTS.md + prompt-system/00-system.md + core tier at Kilo startup
- GLB-04: AGENTS.md describes both per-project sync and global setup deployment paths side by side
- GLB-02: `%USERPROFILE%\.opencode\opencode.jsonc` exists and loads AGENTS.md + prompt-system/00-system.md + core tier at opencode startup
- GLB-05: sync.ps1 -All runs cleanly on all 15 targets in targets.json
- GLB-01: `.\sync.ps1 -Global` writes both global config files with correct content

## Stories (parent item tagged, MVP tagged)

- ST-01 [P1] As a user, I want opencode to load the Baba system globally so I don't need per-project sync just to use the system. Given `%USERPROFILE%\.opencode\opencode.jsonc` with Baba instructions, When I start opencode in any directory, Then AGENTS.md + prompt-system core tier load automatically. (parent GLB-02, MVP)
- ST-02 [P1] As a user, I want kilo to load the Baba system globally so I don't need per-project sync just to use the system. Given `%USERPROFILE%\.kilo\kilo.json` with Baba instructions, When I start kilo in any directory, Then AGENTS.md + prompt-system core tier load automatically. (parent GLB-03, MVP)
- ST-03 [P2] As a user, I want AGENTS.md to explain both deployment modes so I can choose per-project sync or global setup. Given AGENTS.md with a deployment section, When I read it, Then I understand when to use sync.ps1 vs. global config. (parent GLB-04, core)
- ST-04 [P2] As a maintainer, I want sync.ps1 -Global to write the global config files so I can set up global mode with one command. Given `.\sync.ps1 -Global`, When I run it, Then `%USERPROFILE%\.opencode\opencode.jsonc` and `%USERPROFILE%\.kilo\kilo.json` are written with Baba system instructions. (parent GLB-01, supporting)
- ST-05 [P3] As a maintainer, I want sync.ps1 -All to still work after adding -Global so per-project deployment doesn't regress. Given `.\sync.ps1 -All`, When I run it, Then all 15 targets in targets.json are synced without error. (parent GLB-05, supporting)

## ICE (I*C*E, Ease from size band: XS 8-10, S 6-8, M 4-6, L 1-4)

- GLB-03: 9*9*8 = 648 (S, Ease 8)
- GLB-04: 8*9*9 = 648 (S, Ease 9)
- GLB-02: 9*9*7 = 567 (S, Ease 7)
- GLB-05: 5*8*9 = 360 (XS, Ease 9)
- GLB-01: 8*9*4 = 288 (M, Ease 4)

Pull order by ICE: GLB-03 (648), GLB-04 (648), GLB-02 (567), GLB-05 (360), GLB-01 (288).
Task card: highest-ICE sprint story GLB-03 / ST-02.
