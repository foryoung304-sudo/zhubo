-- 《从小主播到顶流》手感批资源与音频管理器（20张插画 + 1循环BGM + 6音效 + 静音独立存键）
-- 纯呈现与听觉层，零数值改动；所有图像绘制均等比无拉伸，音频与资源加载带空安全防呆。

local cjson = require("cjson")

local M = {}

-- ============================================================================
-- 1. 20 张手感批美术台账（路径、类别、头像焦点 cy）
-- ============================================================================
M.IMAGE_SPECS = {
    -- 主播 6 表情
    streamer_normal         = { group = "streamer", label = "平常", fy = 0.42 },
    streamer_happy          = { group = "streamer", label = "开心", fy = 0.42 },
    streamer_panic          = { group = "streamer", label = "慌张", fy = 0.42 },
    streamer_tired          = { group = "streamer", label = "疲惫", fy = 0.42 },
    streamer_aggrieved      = { group = "streamer", label = "委屈", fy = 0.42 },
    streamer_focused        = { group = "streamer", label = "专注", fy = 0.42 },
    -- 房间背景 3 时段
    room_day                = { group = "room",     label = "白天", fy = 0.50 },
    room_night              = { group = "room",     label = "夜晚", fy = 0.50 },
    room_late_night         = { group = "room",     label = "深夜", fy = 0.50 },
    -- 第一章关键事件插图 2
    event_genre_choice      = { group = "event",    label = "开局流派三选", fy = 0.50 },
    event_chapter_end       = { group = "event",    label = "章末结算", fy = 0.50 },
    -- NPC 头像 9
    npc_top_supporter       = { group = "npc",      label = "榜一大哥", fy = 0.30, color = { 251, 191, 36 } },
    npc_guild_ops           = { group = "npc",      label = "公会运营", fy = 0.29, color = { 56, 189, 248 } },
    npc_pk_rival            = { group = "npc",      label = "PK对手",   fy = 0.35, color = { 192, 132, 252 } },
    npc_streamer_friend     = { group = "npc",      label = "同行好友", fy = 0.38, color = { 244, 114, 182 } },
    npc_business_contact    = { group = "npc",      label = "商务对接", fy = 0.33, color = { 52, 211, 153 } },
    npc_hater_leader        = { group = "npc",      label = "黑粉头子", fy = 0.35, color = { 248, 113, 113 } },
    npc_romance_peer        = { group = "npc",      label = "人气搭档", fy = 0.35, color = { 251, 113, 133 } },
    npc_romance_old_friend  = { group = "npc",      label = "老粉发小", fy = 0.35, color = { 96, 165, 250 } },
    npc_romance_bad_type    = { group = "npc",      label = "话题前任", fy = 0.37, color = { 168, 85, 247 } },
}

M.NPC_ORDER = {
    "npc_top_supporter",
    "npc_streamer_friend",
    "npc_romance_peer",
    "npc_romance_old_friend",
    "npc_pk_rival",
    "npc_guild_ops",
    "npc_business_contact",
    "npc_hater_leader",
    "npc_romance_bad_type",
}

local imgCache = {}
local imgSizes = {}
local boundCtx = nil

local function resolveImagePath(name)
    return "assets/images/" .. name .. ".jpg"
end

function M.setContext(ctx)
    if boundCtx ~= ctx then
        boundCtx = ctx
        imgCache = {}
        imgSizes = {}
    end
end

function M.getImage(ctx, name)
    ctx = ctx or boundCtx
    if not ctx or not name or not nvgCreateImage then return 0, 0, 0 end
    if imgCache[name] ~= nil then
        local sz = imgSizes[name]
        return imgCache[name], sz and sz[1] or 0, sz and sz[2] or 0
    end
    local path = resolveImagePath(name)
    local id = nvgCreateImage(ctx, path, 0) or 0
    if id > 0 then
        local w, h = 1120, 2240
        if nvgImageSize then
            local iw, ih = nvgImageSize(ctx, id)
            if iw and ih and iw > 0 and ih > 0 then w, h = iw, ih end
        end
        imgCache[name] = id
        imgSizes[name] = { w, h }
        return id, w, h
    else
        imgCache[name] = 0
        imgSizes[name] = { 0, 0 }
        return 0, 0, 0
    end
end

