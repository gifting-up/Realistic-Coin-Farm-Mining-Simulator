# Инструменты версии 0.2

В текущей облачной папке Linux x86_64 уже есть Rojo 7.5.1 и Luau Web 1.5.1. Локальные инструкции двух навыков находятся в .agents/skills и подключены через AGENTS.md. Они действуют для работы с проектом. Перед отправкой сверяй текущую ветку с GitHub.

Для восстановления в новой среде Linux с Node.js и npm из корня проекта выполни

```sh
npm ci --ignore-scripts
mkdir -p .tools
curl -fsSL https://github.com/rojo-rbx/rojo/releases/download/v7.5.1/rojo-7.5.1-linux-x86_64.zip -o .tools/rojo.zip
unzip -o .tools/rojo.zip -d .tools
.tools/rojo --version
npm test
npm run build
```

CoinFarm.rbxlx содержит скрипты мастерской и FarmOS. Не открывай его поверх рабочего проекта. Для проверки сцены, интерфейса и ввода потребуется Roblox Studio на Windows или macOS. Требования — https://create.roblox.com/docs/studio/setup

На Android можно вести проект через чат, читать файлы и позже тестировать доступную опубликованную версию в Roblox. Плагин Roblox Studio для ChatGPT, MCP и плагин Rojo в редакторе пока не подключены. Для облачной сборки они не требуются.
