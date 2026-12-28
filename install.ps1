# Установка и настройка всего за 1 команду (Windows 10/11, PowerShell):
#   irm https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.ps1 | iex
$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
$LOG = Join-Path $env:TEMP 'claude-install.log'
$RAW   = 'https://raw.githubusercontent.com/skiddgoddamn/claude-install/main'
$TOTAL = 9; $script:N = 0

function Banner {
  Write-Host ''
  Write-Host '  ╔══════════════════════════════════════════════════════╗' -ForegroundColor Magenta
  Write-Host '  ║        ⚡  CLAUDE CODE — установка за 1 команду        ║' -ForegroundColor Magenta
  Write-Host '  ╚══════════════════════════════════════════════════════╝' -ForegroundColor Magenta
  Write-Host '  Займёт 5–15 минут. Можно пить чай — всё само.' -ForegroundColor DarkGray
}
function Step($title, $what) {
  $script:N++
  Write-Host ''
  Write-Host ("  ━━━ [{0}/{1}] {2} " -f $script:N, $TOTAL, $title) -ForegroundColor Cyan
  Write-Host ("      ℹ  {0}" -f $what) -ForegroundColor DarkGray
}
function Ok($t)   { Write-Host "      ✔  $t" -ForegroundColor Green }
function Warn($t) { Write-Host "      ⚠  $t" -ForegroundColor Yellow }
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function RefreshPath {
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
  foreach ($d in "$env:APPDATA\npm", "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin", "$env:ProgramFiles\Microsoft VS Code\bin", "$HOME\.local\bin", "$env:ProgramFiles\Git\cmd", "$env:ProgramFiles\nodejs", "$env:LOCALAPPDATA\Microsoft\WinGet\Links") {
    if ((Test-Path $d) -and ($env:Path -notlike "*$d*")) { $env:Path += ";$d" }
  }
}
function Winget($id, $name, $present) {
  if ($present) { Ok "$name уже установлен"; return }
  winget install --id $id -e --source winget --silent --accept-source-agreements --accept-package-agreements *>> $LOG
  $code = $LASTEXITCODE
  # -1978335189 / -1978335135 = уже установлено, обновлять нечего
  if ($code -in 0, -1978335189, -1978335135) { Ok $name } else { Warn "$name - winget вернул ошибку $code (подробности: $LOG)" }
}
# если winget не справился с VS Code — качаем официальный установщик напрямую
function InstallVSCode {
  $exe = Join-Path $env:TEMP 'vscode-setup.exe'
  try {
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -UseBasicParsing 'https://update.code.visualstudio.com/latest/win32-x64-user/stable' -OutFile $exe
    Start-Process $exe -ArgumentList '/VERYSILENT', '/NORESTART', '/MERGETASKS=!runcode,addtopath' -Wait
  } catch { Warn "VS Code не скачался: $_" }
}
function McpAdd($name) { # McpAdd name -- команда...
  $out = claude mcp add $name -s user @args 2>&1 | Out-String
  if ($LASTEXITCODE -eq 0) { Ok "MCP $name подключён" }
  elseif ($out -match 'already exists') { Ok "MCP $name уже подключён" }
  else { Add-Content $LOG $out; Warn "MCP $name не подключился" }
}

Banner
if (-not (Has winget)) {
  Write-Host "  Нет winget. Обнови 'App Installer' в Microsoft Store и запусти снова." -ForegroundColor Red; return
}