function M.preloadAll(ctx)
    ctx = ctx or boundCtx
    local okCount, missing = 0, {}
    for name, _ in pairs(M.IMAGE_SPECS) do
        local id = M.getImage(ctx, name)
        if id > 0 then okCount = okCount + 1 else table.insert(missing, name) end
    end
    table.sort(missing)
    return okCount, missing
end

-- 等比铺满（cover），绝不拉伸变形
function M.drawCover(ctx, name, x, y, w, h, alpha, anchorY)
    local id, iw, ih = M.getImage(ctx, name)
    if id <= 0 or iw <= 0 or ih <= 0 then return false end
    local sc = math.max(w / iw, h / ih)
    local dw, dh = iw * sc, ih * sc
    local ox = x + (w - dw) * 0.5
    local ay = anchorY or 0.5
    local oy = y + (h - dh) * ay
    nvgSave(ctx)
    nvgIntersectScissor(ctx, x, y, w, h)
    local paint = nvgImagePattern(ctx, ox, oy, dw, dh, 0, id, alpha or 1.0)
    nvgBeginPath(ctx)
    nvgRect(ctx, x, y, w, h)
    nvgFillPaint(ctx, paint)
    nvgFill(ctx)
    nvgRestore(ctx)
    return true
end

-- 等比完整显示（contain），绝不裁剪或拉伸
function M.drawContain(ctx, name, x, y, w, h, alpha, rad)
    local id, iw, ih = M.getImage(ctx, name)
    if id <= 0 or iw <= 0 or ih <= 0 then return false end
    local sc = math.min(w / iw, h / ih)
    local dw, dh = iw * sc, ih * sc
    local ox = x + (w - dw) * 0.5
    local oy = y + (h - dh) * 0.5
    local paint = nvgImagePattern(ctx, ox, oy, dw, dh, 0, id, alpha or 1.0)
    nvgBeginPath(ctx)
    if rad and rad > 0 then
        nvgRoundedRect(ctx, ox, oy, dw, dh, rad)
    else
        nvgRect(ctx, ox, oy, dw, dh)
    end
    nvgFillPaint(ctx, paint)
    nvgFill(ctx)
    return true
end

-- 圆角矩形等比裁切（cover）
function M.drawRoundedCover(ctx, name, x, y, w, h, rad, alpha, anchorY)
    local id, iw, ih = M.getImage(ctx, name)
    if id <= 0 or iw <= 0 or ih <= 0 then return false end
    local sc = math.max(w / iw, h / ih)
    local dw, dh = iw * sc, ih * sc
    local ox = x + (w - dw) * 0.5
    local ay = anchorY or 0.35
    local oy = y + (h - dh) * ay
    local paint = nvgImagePattern(ctx, ox, oy, dw, dh, 0, id, alpha or 1.0)
    nvgBeginPath(ctx)
    nvgRoundedRect(ctx, x, y, w, h, rad or 10)
    nvgFillPaint(ctx, paint)
    nvgFill(ctx)
    return true
end

-- 圆形头像（围绕人脸焦点等比放大居中，绝不拉伸）
function M.drawAvatarCircle(ctx, name, cx, cy, r, borderR, borderG, borderB, borderA, zoom)
    local id, iw, ih = M.getImage(ctx, name)
    if id <= 0 or iw <= 0 or ih <= 0 then return false end
    local spec = M.IMAGE_SPECS[name]
    local fy = (spec and spec.fy) or 0.35
    local diam = r * 2
    local sc = (diam / iw) * (zoom or 1.55)
    local dw, dh = iw * sc, ih * sc
    local ox = cx - 0.5 * dw
    local oy = cy - fy * dh
    local paint = nvgImagePattern(ctx, ox, oy, dw, dh, 0, id, 1.0)
    nvgBeginPath(ctx)
    nvgCircle(ctx, cx, cy, r)
    nvgFillPaint(ctx, paint)
    nvgFill(ctx)
    if borderR then
        nvgBeginPath(ctx)
        nvgCircle(ctx, cx, cy, r)
        nvgStrokeColor(ctx, nvgRGBA(borderR, borderG or 255, borderB or 255, borderA or 230))
        nvgStrokeWidth(ctx, 1.8)
        nvgStroke(ctx)
    end
    return true
end

