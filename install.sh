#!/usr/bin/env bash
# Установка и настройка всего за 1 команду (macOS):
#   curl -fsSL https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.sh | bash
set -u
RAW="https://raw.githubusercontent.com/skiddgoddamn/claude-install/main"
TOTAL=9; N=0
C='\033[1;36m'; G='\033[32m'; Y='\033[33m'; R='\033[31m'; D='\033[2m'; M='\033[1;35m'; X='\033[0m'

step() { N=$((N+1)); printf "\n  ${C}━━━ [%s/%s] %s${X}\n      ${D}ℹ  %s${X}\n" "$N" "$TOTAL" "$1" "$2"; }
ok()   { printf "      ${G}✔  %s${X}\n" "$1"; }
warn() { printf "      ${Y}⚠  %s${X}\n" "$1"; }
mcp_add() { # имя, затем аргументы для claude mcp add
  local n="$1"; shift
  claude mcp remove "$n" -s user >/dev/null 2>&1
  if claude mcp add "$n" -s user "$@" >/dev/null 2>&1; then ok "MCP $n подключён"; else warn "MCP $n не подключился"; fi
}

[ "$(uname)" = "Darwin" ] || { echo "Этот скрипт для macOS. Для Windows: install.ps1"; exit 1; }

printf "\n  ${M}╔══════════════════════════════════════════════════════╗${X}\n"
printf   "  ${M}║        ⚡  CLAUDE CODE — установка за 1 команду        ║${X}\n"
printf   "  ${M}╚══════════════════════════════════════════════════════╝${X}\n"
printf   "  ${D}Займёт 5–15 минут. Можно пить чай — всё само.${X}\n"

# 1
step "Программы" "Homebrew — установщик программ; VS Code — редактор; Git — история изменений; Node.js и Python — на них работают Claude и MCP; uv — менеджер Python-пакетов; Chrome — для браузерного MCP."
if ! command -v brew >/dev/null 2>&1; then
  printf "      ${D}(попросит пароль от Mac — символы не видны, это нормально)${X}\n"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty
fi
for p in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$p" ] && eval "$("$p" shellenv)"; done
grep -q 'brew shellenv' ~/.zprofile 2>/dev/null || echo "eval \"\$($(command -v brew) shellenv)\"" >> ~/.zprofile
ok "Homebrew"
brew install -q git node@24 python@3.13 uv >/dev/null 2>&1
brew link --overwrite --force node@24 >/dev/null 2>&1 || true
ok "Git, Node.js LTS, Python 3, uv"
[ -d "/Applications/Visual Studio Code.app" ] || brew install -q --cask visual-studio-code >/dev/null 2>&1
ok "VS Code"
[ -d "/Applications/Google Chrome.app" ] || brew install -q --cask google-chrome >/dev/null 2>&1
ok "Google Chrome"
CODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
export PATH="$PATH:$CODE_BIN"
grep -q 'Visual Studio Code.app' ~/.zprofile 2>/dev/null || echo "export PATH=\"\$PATH:$CODE_BIN\"" >> ~/.zprofile

# 2
step "Claude Code (терминал)" "Сам ИИ-агент: пишет код, правит файлы, запускает команды. Команда в терминале: claude"
npm install -g @anthropic-ai/claude-code >/dev/null 2>&1 || sudo npm install -g @anthropic-ai/claude-code >/dev/null 2>&1
command -v claude >/dev/null 2>&1 && ok "claude установлен" || warn "claude не найден — перезапусти Терминал и запусти команду снова"

# 3
step "Расширения VS Code" "Делают редактор удобнее."
EXTS="anthropic.claude-code ms-python.python esbenp.prettier-vscode dbaeumer.vscode-eslint eamodio.gitlens"
ext_desc() { case "$1" in
  anthropic.claude-code) echo "Claude Code — чат с ИИ прямо в VS Code";;
  ms-python.python) echo "Python — подсветка и запуск Python";;
  esbenp.prettier-vscode) echo "Prettier — автоформатирование кода";;
  dbaeumer.vscode-eslint) echo "ESLint — ищет ошибки в JavaScript";;
  eamodio.gitlens) echo "GitLens — кто и когда менял строку";; esac; }