# 1
Step 'Программы' 'VS Code — редактор кода; Git — история изменений; Node.js и Python — на них работают Claude и MCP; uv — менеджер Python-пакетов; Chrome — для браузерного MCP.'
Write-Host '      (если Windows спросит «Разрешить изменения?» — жми Да)' -ForegroundColor DarkGray
RefreshPath
Winget 'Microsoft.VisualStudioCode' 'VS Code' (Has code)
Winget 'Git.Git' 'Git' (Has git)
Winget 'OpenJS.NodeJS.LTS' 'Node.js LTS' (Has npm.cmd)
Winget 'Python.Python.3.13' 'Python 3' (Get-Command python -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*WindowsApps*' })
Winget 'astral-sh.uv' 'uv' (Has uv)
Winget 'Google.Chrome' 'Google Chrome' (@($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA) | Where-Object { $_ -and (Test-Path "$_\Google\Chrome\Application\chrome.exe") })
RefreshPath
if (-not (Has code)) { Warn 'VS Code не найден — ставлю напрямую с сайта'; InstallVSCode; RefreshPath }
# ярлык на рабочем столе (установщик сам его не создаёт)
$vsExe = "$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($vsExe) {
  $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Visual Studio Code.lnk'))
  $lnk.TargetPath = $vsExe; $lnk.Save(); Ok 'ярлык VS Code на рабочем столе'
}

# 2
Step 'Claude Code (терминал)' 'Сам ИИ-агент: пишет код, правит файлы, запускает команды. Команда в терминале: claude'
if (-not (Has claude)) {
  # официальный установщик (не зависит от Node.js); в отдельном процессе, чтобы его exit не закрыл это окно
  powershell -NoProfile -ExecutionPolicy Bypass -Command 'irm https://claude.ai/install.ps1 | iex' *>> $LOG
  RefreshPath
  if (-not (Has claude) -and (Has npm.cmd)) { # запасной путь; npm.cmd, потому что npm.ps1 блокируется политикой PowerShell
    npm.cmd install -g @anthropic-ai/claude-code *>> $LOG; RefreshPath
  }
}
$localBin = Join-Path $HOME '.local\bin'
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
if ((Test-Path "$localBin\claude.exe") -and ($userPath -notlike "*$localBin*")) {
  [Environment]::SetEnvironmentVariable('Path', "$userPath;$localBin", 'User')
}
if (Has claude) { Ok 'claude установлен' } else { Warn "claude не установился (подробности: $LOG)" }

# 3
$EXTS = [ordered]@{
  'anthropic.claude-code'  = 'Claude Code — чат с ИИ прямо в VS Code'
  'ms-python.python'       = 'Python — подсветка и запуск Python'
  'esbenp.prettier-vscode' = 'Prettier — автоформатирование кода'
  'dbaeumer.vscode-eslint' = 'ESLint — ищет ошибки в JavaScript'
  'eamodio.gitlens'        = 'GitLens — кто и когда менял строку'
}
Step 'Расширения VS Code' 'Делают редактор удобнее.'
if (Has code) {
  $have = code --list-extensions 2>$null
  foreach ($e in $EXTS.Keys) {
    if ($have -contains $e) { Ok "$($EXTS[$e]) - уже есть"; continue }
    code --install-extension $e --force *>> $LOG
    if ($LASTEXITCODE -eq 0) { Ok $EXTS[$e] } else { Warn "расширение $e не установилось" }
  }
} else { Warn 'пропускаю: VS Code не установлен' }

# 4
Step 'Плагины Claude Code' 'Готовые навыки: суперсилы для планирования, дизайн, свежая документация библиотек (Context7), коммиты, GitHub.'
if (Has claude) {
  $installed = claude plugin list 2>$null | Out-String
  $need = @()
  foreach ($p in 'superpowers@claude-plugins-official','frontend-design@claude-plugins-official','context7@claude-plugins-official','commit-commands@claude-plugins-official','github@claude-plugins-official','ponytail@ponytail','impeccable@impeccable','taste-skill@taste-skill') {
    if ($installed.Contains($p)) { Ok "$p - уже есть" } else { $need += $p }
  }
  if ($need) {
    foreach ($m in 'anthropics/claude-plugins-official','https://github.com/DietrichGebert/ponytail','https://github.com/pbakaus/impeccable','https://github.com/Leonxlnx/taste-skill') { claude plugin marketplace add $m *>> $LOG }
    foreach ($p in $need) {
      claude plugin install $p *>> $LOG
      if ($LASTEXITCODE -eq 0) { Ok $p } else { Warn "плагин $p не установился" }
    }
  }
} else { Warn 'пропускаю: claude не установлен' }