-- ============================================================================
-- 2. 状态映射（纯呈现映射，不新增任何玩法数值）
-- ============================================================================
function M.resolveRoomBg(gs)
    local slot = gs and gs.schedule and gs.schedule.timeSlot or "slot_prime"
    if slot == "slot_morning" or slot == "slot_noon" or slot == "slot_afternoon" then
        return "room_day"
    elseif slot == "slot_night" then
        return "room_late_night"
    end
    return "room_night"
end

function M.roomLabel(roomKey)
    local spec = M.IMAGE_SPECS[roomKey]
    return spec and spec.label or "夜晚"
end

local CARD_EXPR_HINTS = {
    ["C1-M01"] = "streamer_focused",
    ["C1-M02"] = "streamer_aggrieved",
    ["C1-M03"] = "streamer_focused",
    ["C1-M04"] = "streamer_happy",
    ["C1-M05"] = "streamer_aggrieved",
    ["C1-M06"] = "streamer_panic",
    ["C1-M07"] = "streamer_panic",
    ["C1-M08"] = "streamer_aggrieved",
    ["C1-M09"] = "streamer_focused",
    ["C1-M10"] = "streamer_tired",
    ["C1-S01"] = "streamer_happy",
    ["C1-S04"] = "streamer_panic",
    ["C1-S07"] = "streamer_aggrieved",
    ["C1-S09"] = "streamer_panic",
    ["C1-S11"] = "streamer_panic",
    ["C1-S12"] = "streamer_panic",
    ["C1-S15"] = "streamer_panic",
    ["C1-S16"] = "streamer_aggrieved",
    ["C1-S17"] = "streamer_tired",
    ["C1-S19"] = "streamer_happy",
}

function M.resolveStreamerExpression(gs, runner, overrideExpr, overrideT, inputFocused)
    if overrideExpr and (overrideT or 0) > 0 and M.IMAGE_SPECS[overrideExpr] then
        return overrideExpr
    end
    if gs and gs.screen == "Screen-06" then return "streamer_aggrieved" end
    if gs and gs.screen == "Screen-07" then return "streamer_happy" end
    if gs and gs.timingInstance and gs.timingInstance.active and not gs.timingInstance.isResolved then
        return "streamer_focused"
    end
    if gs and gs.inspectInstance and gs.inspectInstance.active then
        return "streamer_focused"
    end
    if inputFocused then return "streamer_focused" end
    if runner and runner.state == "active" and gs and gs.currentCard then
        if (runner.timeLeft or 30) <= 8 then return "streamer_panic" end
        local hint = CARD_EXPR_HINTS[gs.currentCard.card_id]
        if hint then return hint end
    end
    local fd = gs and gs.fiveDim or {}
    if (fd.stamina or 80) <= 35 then return "streamer_tired" end
    if (gs and gs.haterPct or 0) >= 35 then return "streamer_panic" end
    if (fd.rep or 60) <= 25 then return "streamer_aggrieved" end
    if (fd.heat or 100) >= 140 then return "streamer_happy" end
    return "streamer_normal"
end

function M.resolveEventArt(card, screen)
    if screen == "Screen-05" then return "event_chapter_end" end
    if card and card.card_id == "C1-M01" then return "event_genre_choice" end
    return nil
end

