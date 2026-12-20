# Stuck On Me · 是 / 否投票 Mod

**SOMVote v0.2**　·　Windows x64　·　局域网 / 虚拟局域网测试版

“我是动物吗？” 同桌的玩家按 **Y** 回答是，按 **N** 回答否。提问者看得到哪边票多，听不清语音时也能继续猜。

[**下载 v0.2 安装包**](https://github.com/errorhonko/StuckOnMe-SOMVote/releases/download/v0.2/SOMVote-LAN-v0.2.zip) · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3859796688) · [安装、升级与卸载](INSTALL.md) · [最新版本](https://github.com/errorhonko/StuckOnMe-SOMVote/releases/latest) · [反馈问题](https://github.com/errorhonko/StuckOnMe-SOMVote/issues)

> **订阅工坊后还要手动安装。** 房主和参加投票的朋友都要装。压缩包已附 UE4SS 4.0.0，已有加载器的玩家请先看[升级说明](INSTALL.md)，避免覆盖其他 Mod。

## 在哪里投票？

看屏幕上方正中，**提问者名字下面、问题气泡上面**。左边绿色 Y 是，右边红色 N 否。按键操作，不能用鼠标点。

![电脑对战实拍，Theo 正在提问，Y 是和 N 否在名字与问题之间](images/vote.jpg)

选中的纸卡会变成金色并打勾。想改票，直接按另一个键。同一座位只算最后一次选择，换人自动清票。

![按 N 后，右边的否变成金色并打勾](images/selectedN.jpg)

## 轮到你提问时

只显示 **是、否、平票**，没人投时留空。界面不会列出每个人的选择、人数或比例。结果仅供参考，不会替你结束回合。

| 多数选否 | 双方平票 |
| --- | --- |
| ![红色否](images/majority.jpg) | ![金色平票](images/result.jpg) |

以上是游戏内截图。结果示例由两个本机模拟客户端投票，电脑玩家本身不会投票。

## 和朋友开一桌

1. 退出游戏。Steam 库右键《Stuck On Me》→ 管理 → 浏览本地文件，打开 `StuckOnMe\Binaries\Win64`。
2. 首次安装时，把压缩包里 `Win64` **里面的** `dwmapi.dll` 和 `ue4ss` 放进该目录。已有 UE4SS 或同名 DLL 时先看 [安装说明](INSTALL.md)。
3. 房主保持默认。加入者打开 `ue4ss\Mods\SOMVote\Scripts\SOMVote.ini`，把 `HostIP=` 改成房主在同一局域网或虚拟局域网内的 IPv4，例如 `HostIP=192.168.1.23`。默认端口为 UDP 39471。
4. 在主菜单按 **F8** 预览约 9 秒。正常加入同一桌，房主须在座。游戏组局方式不变，投票单独走局域网。

**适用范围**　仅建议在可信好友网络中使用。投票包没有加密或身份认证，房主端接收各座位选择。不要向公网转发端口。输入文字时也可能触发 Y/N。F8 只检查显示效果，不检查网络连接。

已在游戏 Build 27426860 测试电脑对战、切换提问者、Y/N 选择和与 MorePlayers 共存，并通过单机三节点 UDP 测试。尚未验证多台电脑或不同虚拟网卡。此 Mod 独立运行，不改变人数上限。

## 源码与校验

- [Lua 回合识别](Mod/Scripts/main.lua) · [UMG 界面](Mod/Scripts/view.lua) · [局域网计票](src/lan.c) · [图卡绘制](src/Cards.cs)
- 构建使用 Zig 0.15.2，在仓库根目录运行下面的命令。运行时需要 [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0)，发布包保留了[原许可](UE4SS-LICENSE.txt)。
- 发布包 SHA-256 为 `602c8f680aa40fc5db1ce134f6103a1e826aa975fecc723ddb5121809db2f46d`。

```powershell
zig cc -target x86_64-windows-gnu -O2 -shared -s src/lan.c -luser32 -lws2_32 -o Mod/Scripts/SOMVoteLAN.dll
zig cc -target x86_64-windows-gnu -O2 -UNDEBUG tests/lan.c -luser32 -lws2_32 -o tests/lan.exe
.\tests\lan.exe
texlua tests/state.lua
```

本项目为非官方玩家作品。感谢 [MorePlayers](https://github.com/youdoufu-shuai/StuckOnMe-MorePlayers) 的多人联机思路。