# 5
Step 'Правила для Claude (CLAUDE.md)' 'Общие инструкции: работать через субагентов, экономить токены, проверять перед «готово». Файл: ~/.claude/CLAUDE.md'
$cdir = Join-Path $HOME '.claude'; New-Item -ItemType Directory -Force -Path $cdir | Out-Null
$cmd = Join-Path $cdir 'CLAUDE.md'
$tpl = (Invoke-WebRequest -UseBasicParsing "$RAW/CLAUDE.md.template").Content
if ($tpl -is [byte[]]) { $tpl = [Text.Encoding]::UTF8.GetString($tpl) }
if (-not (Test-Path $cmd)) { [IO.File]::WriteAllText($cmd, $tpl, (New-Object Text.UTF8Encoding $false)); Ok 'CLAUDE.md создан' }
elseif ((Get-Content $cmd -Raw -Encoding UTF8) -notmatch 'claude-install:start') { [IO.File]::AppendAllText($cmd, "`n`n$tpl", (New-Object Text.UTF8Encoding $false)); Ok 'правила добавлены в конец твоего CLAUDE.md' }
else { Ok 'правила уже есть — не трогаю' }

# 6
$MCP = Join-Path $HOME 'claude-mcp'
Step 'MCP: Telegram, MAX, WhatsApp, VK' "MCP = «руки» Claude в мессенджерах: читать чаты, искать, отправлять сообщения. Код кладу в $MCP"
New-Item -ItemType Directory -Force -Path $MCP | Out-Null
if (-not ((Has git) -and (Has uv) -and (Has npm.cmd) -and (Has claude))) {
  Warn 'пропускаю: нужны git, uv, Node.js и claude — запусти команду ещё раз в новом окне PowerShell'
} else {
foreach ($r in 'telegram-mcp','max-mcp','whatsapp-mcp') {
  $d = Join-Path $MCP $r
  if (Test-Path "$d\.git") { git -C $d pull -q *> $null } else { git clone -q "https://github.com/skiddgoddamn/$r.git" $d *> $null }
}
$tg = Join-Path $MCP 'telegram-mcp'; $mx = Join-Path $MCP 'max-mcp'; $wa = Join-Path $MCP 'whatsapp-mcp'
if (-not (Test-Path "$tg\.env")) { Copy-Item "$tg\.env.example" "$tg\.env" }
uv --directory $tg sync -q *> $null
uv --directory $mx sync -q *> $null
if (-not (Test-Path "$wa\node_modules")) { Push-Location $wa; npm.cmd install --silent *>> $LOG; Pop-Location }
McpAdd 'telegram-mcp' '--' uv --directory $tg run main.py
McpAdd 'max-mcp'      '--' uv --directory $mx run python -m max_mcp.server
McpAdd 'whatsapp'     '--' cmd /c "$wa\run-mcp.cmd"
McpAdd 'vk' '-e' 'VK_ACCESS_TOKEN=ВСТАВЬ_ТОКЕН' '--' cmd /c npx -y full-vk-mcp
}

# 7
Step 'MCP: Playwright (браузер)' 'Claude сам открывает сайты, кликает, заполняет формы и делает скриншоты.'
if (Has claude) { McpAdd 'playwright' '--' cmd /c npx -y '@playwright/mcp@latest' } else { Warn 'пропускаю: claude не установлен' }

# 8
$root = Join-Path $HOME 'projects'
$proj = Join-Path $root 'my-first-project'
Step 'Папка проектов' "$root — все проекты тут: общий CLAUDE.md, внутри первый проект (src, docs, git)."
New-Item -ItemType Directory -Force -Path "$proj\src","$proj\docs" | Out-Null
function NewFile($path, $text) { if (-not (Test-Path $path)) { [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding $false)) } } # своё не перезаписываем
NewFile "$root\CLAUDE.md" "# Папка проектов`n`n- Каждый проект - отдельная папка внутри, со своим CLAUDE.md и git. Новый проект создавай новой папкой.`n- CLAUDE.md проекта главнее этого.`n- Отвечай по-русски, объясняй просто.`n- Временные файлы и секреты не коммить.`n"
NewFile "$root\README.md" "# Мои проекты`n`nОткрой эту папку в VS Code и напиши Claude, что хочешь сделать.`n"
NewFile "$proj\README.md" "# My first project`n"
NewFile "$proj\CLAUDE.md" "# Проект`n`n- Код в src/, заметки в docs/.`n"
NewFile "$proj\.gitignore" "node_modules/`n.venv/`n__pycache__/`n.env`n.DS_Store`n"
if ((Has git) -and -not (Test-Path "$proj\.git")) { git -C $proj init -q *> $null }
Ok 'готова'