-- 卡牌 → 对应 NPC（覆盖全部 9 位 NPC）
local CARD_NPC_MAP = {
    -- 榜一大哥
    ["C1-M04"] = "npc_top_supporter", ["C1-M05"] = "npc_top_supporter",
    ["C2-S04"] = "npc_top_supporter", ["C3-M01"] = "npc_top_supporter",
    ["C3-M06"] = "npc_top_supporter", ["X-MODE-10"] = "npc_top_supporter",
    ["X-ATTR-06"] = "npc_top_supporter",
    -- 公会运营
    ["C1-M09"] = "npc_guild_ops", ["C2-M01"] = "npc_guild_ops",
    ["C2-M02"] = "npc_guild_ops", ["C2-M04"] = "npc_guild_ops",
    ["C2-M06"] = "npc_guild_ops", ["C3-M08"] = "npc_guild_ops",
    ["C4-M11"] = "npc_guild_ops", ["C5-M03"] = "npc_guild_ops",
    ["C5-M05"] = "npc_guild_ops",
    -- PK 对手
    ["C1-S08"] = "npc_pk_rival", ["C2-M09"] = "npc_pk_rival",
    ["C2-M10"] = "npc_pk_rival", ["C2-S15"] = "npc_pk_rival",
    ["C3-M02"] = "npc_pk_rival", ["C4-S14"] = "npc_pk_rival",
    ["C5-S14"] = "npc_pk_rival", ["C6-M05"] = "npc_pk_rival",
    ["C6-S06"] = "npc_pk_rival",
    -- 同行好友
    ["C1-M02"] = "npc_streamer_friend", ["C1-S14"] = "npc_streamer_friend",
    ["C1-S19"] = "npc_streamer_friend", ["C2-M05"] = "npc_streamer_friend",
    ["C4-M04"] = "npc_streamer_friend", ["C4-M07"] = "npc_streamer_friend",
    ["C5-M01"] = "npc_streamer_friend", ["C6-M04"] = "npc_streamer_friend",
    ["C6-S18"] = "npc_streamer_friend",
    -- 商务对接
    ["C1-S10"] = "npc_business_contact", ["C3-M07"] = "npc_business_contact",
    ["C3-S18"] = "npc_business_contact", ["C4-M01"] = "npc_business_contact",
    ["C4-M02"] = "npc_business_contact", ["C4-M05"] = "npc_business_contact",
    ["C5-M07"] = "npc_business_contact", ["C6-S17"] = "npc_business_contact",
    ["X-MODE-07"] = "npc_business_contact",
    -- 黑粉头子
    ["C1-M06"] = "npc_hater_leader", ["C1-M07"] = "npc_hater_leader",
    ["C1-M08"] = "npc_hater_leader", ["C4-S10"] = "npc_hater_leader",
    ["X-ATTR-04"] = "npc_hater_leader", ["X-ATTR-08"] = "npc_hater_leader",
    ["X-EGG-04"] = "npc_hater_leader",
    -- 人气搭档 / 颜粉线
    ["C1-M03"] = "npc_romance_peer", ["C1-S17"] = "npc_romance_peer",
    ["C2-M08"] = "npc_romance_peer", ["C4-M10"] = "npc_romance_peer",
    -- 老粉 / 发小
    ["C1-M10"] = "npc_romance_old_friend", ["C1-S05"] = "npc_romance_old_friend",
    ["C1-S07"] = "npc_romance_old_friend", ["C1-S18"] = "npc_romance_old_friend",
    ["C5-M10"] = "npc_romance_old_friend",
    -- 话题前任 / 节奏带头
    ["C1-S03"] = "npc_romance_bad_type", ["C1-S15"] = "npc_romance_bad_type",
    ["C3-M05"] = "npc_romance_bad_type", ["C4-M08"] = "npc_romance_bad_type",
    ["C5-M12"] = "npc_romance_bad_type",
}

local SPEAKER_NPC_EXACT = {
    ["榜一大哥"] = "npc_top_supporter", ["夜航船"] = "npc_top_supporter", ["榜二不服气"] = "npc_top_supporter",
    ["老干部喝茶"] = "npc_top_supporter",
    ["运营"] = "npc_guild_ops", ["数据党"] = "npc_guild_ops", ["分析师"] = "npc_guild_ops",
    ["投流派"] = "npc_guild_ops", ["系统机器人"] = "npc_guild_ops", ["弹幕机器人"] = "npc_guild_ops",
    ["连麦对手"] = "npc_pk_rival", ["电竞少年"] = "npc_pk_rival", ["技术宅"] = "npc_pk_rival",
    ["操作怪本怪"] = "npc_pk_rival", ["卷王"] = "npc_pk_rival",
    ["隔壁老粉"] = "npc_streamer_friend", ["暖心派"] = "npc_streamer_friend", ["星野酱"] = "npc_streamer_friend",
    ["奶茶三分糖"] = "npc_streamer_friend", ["声控晚期"] = "npc_streamer_friend", ["才艺粉"] = "npc_streamer_friend",
    ["带货新人"] = "npc_business_contact", ["带货鬼才"] = "npc_business_contact", ["带货粉"] = "npc_business_contact",
    ["外卖小哥"] = "npc_business_contact", ["打工人"] = "npc_business_contact", ["实在人"] = "npc_business_contact",
    ["专治各种不服"] = "npc_hater_leader", ["键盘侠"] = "npc_hater_leader", ["室友隔壁"] = "npc_hater_leader",
    ["颜粉"] = "npc_romance_peer", ["颜狗本狗"] = "npc_romance_peer", ["科技派"] = "npc_romance_peer",
    ["截图党"] = "npc_romance_peer", ["镜头党"] = "npc_romance_peer",
    ["老粉"] = "npc_romance_old_friend", ["老观众"] = "npc_romance_old_friend", ["学生党"] = "npc_romance_old_friend",
    ["宿舍党"] = "npc_romance_old_friend", ["早八人"] = "npc_romance_old_friend", ["学霸"] = "npc_romance_old_friend",
    ["补考人"] = "npc_romance_old_friend", ["高数不上头"] = "npc_romance_old_friend", ["深夜连麦"] = "npc_romance_old_friend",
    ["乐子人"] = "npc_romance_bad_type", ["乐子神"] = "npc_romance_bad_type", ["整活派"] = "npc_romance_bad_type",
    ["吃瓜群众"] = "npc_romance_bad_type", ["吃瓜前线"] = "npc_romance_bad_type", ["起哄"] = "npc_romance_bad_type",
}

