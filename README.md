# 药罐子 · Consumables Assistant

《魔兽世界》无限服的消耗品助手。开团前检查哪些增益还有效，按职业和专精备货。开打后手动收起，只保留战斗用品和身上消耗品的估值。

**[最新版安装包](https://github.com/flashcui7/cui/releases/latest)** · [版本记录](https://github.com/flashcui7/cui/releases) · [反馈问题](https://github.com/flashcui7/cui/issues)

适用 **WoW Forever 1.60.1**，界面为简体中文。插件在游戏内显示为 **药罐子**，指令为 `/ygz`。

## 安装

1. 退出游戏，在[最新发布页](https://github.com/flashcui7/cui/releases/latest)下载附件 `ConsumablesAssistant-版本号.zip`。GitHub 自动生成的 Source code 压缩包包含整个源码仓库。
2. 解压后把 `YaoGuanZi` 文件夹放进 `_forever_\Interface\AddOns\`。确认路径为 `_forever_\Interface\AddOns\YaoGuanZi\YaoGuanZi.toc`。
3. 重新启动游戏，在插件列表勾选「药罐子」。进游戏后输入 `/ygz info` 核对版本。已安装同版本团员体验版的玩家可直接沿用原有方案和数量设置。

## 开团前

- **选方案**　点左上角职业图标，再选专精。点分类名增减物品。悬停图标查看物品说明，左键使用。
- **涂武器（1.2.4 起）**　左键点附魔栏的油、磨刀石或毒药，直接涂到当前主手或双手武器上。双持时按住 Shift 再点左键涂副手。每次点击只涂一把，换盾后副手操作停用。右键仍可换用或编辑。若游戏提示覆盖已有附魔，请自行确认。
- **看效果**　主面板的数字代表背包数量，图标变灰表示没有库存。绿色倒计时代表已识别到增益。即使最后一瓶已经用掉，身上的效果也可以继续生效。
- **查库存**　每个角色先打开一次个人银行，再点右上角背包进入「备货自检」。点目标数字，输入想随身携带的总数，回车确认。填 0 可暂停该项补货。首次同步前只算背包，离开银行后沿用最近的银行记录。
- **先取后买**　「仅待补」同时显示待取和待买的物品。青色「取」表示可从个人银行取出，黄色「买」表示需要购买。取货和购买由玩家手动完成。

| 目标 | 背包 | 银行 | 自检提示 | 购物单数量 |
| ---: | ---: | ---: | --- | ---: |
| 5 | 0 | 5 | 取 5 | 0 |
| 6 | 0 | 5 | 取 5，买 1 | 1 |
| 5 | 2 | 0 | 买 3 | 3 |

## 拍卖行和购物单

搭配 [Auctionator](https://www.curseforge.com/wow/addons/auctionator) 可读取本地参考价。主面板估算当前生效的消耗品价值，自检页只估算需要购买的部分。部分物品没有报价时，估值可能不完整。

- 左键点「生成购物单」，到拍卖行的「购物」页核对清单。悬停按钮可查看名称。
- 右键点「生成购物单」，按 Ctrl+C 复制待买清单。这项功能无需 Auctionator。

## 面板与指令

点击底部箭头手动收放，脱战后不会自动展开。脱战时可拖动标题栏或空白区域，拖右下角斜线缩放。展开后点「如何使用」可查看简明说明。

| 指令 | 用途 |
| --- | --- |
| `/ygz` | 脱战时切换展开和收起 |
| `/ygz 150` | 缩放到 150%，范围为 70% 到 200% |
| `/ygz reset` | 恢复位置和缩放，保留方案及目标 |
| `/ygz info` | 显示插件版本、游戏构建和当前方案 |

## 开发与反馈

插件文件位于 [addons/YaoGuanZi](addons/YaoGuanZi)。从仓库根目录分别运行以下两个离线测试。测试覆盖 148 个物品、28 个专精方案、银行与购物单计算及面板交互。游戏内的受保护操作和实际渲染需要在客户端验证。

```sh
lua tests/YaoGuanZi.lua
lua tests/YaoGuanZiUI.lua
```

提交问题时请注明职业、专精、操作步骤、预期结果和 `/ygz info` 的版本信息。请先遮挡截图中的角色名、聊天和账号信息。

## 来源与许可

初始消耗品清单参考 RaidPrep 1.60.1.6 和 [NGA 原帖](https://bbs.nga.cn/read.php?tid=48033028)，感谢 Models、黑暗里的一盏灯及各职业区作者。药罐子可独立运行，物品图标由玩家的游戏客户端按物品 ID 提供。

本仓库的插件源码和测试按 [MIT 许可证](LICENSE) 发布。游戏客户端资源和第三方插件不随本项目分发。

## English

Consumables Assistant is a Simplified Chinese raid preparation add-on for WoW Forever 1.60.1. It tracks active buffs and bag counts, separates bank withdrawals from purchases, and optionally creates Auctionator shopping lists. Download the installable ZIP from [Releases](https://github.com/flashcui7/cui/releases), extract the `YaoGuanZi` folder into `_forever_/Interface/AddOns/`, and enable **药罐子**. Use `/ygz` to toggle the panel and `/ygz info` to check the version.
