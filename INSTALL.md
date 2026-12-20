# SOMVote 局域网测试版 0.2

适用 Windows 64 位《Stuck On Me》正式版，测试游戏 Build 27426860。无需 MorePlayers，可与其同时使用。包内仅启用 SOMVote，附 UE4SS 4.0.0 及原许可。官方加载器发布页 https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0

## 新版预览与升级

主菜单按 F8 可在屏幕上方预览六种投票卡片，约 9 秒后自动结束。进入实际提问时预览停止。选中票会显示金色底和勾号。按 Y 和 N 投票，卡片不可点击。

从 v0.1 升级时请退出游戏，只需复制 Win64 内 ue4ss\Mods\SOMVote\Scripts 下的 main.lua、view.lua、SOMVoteLAN.dll 和整个 art 文件夹到对应位置。保留自己的 SOMVote.ini。房主和客户端建议都升级。此版去掉了独立桌面悬浮窗。

## 安装

1. 每个玩家退出游戏。在 Steam 右键游戏，选管理、浏览本地文件，打开 StuckOnMe\Binaries\Win64。
2. 首次安装时将压缩包里 Win64 **里面的** dwmapi.dll 和 ue4ss 文件夹复制到这里，与 StuckOnMe-Win64-Shipping.exe 同级。不要覆盖其他加载器。已有 UE4SS 4 时只复制 ue4ss\Mods\SOMVote，在原 mods.txt 另起一行写 SOMVote : 1，保留原来的其他行。如果已有其他 dwmapi.dll，请先解决加载器冲突。
3. 在 ue4ss\Mods\SOMVote\Scripts\SOMVote.ini 保存配置。房主默认留空。加入者填写 HostIP，例如 HostIP=192.168.1.23，替换成房主同一局域网或虚拟局域网的 IPv4。所有人端口一致，默认 UDP 39471。BindIP 仅房主可选，用于只监听指定的本机网卡 IPv4。
4. 正常启动游戏并加入同一桌。房主必须在座。游戏组局方式不变，投票使用局域网单独传输。投票 UI 直接由游戏绘制。仅在可信好友网络中使用，投票未加密、未认证，房主收到各座位的选择。没有修改系统防火墙。不要向公网转发端口。
5. 支持 10.x、192.168.x、172.16–31.x、100.64–127.x、25.x、169.254.x 和本机回环 IPv4。普通玩家看不到其他人的票。离线、房主旁观或无法连到房主时客户端不会显示面板。

## 玩法与排查

- 投票人按 Y 选是、N 选否，可改票。输入文字期间也会检测这两个键，打字后可重新选择。提问者只看到绿色「是」、红色「否」或黄色「平票」，无人投票时留空。换提问者自动清空。机器人不投票。约 2.4 秒未收到客户端心跳会移除其票。
- 日志在 ue4ss\UE4SS.log，搜 [SOMVote]。bridge ready 代表加载成功，idle 等待，asking 提问，voting 投票。状态代表本机身份，不代表网络已连通。没面板时检查游戏是否在前台、IP、端口和专用网络的防火墙策略。
- 停用时关闭游戏，把 ue4ss\Mods\mods.txt 中的 SOMVote : 1 改为 SOMVote : 0。卸载时再移除 SOMVote 文件夹。仅当 UE4SS 是本包独占的加载器时，才可移走本包添加的 dwmapi.dll 与 ue4ss 目录。不要动 version.dll 或 StuckOnMeMorePlayers.ini。
- 已测本机多节点 UDP、电脑对战回合识别和多人扩容共存。跨电脑联机、不同分辨率及虚拟网卡仍需实测。