local SEG_NPC_MAP = {
    ["大哥"]   = "npc_top_supporter",
    ["颜粉"]   = "npc_romance_peer",
    ["声控粉"] = "npc_streamer_friend",
    ["技术粉"] = "npc_pk_rival",
    ["乐子人"] = "npc_romance_bad_type",
    ["学生粉"] = "npc_romance_old_friend",
}

function M.resolveNpcForCard(card)
    if not card then return nil end
    local id = card.card_id
    if CARD_NPC_MAP[id] then return CARD_NPC_MAP[id] end
    local text = (card.title or "") .. (card.context_text or card.context or "")
    if text:find("大哥") or text:find("榜一") then return "npc_top_supporter" end
    if text:find("公会") or text:find("运营") then return "npc_guild_ops" end
    if text:find("PK") or text:find("连麦") or text:find("对家") then return "npc_pk_rival" end
    if text:find("黑粉") or text:find("恶评") or text:find("水军") then return "npc_hater_leader" end
    if text:find("带货") or text:find("商务") or text:find("品牌") then return "npc_business_contact" end
    if text:find("前任") then return "npc_romance_bad_type" end
    if text:find("好友") or text:find("同行") then return "npc_streamer_friend" end
    return nil
end

function M.resolveNpcForSpeaker(name, kind, seg)
    if kind == "player" then return nil end
    if kind == "hater" then return "npc_hater_leader" end
    if name and SPEAKER_NPC_EXACT[name] then return SPEAKER_NPC_EXACT[name] end
    if kind == "gift" then return "npc_top_supporter" end
    if seg and SEG_NPC_MAP[seg] then return SEG_NPC_MAP[seg] end
    return nil
end

-- ============================================================================
-- 3. 音频系统（1 循环 BGM + 6 音效 + 静音开关 + 独立存键 zhubo_audio_prefs.json）
-- ============================================================================
M.AUDIO_FILES = {
    bgm          = "assets/audio/bgm_live_lofi.ogg",
    click        = "assets/audio/sfx_click.ogg",
    send         = "assets/audio/sfx_send.ogg",
    gift_small   = "assets/audio/sfx_gift_small.ogg",
    gift_big     = "assets/audio/sfx_gift_big.ogg",
    timing_sweet = "assets/audio/sfx_timing_sweet.ogg",
    settle       = "assets/audio/sfx_settle.ogg",
}

local SFX_GAIN = {
    click        = 0.55,
    send         = 0.65,
    gift_small   = 0.48,
    gift_big     = 0.72,
    timing_sweet = 0.75,
    settle       = 0.70,
}

local PREFS_PATH = "zhubo_audio_prefs.json"
local audioState = {
    initialized = false,
    muted = false,
    bgmScene = nil,
    bgmSource = nil,
    sfxSources = {},
    sfxCursor = 1,
    sounds = {},
    bgmTargetGain = 0.28,
    bgmStarted = false,
    playedCounts = {},
}

