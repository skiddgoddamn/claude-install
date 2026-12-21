#!/usr/bin/env bash
# Установка и настройка всего за 1 команду (macOS):
#   curl -fsSL https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.sh | bash
set -u

say() { printf '\n\033[1;36m==> %s\033[0m\n' "$1"; }

[ "$(uname)" = "Darwin" ] || { echo "Этот скрипт для macOS. Для Windows: install.ps1"; exit 1; }

# 1. Homebrew (менеджер программ для Mac)
if ! command -v brew >/dev/null 2>&1; then
  say "Ставлю Homebrew (попросит пароль от Mac — это нормально, символы не видны)"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty
fi
for p in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$p" ] && eval "$("$p" shellenv)"; done
grep -q 'brew shellenv' ~/.zprofile 2>/dev/null || echo "eval \"\$($(command -v brew) shellenv)\"" >> ~/.zprofile

# 2. VS Code, Git, Node.js LTS, Python 3
say "Ставлю VS Code, Git, Node.js LTS и Python 3"
brew install git node@22 python@3.13
brew link --overwrite --force node@22 >/dev/null 2>&1 || true
brew list --cask visual-studio-code >/dev/null 2>&1 || [ -d "/Applications/Visual Studio Code.app" ] || brew install --cask visual-studio-code
CODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
[ -d "$CODE_BIN" ] && export PATH="$PATH:$CODE_BIN"
# команда `code` в терминале навсегда
grep -q 'Visual Studio Code.app' ~/.zprofile 2>/dev/null || echo "export PATH=\"\$PATH:$CODE_BIN\"" >> ~/.zprofile

# 3. Claude Code CLI + расширения VS Code
say "Ставлю Claude Code (терминал)"
npm install -g @anthropic-ai/claude-code || sudo npm install -g @anthropic-ai/claude-code

EXTS="anthropic.claude-code ms-python.python esbenp.prettier-vscode dbaeumer.vscode-eslint eamodio.gitlens"
say "Ставлю расширения VS Code: Claude Code, Python, Prettier, ESLint, GitLens"
for e in $EXTS; do code --install-extension "$e" --force || true; done

# 4. Плагины Claude Code
say "Ставлю плагины Claude Code"
for m in anthropics/claude-plugins-official \
         https://github.com/DietrichGebert/ponytail \
         https://github.com/pbakaus/impeccable \
         https://github.com/Leonxlnx/taste-skill; do
  claude plugin marketplace add "$m" || true
done
for p in superpowers@claude-plugins-official frontend-design@claude-plugins-official \
         context7@claude-plugins-official commit-commands@claude-plugins-official \
         github@claude-plugins-official ponytail@ponytail impeccable@impeccable taste-skill@taste-skill; do
  claude plugin install "$p" || true
done

# 5. Базовая структура проекта
PROJ="$HOME/claude-projects/my-first-project"
say "Создаю проект: $PROJ"
if [ ! -d "$PROJ" ]; then
  mkdir -p "$PROJ/src" "$PROJ/docs"
  printf '# My first project\n\nОткрой папку в VS Code и напиши Claude, что хочешь сделать.\n' > "$PROJ/README.md"
  printf '# Проект\n\n- Код в src/, заметки в docs/.\n- Отвечай по-русски, объясняй просто.\n' > "$PROJ/CLAUDE.md"
  printf 'node_modules/\n.venv/\n__pycache__/\n.env\n.DS_Store\n' > "$PROJ/.gitignore"
  git -C "$PROJ" init -q 2>/dev/null || true
else
  echo "Папка уже есть — не трогаю."
fi

# 6. Проверка версий и PATH
say "Проверка"
OK=1
check() { # имя команда
  if command -v "$2" >/dev/null 2>&1; then
    printf '  \033[32m[OK]\033[0m %-12s %-22s %s\n' "$1" "$("$2" --version 2>/dev/null | head -1)" "$(command -v "$2")"
  else
    printf '  \033[31m[!!]\033[0m %-12s не найден в PATH\n' "$1"; OK=0
  fi
}
check "VS Code" code; check "Git" git; check "Node.js" node; check "npm" npm
check "Python" python3; check "Claude Code" claude
INSTALLED="$(code --list-extensions 2>/dev/null)"
for e in $EXTS; do
  if printf '%s\n' "$INSTALLED" | grep -qix "$e"; then printf '  \033[32m[OK]\033[0m расширение %s\n' "$e"
  else printf '  \033[31m[!!]\033[0m расширение %s не установлено\n' "$e"; OK=0; fi
done

if [ "$OK" = 1 ]; then say "Готово! VS Code откроется с проектом — нажми значок Claude справа сверху и Sign in."
else say "Почти готово. Что-то с [!!] — закрой Терминал, открой заново и запусти команду ещё раз."; fi
code "$PROJ" 2>/dev/null || open -a "Visual Studio Code" "$PROJ" 2>/dev/null || true
