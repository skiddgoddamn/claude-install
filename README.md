# ⚡ Claude Code — установка одной командой

Одна команда ставит и настраивает:
- **VS Code**, **Git**, **Node.js LTS**, **Python 3**
- **Claude Code** — терминал (CLI) + расширение VS Code
- расширения VS Code: **Python, Prettier, ESLint, GitLens**
- основные **плагины** Claude Code
- папку проекта `~/claude-projects/my-first-project` (src, docs, README, CLAUDE.md, .gitignore, git init)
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
VS Code откроется сам с проектом → значок Claude справа сверху → **Sign in**.

## Не сработало? Руками
- VS Code: https://code.visualstudio.com
- Node.js (кнопка LTS): https://nodejs.org
- Git: https://git-scm.com/downloads
- Python: https://www.python.org/downloads
- Claude Code: в VS Code `Ctrl/Cmd+Shift+X` → «Claude Code» → Install
