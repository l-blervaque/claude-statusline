# claude-statusline

A custom [status line](https://docs.claude.com/en/docs/claude-code/statusline) for
[Claude Code](https://claude.com/claude-code) — model block (color-coded per model),
effort gauge, flat git segment, and a right-aligned context/clock block.

```
 󰭆  Opus 4.8 ▰▰▰▱▱ ▶   docs/usage-scenarios ?6        18%  󱞏 62%   09:46
└──── model block ────┘   └──── git (flat) ────┘      └ 5h ┘└─ctx─┘ └ clock ┘
```

## Features

- **Model block** — colored background, one color per model family (truecolor):
  - Haiku → `#F6E58D` (pale yellow)
  - Sonnet → `#F9CA24` (vivid yellow)
  - Opus → `#F0932B` (orange)
  - Fable / Mythos → `#EB4D4B` (coral)
  - `#C0392B` (dark red) reserved for a future model
- **Effort gauge** — battery-style `▰▱` (5 slots): low / medium / high / xhigh / max.
  Read from the stdin JSON (`.effort.level`), falling back to `effortLevel` in `settings.json`.
- **Git segment** — flat, colored text: git logo + branch, plus per-state counts
  (`+N` staged, `!N` modified, `?N` untracked, `⇡N`/`⇣N` ahead/behind), each color-coded.
- **5h usage quota** — `rate_limits.five_hour.used_percentage`, color-coded
  green → yellow (≥50%) → red (≥75%).
- **Context + clock** — right-aligned; context % turns green → yellow (≥50%) → red (≥75%);
  clock shows the transcript's last-activity time.
- **Adaptive right-alignment** — measures the live terminal width by walking the process
  tree to the controlling tty (Claude Code gives the script no tty on stdin and a stale
  `$COLUMNS`).

## Prerequisites

### 1. A Nerd Font

The status line uses glyphs from [Nerd Fonts](https://www.nerdfonts.com/) (powerline
separators, git/model/clock icons). Your terminal **must** be set to a patched Nerd Font
or the glyphs render as tofu (□).

Install via Homebrew (any patched font works — pick one you like):

```bash
brew install --cask font-jetbrains-mono-nerd-font
# or: font-hack-nerd-font, font-fira-code-nerd-font, font-meslo-lg-nerd-font, ...
```

Then set it as your terminal font (Ghostty / iTerm / Terminal / VS Code, etc.).

Glyphs used (codepoints): model `U+F0B46`, git logo `U+F113`, branch `U+E725`,
powerline cap `U+E0B0`, thin chevrons `U+E0B1`/`U+E0B3`, usage `U+F252`, context `U+F178F`, clock `U+F017`.

### 2. `jq`

JSON parsing of the status-line payload:

```bash
brew install jq
```

### 3. A truecolor terminal

The model block uses 24-bit color (`\033[48;2;R;G;Bm`). Modern terminals
(Ghostty, iTerm2, WezTerm, recent Terminal.app) support it — check with
`echo $COLORTERM` (should print `truecolor`).

## Install

```bash
# 1. copy the script
cp statusline.sh ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh

# 2. wire it into Claude Code settings
#    add this block to ~/.claude/settings.json
```

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash \"$HOME/.claude/statusline.sh\""
  }
}
```

The status line refreshes whenever something changes in the session (it does **not**
redraw on a bare terminal resize — type a character to force a refresh).

## Customizing

All tunables are at the top of `statusline.sh`:

- **Model colors** — the `case "$model_name"` block (truecolor `R;G;B`).
- **Git / context / clock colors** — `GIT_FG`, `MOD_FG`, `UNT_FG`, `STG_FG`, `AB_FG`, etc.
- **Icons** — the Nerd Font glyph definitions (`MDL`, `GIT`, `GBR`, `GAUGE`, `CLK`, `PL`, `THIN`),
  stored as hex-escaped UTF-8 so they survive copy/paste. To swap an icon, look up its
  codepoint at [nerdfonts.com/cheat-sheet](https://www.nerdfonts.com/cheat-sheet) and
  re-encode: `python3 -c "c=chr(0xXXXXX); print(' '.join(f'\\\\x{b:02x}' for b in c.encode()))"`
- **Right-edge margin** — `MARGIN` (default 3) if the trailing text is clipped or floats too far in.

## How the JSON is consumed

Fields read from the stdin payload (Claude Code statusLine protocol):

| Field | Use |
|---|---|
| `model.display_name` | Model name + color selection |
| `effort.level` | Effort gauge (fallback: `settings.json` → `effortLevel`) |
| `workspace.current_dir` / `cwd` | Directory for `git status` |
| `transcript_path` | mtime → last-activity clock |
| `context_window.used_percentage` | Context gauge + color thresholds |
| `rate_limits.five_hour.used_percentage` | 5h usage quota + color thresholds |
