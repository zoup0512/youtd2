This folder contains test suites. You can run the tests by enabling a corresponding config value and launching the game.

## 《人族无敌》职业实战回归

在装好游戏素材、已完成 Godot 导入的工程副本运行。每次启动相当于一名玩家正常打一局简单难度的 56 波战役。测试会选择职业、验证非法选职及跨职业建造、用实际金币建塔升级，并检查最终胜负。日志中 `PLAYTEST RESULT` 显示波数、生命、实际开销和结算伤害。立即退出和测试断言失败均不能视为通过。

Windows PowerShell 示例在当前目录运行工程，环境中的 `godot` 应指向带控制台的编辑器。复制下列代码到新的 PowerShell 窗口，各职业使用独立的临时存档目录。

```powershell
$projectPath = (Get-Location).Path
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ("human-td-test-" + [guid]::NewGuid())
foreach ($role in 5, 14, 8, 1, 2, 10) {
    $env:APPDATA = Join-Path $testRoot "role-$role"
    $env:LOCALAPPDATA = $env:APPDATA
    New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
    $logPath = Join-Path $env:APPDATA "game.log"
    godot --headless --fixed-fps 30 --path $projectPath --log-file $logPath res://src/tests/human_campaign_playtest.tscn -- "--role=$role"
    if ($LASTEXITCODE -ne 0 -or !(Select-String -LiteralPath $logPath -Quiet -Pattern 'PLAYTEST RESULT .*won=true reached=56 .*errors=0')) {
        throw "职业 $role 未完成战役，请查看 $logPath"
    }
}
```

在参数末尾加上 `--transactions` 可单独验证出售返还 80% 本金以及原地重建。

职业编号依次为猎人 5、魔剑士 14、小偷 8、野蛮人 1、游侠 2、术士 10。

## 标准战役与联防验收

在隔离的临时用户目录下运行以下场景。战役检查会遍历五档难度和全部波次，并核对实际入场的首领及其资源。主菜单实战会点击游戏入口和职业按钮，使用第一个真实建造指令，打一场完整战役。套装测试检查多名玩家分配、永久属性和升级继承。

- `godot --headless --path . res://src/tests/human_campaign_check.tscn`
- `godot --headless --fixed-fps 30 --path . res://src/tests/human_menu_playtest.tscn -- --role=14`
- `godot --headless --path . res://src/tests/profession_relic_check.tscn`
- `python tools/test_human_alliance_lan.py <Godot控制台程序> --players 4` 使用独立本地进程验证建房、加入、共同建塔、跨区接力和两种结局。此项把波次推进到决战，以覆盖终局分支。
