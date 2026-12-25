-- 手感批专项回归：20 张图全量装载 + 表情/时段/事件/NPC 映射 + 7 轨音频/静音独立存键 + 主流尺寸等比居中缩放验收
-- 只增不减，不触及玩家存档与冻结数据。

local f = File("scripts/live_rebuild.lua", FILE_READ)
if not f:IsOpen() then f = File("E:/taptap/zhubo/maker/scripts/live_rebuild.lua", FILE_READ) end
assert(f:IsOpen(), "feel_batch_test: live_rebuild.lua not found")
local src = f:ReadString()
f:Close()

local extra = [[
;local __origStart = Start
LOG_PATH = os.getenv("ZHUBO_FEEL_LOG") or "E:/taptap/zhubo/rebuild/feel-batch/feel_playthrough_log.json"
local __A = {}
local function __assert(name, ok, detail)
    table.insert(__A, { name = name, pass = ok and true or false, detail = detail })
end

local function __runFeelTests()
    -- 1. 20/20 图片全量装载与原始尺寸验证（1120x2240）
    local loadedCount, missing = feel.preloadAll(nvgContext)
    __assert("img/all_20_loaded", loadedCount == 20 and #missing == 0, { loaded = loadedCount, missing = missing })
    local sizeBad = {}
    for name, _ in pairs(feel.IMAGE_SPECS) do
        local id, w, h = feel.getImage(nvgContext, name)
        if id <= 0 or w ~= 1120 or h ~= 2240 then
            table.insert(sizeBad, { name = name, id = id, w = w, h = h })
        end
    end
    __assert("img/all_20_size_1120x2240", #sizeBad == 0, sizeBad)

    -- 2. 主播 6 表情状态映射验证（平常/开心/慌张/疲惫/委屈/专注）
    engine.resetGameState(); runner.state = "gap"
    __assert("expr/normal_default", feel.resolveStreamerExpression(GS, runner, nil, 0, false) == "streamer_normal", nil)
    GS.fiveDim.heat = 150
    __assert("expr/happy_high_heat", feel.resolveStreamerExpression(GS, runner, nil, 0, false) == "streamer_happy", nil)
    GS.fiveDim.heat = 100; GS.fiveDim.stamina = 30
    __assert("expr/tired_low_stamina", feel.resolveStreamerExpression(GS, runner, nil, 0, false) == "streamer_tired", nil)
    GS.fiveDim.stamina = 80; GS.haterPct = 40
    __assert("expr/panic_high_hater", feel.resolveStreamerExpression(GS, runner, nil, 0, false) == "streamer_panic", nil)
    GS.haterPct = 0; GS.fiveDim.rep = 20
    __assert("expr/aggrieved_low_rep", feel.resolveStreamerExpression(GS, runner, nil, 0, false) == "streamer_aggrieved", nil)
    GS.fiveDim.rep = 60
    __assert("expr/focused_typing", feel.resolveStreamerExpression(GS, runner, nil, 0, true) == "streamer_focused", nil)

    -- 3. 房间背景 3 时段映射（白天/夜晚/深夜）
    for _, slot in ipairs({ "slot_morning", "slot_noon", "slot_afternoon" }) do
        GS.schedule.timeSlot = slot
        __assert("room/day_" .. slot, feel.resolveRoomBg(GS) == "room_day", feel.resolveRoomBg(GS))
    end
    GS.schedule.timeSlot = "slot_prime"
    __assert("room/night_prime", feel.resolveRoomBg(GS) == "room_night", feel.resolveRoomBg(GS))
    GS.schedule.timeSlot = "slot_night"
    __assert("room/late_night", feel.resolveRoomBg(GS) == "room_late_night", feel.resolveRoomBg(GS))

    -- 4. 关键事件插图 2 张映射（C1-M01 + Screen-05）
    __assert("event/c1m01_genre_choice", feel.resolveEventArt({ card_id = "C1-M01" }, "Screen-03") == "event_genre_choice", nil)
    __assert("event/screen05_chapter_end", feel.resolveEventArt(nil, "Screen-05") == "event_chapter_end", nil)

    -- 5. 全部 9 位 NPC 头像映射覆盖
    local npcCases = {
        { card = "C1-M04", expect = "npc_top_supporter" },
        { card = "C1-M09", expect = "npc_guild_ops" },
        { card = "C1-S08", expect = "npc_pk_rival" },
        { card = "C1-M02", expect = "npc_streamer_friend" },
        { card = "C1-S10", expect = "npc_business_contact" },
        { card = "C1-M07", expect = "npc_hater_leader" },
        { card = "C1-M03", expect = "npc_romance_peer" },
        { card = "C1-M10", expect = "npc_romance_old_friend" },
        { card = "C1-S15", expect = "npc_romance_bad_type" },
    }
    for _, nc in ipairs(npcCases) do
        local got = feel.resolveNpcForCard({ card_id = nc.card })
        __assert("npc/map_" .. nc.expect, got == nc.expect, { card = nc.card, got = got })
    end

    -- 6. 音频 7 轨（1 BGM + 6 SFX）全量装载、结算降音量、静音开关与独立存键
    local diag = feel.getAudioDiagnostics()
    __assert("audio/all_7_loaded", diag.loadedCount == 7 and diag.bgmStarted == true, diag)
    feel.updateBgmForScreen("Screen-03")
    local liveGain = feel.getAudioDiagnostics().bgmTargetGain
    feel.updateBgmForScreen("Screen-05")
    local settleGain = feel.getAudioDiagnostics().bgmTargetGain
    __assert("audio/settle_lower_bgm_gain", settleGain < liveGain and settleGain > 0, { live = liveGain, settle = settleGain })
    local prevMute = feel.isMuted()
    feel.setMuted(true, true)
    __assert("audio/mute_on", feel.isMuted() == true, nil)
    local fh = io.open("zhubo_audio_prefs.json", "rb")
    local prefOk = false
    if fh then
        local raw = fh:read("*a"); fh:close()
        local ok, parsed = pcall(cjson.decode, raw)
        prefOk = ok and parsed and parsed.audio_muted == true
    end
    __assert("audio/mute_independent_key_saved", prefOk, nil)
    feel.setMuted(false, true)
    __assert("audio/mute_off", feel.isMuted() == false, nil)
    for _, k in ipairs({ "click", "send", "gift_small", "gift_big", "timing_sweet", "settle" }) do
        __assert("audio/play_" .. k, feel.playSfx(k) == true, k)
    end
    feel.setMuted(prevMute, true)

    -- 7. 主流手机宽度 / 平板 / 桌面 缩放验收（等比居中不拉伸、平板桌面留边、竖屏锁定）
    local viewports = {
        { name = "phone_360x640",   w = 360,  h = 640,  dpr = 2, expectSideMargin = false },
        { name = "phone_375x667",   w = 375,  h = 667,  dpr = 2, expectSideMargin = false },
        { name = "phone_375x812",   w = 375,  h = 812,  dpr = 3, expectSideMargin = false },
        { name = "phone_390x844",   w = 390,  h = 844,  dpr = 3, expectSideMargin = false },
        { name = "phone_412x915",   w = 412,  h = 915,  dpr = 2.625, expectSideMargin = false },
        { name = "phone_430x932",   w = 430,  h = 932,  dpr = 3, expectSideMargin = false },
        { name = "tablet_768x1024", w = 768,  h = 1024, dpr = 2, expectSideMargin = true },
        { name = "desktop_1280x720",w = 1280, h = 720,  dpr = 1, expectSideMargin = true },
        { name = "desktop_1450x767",w = 1450, h = 767,  dpr = 1, expectSideMargin = true },
        { name = "desktop_1920x1080",w = 1920,h = 1080, dpr = 1, expectSideMargin = true },
    }
    local scalingRows = {}
    for _, vp in ipairs(viewports) do
        local sc = math.min(vp.w / DESIGN_W, vp.h / DESIGN_H)
        local stageW, stageH = DESIGN_W * sc, DESIGN_H * sc
        local offX = (vp.w / sc - DESIGN_W) / 2
        local offY = (vp.h / sc - DESIGN_H) / 2
        local leftPx, rightPx = offX * sc, vp.w - (offX * sc + stageW)
        local topPx, botPx = offY * sc, vp.h - (offY * sc + stageH)
        local ratio = stageW / stageH
        local expectedRatio = DESIGN_W / DESIGN_H
        local uniformOk = math.abs(ratio - expectedRatio) < 1e-6
        local centeredOk = math.abs(leftPx - rightPx) < 0.01 and math.abs(topPx - botPx) < 0.01
        local fitOk = stageW <= vp.w + 0.01 and stageH <= vp.h + 0.01 and leftPx >= -0.01 and topPx >= -0.01
        local marginOk = (not vp.expectSideMargin) or (leftPx > 10 and rightPx > 10)
        local portraitLockOk = stageH > stageW
        -- 点击坐标往返校验（含 DPR）
        viewDpr, viewScale, viewOffX, viewOffY = vp.dpr, sc, offX, offY
        local px = (MUTE_BTN.x + MUTE_BTN.w / 2 + offX) * sc * vp.dpr
        local py = (MUTE_BTN.y + MUTE_BTN.h / 2 + offY) * sc * vp.dpr
        local dx, dy = toDesign(px, py)
        local hitOk = math.abs(dx - (MUTE_BTN.x + MUTE_BTN.w / 2)) < 1e-4 and math.abs(dy - (MUTE_BTN.y + MUTE_BTN.h / 2)) < 1e-4
        local allOk = uniformOk and centeredOk and fitOk and marginOk and portraitLockOk and hitOk
        table.insert(scalingRows, {
            viewport = vp.name, logical = vp.w .. "x" .. vp.h, dpr = vp.dpr,
            scale = math.floor(sc * 10000) / 10000,
            stagePx = math.floor(stageW * 10) / 10 .. "x" .. math.floor(stageH * 10) / 10,
            sideMarginPx = math.floor(leftPx * 10) / 10,
            topMarginPx = math.floor(topPx * 10) / 10,
            portraitLocked = portraitLockOk, pass = allOk
        })
        __assert("scale/" .. vp.name, allOk, scalingRows[#scalingRows])
    end
    -- 恢复初始默认坐标参数
    viewDpr, viewScale, viewOffX, viewOffY = 1, 1, 0, 0

    local passed, failed = 0, 0
    for _, r in ipairs(__A) do if r.pass then passed = passed + 1 else failed = failed + 1 end end
    local payload = {
        test = "feel-batch 20-image + 7-audio + mainstream-size scaling acceptance",
        pass = (failed == 0),
        total = #__A, passed = passed, failed = failed,
        scaling_matrix = scalingRows,
        assertions = __A,
        exported_at = os.date("%Y-%m-%dT%H:%M:%S"),
    }
    local outPath = os.getenv("ZHUBO_FEEL_OUT") or "E:/taptap/zhubo/rebuild/feel-batch/feel_batch_test.json"
    local out = File(outPath, FILE_WRITE)
    assert(out:IsOpen(), "cannot open output: " .. outPath)
    out:WriteString(cjson.encode(payload)); out:Flush(); out:Close()
    print("[FEEL_TEST] passed=" .. passed .. "/" .. #__A .. " failed=" .. failed)
end

Start = function()
    __origStart()
    __runFeelTests()
end
]]

assert(load(src .. extra, "@feel_batch_test.lua"))()