# 9
Step 'Проверка' 'Версии программ и где они лежат (PATH).'
$ok = $true
$checks = [ordered]@{ 'VS Code'='code'; 'Git'='git'; 'Node.js'='node'; 'npm'='npm'; 'Python'='python'; 'uv'='uv'; 'Claude Code'='claude' }
foreach ($name in $checks.Keys) {
  $c = Get-Command $checks[$name] -ErrorAction SilentlyContinue
  $v = if ($c) { & $checks[$name] --version 2>$null | Select-Object -First 1 }
  if ($v) { Write-Host ("      ✔  {0,-12} {1,-22} {2}" -f $name, $v, $c.Source) -ForegroundColor Green }
  else { Write-Host ("      ✘  {0,-12} не найден в PATH" -f $name) -ForegroundColor Red; $ok = $false }
}
$have = if (Has code) { code --list-extensions 2>$null }
foreach ($e in $EXTS.Keys) { if ($have -notcontains $e) { Write-Host "      ✘  расширение $e" -ForegroundColor Red; $ok = $false } }
if ($ok) { Ok 'все расширения на месте' }
Write-Host ''; Write-Host '      MCP-серверы:' -ForegroundColor DarkGray
if (Has claude) { claude mcp list 2>$null | ForEach-Object { Write-Host "        $_" -ForegroundColor DarkGray } }

# Памятка
$guide = @"

  ╔══════════════════════════════════════════════════════╗
  ║                 📘  КАК ПОЛЬЗОВАТЬСЯ                  ║
  ╚══════════════════════════════════════════════════════╝

  1. VS Code сейчас откроется с папкой projects.
     Справа сверху значок Claude → Sign in (вход через аккаунт claude.ai).
  2. Пиши задачу обычными словами: «сделай сайт-визитку», «найди ошибку».
     Claude сам создаст файлы и спросит разрешение на команды.
  3. Или в терминале: зайди в папку projects и набери  claude

  🔌 ВХОД В МЕССЕНДЖЕРЫ (один раз, когда понадобится):
  • Telegram: возьми api_id и api_hash на https://my.telegram.org/apps,
    впиши в $tg\.env, затем:
      uv --directory "$tg" run session_string_generator.py
    полученную строку вставь в .env как TELEGRAM_SESSION_STRING=...
  • MAX:      uv --directory "$mx" run python -m max_mcp.auth login-qr
  • WhatsApp: запусти  "$wa\run-mcp.cmd"  и отсканируй QR телефоном
              (WhatsApp → Связанные устройства), потом закрой окно.
  • VK:       получи токен на https://vkhost.github.io и выполни:
      claude mcp remove vk -s user
      claude mcp add vk -s user -e VK_ACCESS_TOKEN=ТВОЙ_ТОКЕН -- cmd /c npx -y full-vk-mcp
  • Playwright работает сразу: «открой сайт ... и сделай скриншот».

  💡 Полезное в чате Claude:  /help — помощь,  /mcp — статус MCP,
     /clear — новый разговор,  Esc — остановить ответ.
"@
Write-Host $guide -ForegroundColor White
if ($ok) { Write-Host '  ✅  ГОТОВО!' -ForegroundColor Green }
else { Write-Host '  ⚠  Почти готово. Пункты с ✘ — закрой PowerShell, открой заново и запусти команду ещё раз.' -ForegroundColor Yellow }
if (Has code) { code $root }
