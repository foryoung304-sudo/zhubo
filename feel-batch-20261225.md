# 《从小主播到顶流》手感批接线与音频交付报告（2026-12-25）

基线提交：`ba81595` -> 代码与素材主提交：`aaa1ef4`（`main`）。
范围：手感批四件事（20 张图接线、1 循环 BGM + 6 可商用音效 + 静音开关、全量回归与主流尺寸缩放验收、真窗口截图回报）。
未建 Maker 云端工程、未发布、未改玩法数值、未动冻结四件、未动 `maker-demo`。

---

## 一、20 张图接线清单（0 缺图、0 自生图）

原 `zhubo-feel-batch-20.zip`（20 张 `1120×2240` RGB `.webp`）经实测 UrhoXRuntime `nvgCreateImage` 不支持 `.webp`（返回 `-1`），保持原分辨率 `1120×2240` 转高品质 JPG（`q=94, 4:4:4`）落盘 `maker/assets/images/`，全部等比绘制无拉伸：

| 分类 | 数量 | 文件（`maker/assets/images/`） | 接线位置与切换规则 |
| --- | --- | --- | --- |
| 主播 6 表情差分 | 6 | `streamer_normal/happy/panic/tired/aggrieved/focused.jpg` | `live_rebuild.lua` 全屏立绘 + 顶栏主播圆形头像 + Screen-01/06/08；随事件结果/轻操作聚焦/倒计时告急/五维状态实时切换（`feel_assets.lua`） |
| 房间背景 3 时段 | 3 | `room_day/night/late_night.jpg` | 按 `schedule.timeSlot` 映射（早/午/下午->白天，黄金档->夜晚，深夜档->深夜）；Screen-02 选时段实时预览、全非直播屏底图、Screen-03 直播底图与时段光影色调 |
| 关键事件插图 | 2 | `event_genre_choice.jpg`、`event_chapter_end.jpg` | `C1-M01`（开局流派三选）直播间右侧严格 1:2 等比展示；`Screen-05`（阶段结算）章末高光展示 |
| NPC 头像 | 9 | `npc_top_supporter/guild_ops/pk_rival/streamer_friend/business_contact/hater_leader/romance_peer/romance_old_friend/romance_bad_type.jpg` | 顶部观众头像排、左下聊天盒行内小头像、事件与大礼物 NPC 对话气泡卡 |

> 说明：6 张 `streamer_*.webp` 原图均无透明通道（`alpha_min=255`，已烘焙夜晚房间背景），未做强行抠图；3 张房间空镜直接用于非直播屏/排班预览与直播底层，直播间主播层叠加对应时段氛围光影色调。

---

## 二、音频来源与授权清单（全部 CC0 1.0 可商用）

响度归一导出至 `maker/assets/audio/`，机器可读台账：[AUDIO_LICENSES.json](maker/assets/audio/AUDIO_LICENSES.json)。
静音开关同时置于直播间右上角与所有非直播屏顶栏右上角，偏好独立持久化至 `zhubo_audio_prefs.json`（不污染 `zhubo_play_save.json`）。

