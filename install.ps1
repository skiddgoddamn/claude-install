# Установка и настройка всего за 1 команду (Windows 10/11, PowerShell):
#   irm https://raw.githubusercontent.com/skiddgoddamn/claude-install/main/install.ps1 | iex
$ErrorActionPreference = 'Continue'
function Say($t) { Write-Host "`n==> $t" -ForegroundColor Cyan }
function RefreshPath {
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
  foreach ($d in "$env:APPDATA\npm", "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin", "$env:ProgramFiles\Microsoft VS Code\bin") {
    if ((Test-Path $d) -and ($env:Path -notlike "*$d*")) { $env:Path += ";$d" }
  }
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Write-Host "Нет winget. Обнови 'App Installer' в Microsoft Store и запусти снова." -ForegroundColor Red; return
}

# 1. Программы
Say 'Ставлю VS Code, Git, Node.js LTS и Python 3 (может спросить разрешение - жми Да)'
foreach ($id in 'Microsoft.VisualStudioCode','Git.Git','OpenJS.NodeJS.LTS','Python.Python.3.13') {
  winget install --id $id -e --silent --accept-source-agreements --accept-package-agreements
}
RefreshPath

# 2. Claude Code CLI + расширения VS Code
Say 'Ставлю Claude Code (терминал)'
npm install -g @anthropic-ai/claude-code
RefreshPath

Say 'Ставлю расширения VS Code: Claude Code, Python, Prettier, ESLint, GitLens'
foreach ($ext in 'anthropic.claude-code','ms-python.python','esbenp.prettier-vscode','dbaeumer.vscode-eslint','eamodio.gitlens') {
  code --install-extension $ext --force
}

# 3. Плагины Claude Code
Say 'Ставлю плагины Claude Code'
foreach ($m in 'anthropics/claude-plugins-official','https://github.com/DietrichGebert/ponytail','https://github.com/pbakaus/impeccable','https://github.com/Leonxlnx/taste-skill') {
  claude plugin marketplace add $m
}
foreach ($p in 'superpowers@claude-plugins-official','frontend-design@claude-plugins-official','context7@claude-plugins-official','commit-commands@claude-plugins-official','github@claude-plugins-official','ponytail@ponytail','impeccable@impeccable','taste-skill@taste-skill') {
  claude plugin install $p
}

# 4. Базовая структура проекта
$proj = Join-Path $HOME 'claude-projects\my-first-project'
Say "Создаю проект: $proj"
if (-not (Test-Path $proj)) {
  New-Item -ItemType Directory -Force -Path "$proj\src","$proj\docs" | Out-Null
  Set-Content -Encoding utf8 "$proj\README.md" "# My first project`n`nОткрой папку в VS Code и напиши Claude, что хочешь сделать."
  Set-Content -Encoding utf8 "$proj\CLAUDE.md" "# Проект`n`n- Код в src/, заметки в docs/.`n- Отвечай по-русски, объясняй просто."
  Set-Content -Encoding utf8 "$proj\.gitignore" "node_modules/`n.venv/`n__pycache__/`n.env`n.DS_Store"
  git -C $proj init -q 2>$null
} else { Write-Host 'Папка уже есть - не трогаю.' }

# 5. Проверка версий и PATH
Say 'Проверка'
$ok = $true
$checks = [ordered]@{ 'VS Code'='code'; 'Git'='git'; 'Node.js'='node'; 'npm'='npm'; 'Python'='python'; 'Claude Code'='claude' }
foreach ($name in $checks.Keys) {
  $cmd = $checks[$name]
  $c = Get-Command $cmd -ErrorAction SilentlyContinue
  if ($c) {
    $v = (& $cmd --version 2>$null | Select-Object -First 1)
    Write-Host ("  [OK] {0,-12} {1,-20} {2}" -f $name, $v, $c.Source) -ForegroundColor Green
  } else {
    Write-Host ("  [!!] {0,-12} не найден в PATH" -f $name) -ForegroundColor Red; $ok = $false
  }
}
$exts = (code --list-extensions 2>$null)
foreach ($ext in 'anthropic.claude-code','ms-python.python','esbenp.prettier-vscode','dbaeumer.vscode-eslint','eamodio.gitlens') {
  if ($exts -contains $ext) { Write-Host "  [OK] расширение $ext" -ForegroundColor Green }
  else { Write-Host "  [!!] расширение $ext не установлено" -ForegroundColor Red; $ok = $false }
}

if ($ok) { Say 'Готово! VS Code откроется с проектом - нажми значок Claude справа сверху и Sign in.' }
else { Say 'Почти готово. Что-то с [!!] - закрой PowerShell, открой заново и запусти команду ещё раз.' }
code $proj