for e in $EXTS; do code --install-extension "$e" --force >/dev/null 2>&1; ok "$(ext_desc "$e")"; done

# 4
step "Плагины Claude Code" "Готовые навыки: суперсилы для планирования, дизайн, свежая документация библиотек (Context7), коммиты, GitHub."
for m in anthropics/claude-plugins-official https://github.com/DietrichGebert/ponytail \
         https://github.com/pbakaus/impeccable https://github.com/Leonxlnx/taste-skill; do
  claude plugin marketplace add "$m" >/dev/null 2>&1 || true
done
for p in superpowers@claude-plugins-official frontend-design@claude-plugins-official \
         context7@claude-plugins-official commit-commands@claude-plugins-official \
         github@claude-plugins-official ponytail@ponytail impeccable@impeccable taste-skill@taste-skill; do
  claude plugin install "$p" >/dev/null 2>&1; ok "$p"
done

# 5
step "Правила для Claude (CLAUDE.md)" "Общие инструкции: работать через субагентов, экономить токены, проверять перед «готово». Файл: ~/.claude/CLAUDE.md"
mkdir -p ~/.claude
TPL="$(curl -fsSL "$RAW/CLAUDE.md.template")"
if [ ! -f ~/.claude/CLAUDE.md ]; then printf '%s\n' "$TPL" > ~/.claude/CLAUDE.md; ok "CLAUDE.md создан"
elif ! grep -q 'claude-install:start' ~/.claude/CLAUDE.md; then printf '\n\n%s\n' "$TPL" >> ~/.claude/CLAUDE.md; ok "правила добавлены в конец твоего CLAUDE.md"
else ok "правила уже есть — не трогаю"; fi

# 6
MCP="$HOME/claude-mcp"; TG="$MCP/telegram-mcp"; MX="$MCP/max-mcp"; WA="$MCP/whatsapp-mcp"
step "MCP: Telegram, MAX, WhatsApp, VK" "MCP = «руки» Claude в мессенджерах: читать чаты, искать, отправлять сообщения. Код кладу в $MCP"
mkdir -p "$MCP"
for r in telegram-mcp max-mcp whatsapp-mcp; do
  if [ -d "$MCP/$r/.git" ]; then git -C "$MCP/$r" pull -q >/dev/null 2>&1; else git clone -q "https://github.com/skiddgoddamn/$r.git" "$MCP/$r" >/dev/null 2>&1; fi
done
[ -f "$TG/.env" ] || cp "$TG/.env.example" "$TG/.env"
uv --directory "$TG" sync -q >/dev/null 2>&1
uv --directory "$MX" sync -q >/dev/null 2>&1
(cd "$WA" && npm install --silent >/dev/null 2>&1)
printf '#!/bin/sh\ncd "$(dirname "$0")" && exec node src/main.ts "$@"\n' > "$WA/run-mcp.sh"; chmod +x "$WA/run-mcp.sh"
mcp_add telegram-mcp -- uv --directory "$TG" run main.py
mcp_add max-mcp -- uv --directory "$MX" run python -m max_mcp.server
mcp_add whatsapp -- "$WA/run-mcp.sh"
mcp_add vk -e VK_ACCESS_TOKEN=ВСТАВЬ_ТОКЕН -- npx -y full-vk-mcp

# 7
step "MCP: Playwright (браузер)" "Claude сам открывает сайты, кликает, заполняет формы и делает скриншоты."
mcp_add playwright -- npx -y @playwright/mcp@latest

