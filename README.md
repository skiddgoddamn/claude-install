# ⚡ Claude Code — установка одной командой

Одна команда ставит и настраивает:
- **VS Code**, **Git**, **Node.js LTS**, **Python 3**
- **Claude Code** — терминал (CLI) + расширение VS Code
- расширения VS Code: **Python, Prettier, ESLint, GitLens**
- основные **плагины** Claude Code
- **правила для Claude** в `~/.claude/CLAUDE.md`: работа через субагентов, экономия токенов, проверка перед «готово» (если файл уже есть — правила дописываются в конец, твоё не трогается)
- **MCP**: Telegram, MAX, WhatsApp, VK и Playwright (браузер). Вход в мессенджеры — один раз, инструкция появится в конце установки
- папку `~/projects` для всех проектов (общий CLAUDE.md), внутри `my-first-project` (src, docs, git init)
- в конце — **проверка**: версии программ, PATH и расширения (`[OK]` / `[!!]`)

Запускать повторно безопасно: уже установленное пропускается.

## 🍎 Mac
Терминал (`Cmd+Пробел` → «Терминал»), вставь:
```bash
curl -fsSL https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.sh | bash
```
Спросит пароль от Mac — вводи, символы не видны, это нормально.

## 🪟 Windows
Пуск → **PowerShell**, вставь:
```powershell
irm https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.ps1 | iex
```
На «Разрешить изменения?» жми **Да**.

## Потом
VS Code откроется сам с папкой projects → значок Claude справа сверху → **Sign in**.

## Не сработало? Руками
- VS Code: https://code.visualstudio.com
- Node.js (кнопка LTS): https://nodejs.org
- Git: https://git-scm.com/downloads
- uv: https://docs.astral.sh/uv/
- Python: https://www.python.org/downloads
- Claude Code: в VS Code `Ctrl/Cmd+Shift+X` → «Claude Code» → Install