local function loadAudioPrefs()
    local fh = io.open(PREFS_PATH, "rb")
    if fh then
        local raw = fh:read("*a")
        fh:close()
        local ok, parsed = pcall(cjson.decode, raw)
        if ok and type(parsed) == "table" and type(parsed.audio_muted) == "boolean" then
            audioState.muted = parsed.audio_muted
        end
    end
end

local function saveAudioPrefs()
    local fh = io.open(PREFS_PATH, "wb")
    if fh then
        fh:write(cjson.encode({ audio_muted = audioState.muted }))
        fh:close()
    end
end

local function applyAudioGain()
    local a = (GetAudio and GetAudio()) or audio
    if a and a.SetMasterGain then
        local g = audioState.muted and 0.0 or 1.0
        pcall(function()
            a:SetMasterGain("Music", g)
            a:SetMasterGain("Effect", g)
        end)
    end
    if audioState.bgmSource then
        pcall(function()
            audioState.bgmSource:SetGain(audioState.muted and 0.0 or audioState.bgmTargetGain)
        end)
    end
end

function M.initAudio()
    if audioState.initialized then return end
    audioState.initialized = true
    loadAudioPrefs()
    local ok = pcall(function()
        local cache = (GetCache and GetCache()) or cache
        if not cache or not Scene then return end
        audioState.bgmScene = Scene()
        local root = audioState.bgmScene:CreateChild("AudioRoot")
        audioState.bgmSource = root:CreateComponent("SoundSource")
        audioState.bgmSource:SetSoundType("Music")
        audioState.sfxSources = {}
        for i = 1, 6 do
            local s = root:CreateComponent("SoundSource")
            s:SetSoundType("Effect")
            table.insert(audioState.sfxSources, s)
        end
        for key, rel in pairs(M.AUDIO_FILES) do
            local snd = cache:GetResource("Sound", rel)
            if snd then
                if key == "bgm" then snd:SetLooped(true) end
                audioState.sounds[key] = snd
            end
        end
        if audioState.sounds.bgm and audioState.bgmSource then
            audioState.bgmSource:SetGain(audioState.muted and 0.0 or audioState.bgmTargetGain)
            audioState.bgmSource:Play(audioState.sounds.bgm)
            audioState.bgmStarted = true
        end
    end)
    if ok then applyAudioGain() end
end

function M.updateBgmForScreen(screen)
    if not audioState.initialized then return end
    if screen == "Screen-03" then
        audioState.bgmTargetGain = 0.36
    elseif screen == "Screen-05" or screen == "Screen-06" or screen == "Screen-07" or screen == "Screen-08" then
        -- 结算/结局屏同曲低音量复用
        audioState.bgmTargetGain = 0.18
    else
        audioState.bgmTargetGain = 0.26
    end
    if audioState.bgmSource then
        pcall(function()
            audioState.bgmSource:SetGain(audioState.muted and 0.0 or audioState.bgmTargetGain)
        end)
    end
end

function M.playSfx(key)
    audioState.playedCounts[key] = (audioState.playedCounts[key] or 0) + 1
    if audioState.muted or not audioState.initialized then return false end
    local snd = audioState.sounds[key]
    local pool = audioState.sfxSources
    if not snd or not pool or #pool == 0 then return false end
    local src = pool[audioState.sfxCursor]
    audioState.sfxCursor = (audioState.sfxCursor % #pool) + 1
    pcall(function()
        src:SetGain(SFX_GAIN[key] or 0.6)
        src:Play(snd)
    end)
    return true
end

function M.isMuted()
    return audioState.muted
end

function M.setMuted(flag, persist)
    audioState.muted = flag and true or false
    applyAudioGain()
    if persist ~= false then saveAudioPrefs() end
    return audioState.muted
end

function M.toggleMute()
    M.setMuted(not audioState.muted, true)
    if not audioState.muted then M.playSfx("click") end
    return audioState.muted
end

function M.getAudioDiagnostics()
    local loaded = {}
    local count = 0
    for k, snd in pairs(audioState.sounds) do
        loaded[k] = (snd ~= nil)
        if snd ~= nil then count = count + 1 end
    end
    return {
        initialized = audioState.initialized,
        muted = audioState.muted,
        bgmStarted = audioState.bgmStarted,
        bgmTargetGain = audioState.bgmTargetGain,
        loadedCount = count,
        loaded = loaded,
        playedCounts = audioState.playedCounts,
    }
end

return M