# 8
ROOT="$HOME/projects"; PROJ="$ROOT/my-first-project"
step "Папка проектов" "$ROOT — все проекты тут: общий CLAUDE.md, внутри первый проект (src, docs, git)."
mkdir -p "$PROJ/src" "$PROJ/docs"
new_file() { [ -e "$1" ] || printf "$2" > "$1"; } # своё не перезаписываем
new_file "$ROOT/CLAUDE.md" '# Папка проектов\n\n- Каждый проект - отдельная папка внутри, со своим CLAUDE.md и git. Новый проект создавай новой папкой.\n- CLAUDE.md проекта главнее этого.\n- Отвечай по-русски, объясняй просто.\n- Временные файлы и секреты не коммить.\n'
new_file "$ROOT/README.md" '# Мои проекты\n\nОткрой эту папку в VS Code и напиши Claude, что хочешь сделать.\n'
new_file "$PROJ/README.md" '# My first project\n'
new_file "$PROJ/CLAUDE.md" '# Проект\n\n- Код в src/, заметки в docs/.\n'
new_file "$PROJ/.gitignore" 'node_modules/\n.venv/\n__pycache__/\n.env\n.DS_Store\n'
[ -d "$PROJ/.git" ] || git -C "$PROJ" init -q 2>/dev/null
ok "готова"

# 9
step "Проверка" "Версии программ и где они лежат (PATH)."
OK=1
check() {
  if command -v "$2" >/dev/null 2>&1; then
    printf "      ${G}✔  %-12s %-22s %s${X}\n" "$1" "$("$2" --version 2>/dev/null | head -1)" "$(command -v "$2")"
  else printf "      ${R}✘  %-12s не найден в PATH${X}\n" "$1"; OK=0; fi
}
check "VS Code" code; check "Git" git; check "Node.js" node; check "npm" npm
check "Python" python3; check "uv" uv; check "Claude Code" claude
HAVE="$(code --list-extensions 2>/dev/null)"; EXT_OK=1
for e in $EXTS; do printf '%s\n' "$HAVE" | grep -qix "$e" || { printf "      ${R}✘  расширение %s${X}\n" "$e"; OK=0; EXT_OK=0; }; done
[ "$EXT_OK" = 1 ] && ok "все расширения на месте"
printf "\n      ${D}MCP-серверы:${X}\n"
claude mcp list 2>/dev/null | sed "s/^/        /"

cat <<GUIDE

  ╔══════════════════════════════════════════════════════╗
  ║                 📘  КАК ПОЛЬЗОВАТЬСЯ                  ║
  ╚══════════════════════════════════════════════════════╝

  1. VS Code сейчас откроется с папкой projects.
     Справа сверху значок Claude → Sign in (вход через аккаунт claude.ai).
  2. Пиши задачу обычными словами: «сделай сайт-визитку», «найди ошибку».
     Claude сам создаст файлы и спросит разрешение на команды.
  3. Или в Терминале: зайди в папку projects и набери  claude

  🔌 ВХОД В МЕССЕНДЖЕРЫ (один раз, когда понадобится):
  • Telegram: возьми api_id и api_hash на https://my.telegram.org/apps,
    впиши в $TG/.env, затем:
      uv --directory "$TG" run session_string_generator.py
    полученную строку вставь в .env как TELEGRAM_SESSION_STRING=...
  • MAX:      uv --directory "$MX" run python -m max_mcp.auth login-qr
  • WhatsApp: запусти  "$WA/run-mcp.sh"  и отсканируй QR телефоном
              (WhatsApp → Связанные устройства), потом Ctrl+C.
  • VK:       получи токен на https://vkhost.github.io и выполни:
      claude mcp remove vk -s user
      claude mcp add vk -s user -e VK_ACCESS_TOKEN=ТВОЙ_ТОКЕН -- npx -y full-vk-mcp
  • Playwright работает сразу: «открой сайт ... и сделай скриншот».

  💡 Полезное в чате Claude:  /help — помощь,  /mcp — статус MCP,
     /clear — новый разговор,  Esc — остановить ответ.
GUIDE
if [ "$OK" = 1 ]; then printf "\n  ${G}✅  ГОТОВО!${X}\n"
else printf "\n  ${Y}⚠  Почти готово. Пункты с ✘ — закрой Терминал, открой заново и запусти команду ещё раз.${X}\n"; fi
code "$ROOT" 2>/dev/null || open -a "Visual Studio Code" "$ROOT" 2>/dev/null || true