| 文件 | 用途 | 原素材名称 | 来源站 / 作者 | 授权类型 | 时长 | SHA-256（前 12 位） |
| --- | --- | --- | --- | --- | --- | --- |
| `maker/assets/audio/bgm_live_lofi.ogg` | 循环 BGM（直播 0.36 / 结算低音量 0.18 复用） | Chill lofi inspired [loop edit] (`chilllofir-loop.ogg`) | [OpenGameArt](https://opengameart.org/content/chill-lofi-inspired-loop-edit) / omfgdude & qubodup | CC0 1.0 Universal（可商用免署名） | 97.30s | `82158e799d3b` |
| `maker/assets/audio/sfx_click.ogg` | 按钮 / 快捷 chips 点击 | 51 UI sound effects — `click1.wav` | [OpenGameArt / kenney.nl](https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks) / Kenney | CC0 1.0 Universal（可商用免署名） | 0.09s | `ab96b9469429` |
| `maker/assets/audio/sfx_send.ogg` | 发送消息回复 | 51 UI sound effects — `switch12.wav` | [OpenGameArt / kenney.nl](https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks) / Kenney | CC0 1.0 Universal（可商用免署名） | 0.05s | `4df75ab36665` |
| `maker/assets/audio/sfx_gift_small.ogg` | 小礼物提示音（1.2s 节流） | Level up, power up, Coin get — `Coin01.aif` | [OpenGameArt](https://opengameart.org/content/level-up-power-up-coin-get-13-sounds) / wobbleboxx | CC0 1.0 Universal（可商用免署名） | 0.63s | `323619dcb6c9` |
| `maker/assets/audio/sfx_gift_big.ogg` | 大礼物横幅（火箭/星堡/星际巡航） | Level up, power up, Coin get — `Rise04.aif` | [OpenGameArt](https://opengameart.org/content/level-up-power-up-coin-get-13-sounds) / wobbleboxx | CC0 1.0 Universal（可商用免署名） | 1.39s | `f07e118efc67` |
| `maker/assets/audio/sfx_timing_sweet.ogg` | 时机条甜区/良区 & 翻样命中 | Level up, power up, Coin get — `Rise01.aif` | [OpenGameArt](https://opengameart.org/content/level-up-power-up-coin-get-13-sounds) / wobbleboxx | CC0 1.0 Universal（可商用免署名） | 0.51s | `57bba8f1e964` |
| `maker/assets/audio/sfx_settle.ogg` | 章节结算（进入 Screen-05） | Level up, power up, Coin get — `Upper01.aif` | [OpenGameArt](https://opengameart.org/content/level-up-power-up-coin-get-13-sounds) / wobbleboxx | CC0 1.0 Universal（可商用免署名） | 2.12s | `dac1e2fb13ab` |

---

## 三、回归与主流尺寸缩放验收结果

运行：`node scripts/run_audit_regression.mjs --full`（只增不减：546 -> **591/591 PASS**，6 组 Lua runtime validator 全 `PASS`，`lua_errors=0 / resource_errors=0 / engine_errors=0`）。

| 检查项 | 结果 | 运行时校验 |
| --- | --- | --- |
| Lua 审计回归（死亡边界 4/4 等）`audit_regression.lua` | 86/86 PASS | PASS (0/0/0) |
| CP4 flow `cp4_reg_flow.lua` | 33/33 PASS | PASS (0/0/0) |
| CP4 gaps `cp4_reg_gaps.lua` | 30/30 PASS | PASS (0/0/0) |
| CP4 meme `cp4_reg_meme.lua` | 11/11 PASS | PASS (0/0/0) |
| CP4 去重 `cp4_dedupe_test.lua` | 14/14 PASS | PASS (0/0/0) |
| **新增手感批+缩放验收 `feel_batch_test.lua`** | **45/45 PASS** | **PASS (0/0/0)** |
| 冻结初稿 `test_cards.mjs` | 11/11 PASS | — |
| 数据转录 `validate_transcription.mjs` | 174/174 PASS | — |
| Node 核心循环 `test_stage2_core_loop.mjs` | 163/163 PASS | — |
| Node 死亡边界 `test_audit_death.mjs` | 24/24 PASS | — |
| **合计** | **591/591 PASS** | **6/6 PASS** |

冻结四件 SHA-256 校验全部不变：`cards.json=74c290cf` / `config_and_screens.json=70bd2794` / `endings_and_talents.json=8a7d9960` / `state_dictionary.json=2bbfe32d`。

收据：[feel_batch_test.json](rebuild/feel-batch/feel_batch_test.json)、[feel_batch_validate.json](rebuild/feel-batch/feel_batch_validate.json)。

### 主流尺寸缩放实测（10 视口数学 + 3 实窗截帧）
- 手机宽度 `360×640 / 375×667 / 375×812 / 390×844 / 412×915 / 430×932`：等比居中无拉伸（比例误差 `<1e-6`），DPR 触控往返精度 `<1e-4`。
- 平板 `768×1024`（左右留边 96px）、桌面 `1280×720 / 1450×767 / 1920×1080`（左右留边 437.5~656.2px）：居中竖屏舞台 `540×960` 锁定，`nvgScissor` 严防溢出。

---

## 四、真窗口截图验收

### 1. 主播间（表情差分 + 观众 NPC 头像 + 大礼物横幅 + 静音开关）
![主播间](rebuild/feel-batch/shots/01_live_room.png)

### 2. 关键事件插图（C1-M01 开局流派三选 & Screen-05 章末结算）
![开局流派三选](rebuild/feel-batch/shots/02_event_genre_choice.png)
![章末结算](rebuild/feel-batch/shots/04_event_chapter_end_settle.png)

### 3. NPC 对话（C1-M07 黑粉头子 + 慌张差分 + 深夜时段）与排班白天房间预览
![NPC对话](rebuild/feel-batch/shots/03_npc_dialog_hater.png)
![白天房间预览](rebuild/feel-batch/shots/05_schedule_room_day.png)

### 4. 主流尺寸实窗缩放（手机 390×844 / 平板 768×960 / 桌面 1280×720）
![手机缩放](rebuild/feel-batch/shots/06_scale_phone_390x844.png)
![平板缩放](rebuild/feel-batch/shots/07_scale_tablet_768x960.png)
![桌面缩放](rebuild/feel-batch/shots/08_scale_desktop_1280x720.png)

---

## 五、待验收项

- **⊘ 待店主真机/真窗试玩第一章签收**：双击 `maker/play_zhubo.bat` 体验完整第一章画面与音频；签收前不建云端工程、不发布、不进下一阶段。
