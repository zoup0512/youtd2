# 人族无敌

在 YouTD 2 的 Godot 塔防 RPG 中重建的中文合作战役。可单人守关，也可由 2 至 4 名玩家在同一局域网联防。战役采用为本工程编排的 56 波和职业数值。

## 开始游戏

Windows 64 位玩家解压 `build/windows/HumanAlliance.zip`，在解压目录启动 `HumanAlliance.exe`。在 Godot 中开发时，导入根目录的 `project.godot` 后按 F5 运行整个项目。

- **单人守关**　选择难度并开始，点选职业。从职业塔栏选一座塔，点道路旁的可建造格放下。选中塔可以查看技能、装备和下一级费用。
- **多人联防**　房主选择「多人联防 → 创建房间」，队友选择「多人联防」，输入房主局域网 IPv4 地址并加入。所有人使用相同版本，房主在大厅点开始。联机使用 UDP 8910。
- **开战**　全员选职后有 60 秒布防。建好首塔后，全员点准备可提前出兵。每人有 180 初始金币。前两条塔线开局可用，第三条从第 8 波开放。各路线分阶段开放进阶，用金币补差价升级，出售返还塔价的 80%。
- **协防**　队友可在彼此防区建塔。漏过一路的敌人带着剩余血量进入下一位队友的防区。走完所有防区才扣全队生命。清完第 56 波并击败雅典娜，全员获胜。全队起始 50 点生命，普通敌人漏过扣 1 点，精英扣 3 点，首领扣 5 点。雅典娜漏过后保留血量继续绕行，生命耗尽则全队落败。

守关中击杀来敌可掉落职业套装。三件不同部件依次从第 4、10、16 波开放，优先分配给尚未收齐的对应职业队友。集齐后三件共同为该玩家的现有和后续防御塔提供职业光环。

| 职业 | 布防思路 |
| --- | --- |
| 猎人 | 用捕兽夹控场，配猎犬和女猎手持续输出。 |
| 魔剑士 | 将剑士放在直线路段，用剑气打到目标后方的敌人。 |
| 小偷（盗贼） | 以窃金补收入，用毒刃和狙击手集中对付强敌。 |
| 野蛮人 | 靠步兵、投矛和暴击造成物理伤害。 |
| 游侠 | 用多目标散箭清杂，配合骷髅射手截击空军。 |
| 术士 | 用霜火溅射和减速聚敌，让魔法学徒与风暴术士覆盖路口。 |

标准 56 波、四路联防、50 生命和雅典娜参考[经典地图介绍](https://gl.ali213.net/html/2021-3/580541.html)。六职业及三件套光环参考[职业与套装资料](https://www.wywyx.com/gonglue/566574.html)。本作沿用 YouTD 2 的地图地形和装备系统，所有难度都按实际人数开启防区，单位搭配、波表与数值为此工程重制。

测试入口见 [战役测试](src/tests/README.md)。此版本使用独立游戏名保存本机设置和成长进度。

## 上游工程


![youtd2_logo](https://github.com/user-attachments/assets/ea8a358b-aa12-4d28-9fc5-861bf8d2c497)

YouTD 2 is a remake of the tower defense mod "YouTD" from WC3.

_[itch.io](https://praytic.itch.io/youtd2)_  
_[Discord](https://discord.gg/EksA2CfCS9)_  

## Contributing
See [CONTRIBUTING.md](.github/CONTRIBUTING.md).

## Matchmaking server

Repository for matchmaking server is [here](https://github.com/Kvel2D/youtd2-server).

## Credits

Developed by [Dmitry Degtyarev](https://github.com/Kvel2D), [Praytic](https://github.com/Praytic) and every direct and indirect [contributors](https://github.com/Praytic/youtd2/graphs/contributors) to the GitHub.

Based on "YouTD" - a WC3 mod created by geX and the YouTD community.

Also thank you to everyone posting feedback and questions on YouTD2 Discord.

## License

YouTD 2 source code is licensed under the [MIT licence](https://github.com/Praytic/youtd2/tree/main?tab=MIT-1-ov-file#readme).

Assets files are licensed under [CC-BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/legalcode).
