# Ninga One-Paste PC1 Installer (Stages 1–6)

Zero-login, reversible PowerShell one-paste installer for PC1 that installs the complete **Ninja Full Autonomy Pack**:

- **Speed & Parallel RTX Engine**: 4 concurrent Ollama slots, Flash Attention, `q8_0` KV cache, 16K unified context, adaptive `/think` routing, cross-process inference gate
- **Green / Yellow / Red Tiered Autonomy**: Auto-runs safe sandbox/workspace tasks, auto-rolls back Yellow-Zone updates if `/health` fails within 60s, routes Red-Zone actions to 1-tap iPhone approvals
- **Zero-Dependency iPhone Web Push**: Lock-screen alerts for Red-Zone approvals, Canary rollbacks, Watchdog alerts, and scheduled Morning/Evening Briefs
- **Hybrid SQLite FTS5 + Vector RAG & Skill Distillation**: Persistent memory + automatic lesson extraction
- **Unified Parallel Goal Runner & Budgeted Watchdog**: Planner -> Builder -> Verifier with hard retry/time/token caps
- **SSD / RAM & Ollama Cache Manager**: Live drive, RAM, GPU VRAM telemetry + 1-tap VRAM unload in `/ninga` Controls

## Install on PC1 (One Paste in PowerShell)

```powershell
irm https://raw.githubusercontent.com/kernelbanush/ninga-installer/main/Install-Ninga.ps1 | iex
```

Automatically backs up your live PC1 files, verifies syntax (`node --check` + `python -m py_compile`), scans RAM and plugged-in SSD drives, restarts Ollama and MAGGOT Command Center, and verifies `/health` and `/ninga` return `200`.

## Move Ollama Model Cache to a Plugged-In SSD

Replace `D:\ollama-models` with any secondary SSD drive letter printed by the scanner:

```powershell
$env:NINGA_MODELS_DIR = "D:\ollama-models"; irm https://raw.githubusercontent.com/kernelbanush/ninga-installer/main/Install-Ninga.ps1 | iex
```

## Revert Everything Cleanly

```powershell
$env:NINGA_REVERT = "1"; irm https://raw.githubusercontent.com/kernelbanush/ninga-installer/main/Install-Ninga.ps1 | iex
```
