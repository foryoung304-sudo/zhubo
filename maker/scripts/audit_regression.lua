-- 2026-12-09 审计回归：加载真实客户端，驱动真实菜单回调；不改玩家存档。
local f = File("scripts/main.lua", FILE_READ)
assert(f:IsOpen(), "main.lua missing")
local src = f:ReadString()
f:Close()
local extra = [=[
;Start = function()
    local function json(name)
        local f = File("assets/data/" .. name, FILE_READ)
        assert(f:IsOpen(), name)
        local value = cjson.decode(f:ReadString()); f:Close(); return value
    end
    cardsData = json("cards.json"); configData = json("config_and_screens.json")
    endingsData = json("endings_and_talents.json"); stateDict = json("state_dictionary.json")
    localSave = {unlocked_endings={}, unlocked_talents={}, total_runs=0, cleared_runs=0}
    -- Only drawing is stubbed. The production menu layout, callbacks and engine execute unchanged.
    for _, key in ipairs({"nvgBeginPath","nvgRoundedRect","nvgFillColor","nvgFill","nvgRect"}) do _G[key]=function() end end
    _G.nvgRGBA=function() return 0 end
    local texts = {}
    drawText = function(x,y,value,...) table.insert(texts,tostring(value)) end
    local rows = {}
    local function test(name, fn)
        local ok, err = pcall(fn)
        table.insert(rows, {name=name, pass=ok, detail=ok and "" or tostring(err)})
    end
    local function expect(value, msg) assert(value, msg or "unexpected result") end
    local function contains(value) return string.find(table.concat(texts,"\n"),value,1,true) ~= nil end
    local function render(fn) texts={}; clearButtons(); fn() end
    local function click(fn,id) render(fn); expect(clickButtonById(id), "missing button "..id) end
    local function card(delta, effects)
        effects = effects or {}; effects.delta_five_dim = delta or {}
        return {card_id="AUDIT", mode_tags={"全模式"}, options={{opt_key="A", effects=effects}}}
    end
    local function setup(c, chapter)
        resetGameState(); gameState.screen="Screen-03"; gameState.currentChapter=chapter or 1
        gameState.chapterQueue={c,card()}; gameState.currentCard=c; gameState.currentCardIndex=1
    end
    local function ending(id)
        expect(gameState.triggeredEnding==id, "expected "..tostring(id)..", got "..tostring(gameState.triggeredEnding))
        expect(gameState.isDead and gameState.screen=="Screen-06", "death must stop on Screen-06")
    end
    for _, ch in ipairs({1,2,6}) do
        for _, case in ipairs({
            {key="stamina",before=1,delta=-1,id="D01"},
            {key="wallet",before=1,delta=-1,id="D02"},
            {key="rep",before=-19,delta=-1,id="D03"},
            {key="heat",before=1,delta=-1,id="D04"},
        }) do
            test("death/ch"..ch.."/"..case.id,function()
                setup(card({[case.key]=case.delta}),ch); gameState.fiveDim[case.key]=case.before
                selectCardOption("A"); ending(case.id); expect(gameState.currentCardIndex==1,"dead card advanced")
            end)
        end
    end
    for _, rep in ipairs({0,-1,-19}) do
        test("death/rep_survives_"..rep,function()
            setup(card({rep=-1})); gameState.fiveDim.rep=rep+1; selectCardOption("A")
            expect(not gameState.isDead and gameState.fiveDim.rep==rep,"premature death or wrong clamp")
        end)
    end
    test("death/rep_lower_bound",function()
        setup(card({rep=-200})); selectCardOption("A"); ending("D03")
        expect(gameState.fiveDim.rep==-100,"rep range must remain -100..100")
    end)
    for _, mind in ipairs({7,8}) do
        test("death/haters100_mind"..mind,function()
            setup(card({hater_pct=1})); gameState.haterPct=99; gameState.attributes["心态"]=mind
            selectCardOption("A")
            if mind<8 then ending("D05") else expect(not gameState.isDead,"mind 8 must survive") end
        end)
    end
    test("death/haters99",function()
        setup(card({hater_pct=1})); gameState.haterPct=98; selectCardOption("A")
        expect(not gameState.isDead,"99% must survive")
    end)
    for _, id in ipairs({"D12","D13"}) do
        test("death/special_priority_"..id,function()
            setup(card({wallet=-5000},{ending_triggers={id}})); selectCardOption("A"); ending(id)
        end)
    end
    test("death/offstream_private_work",function()
        resetGameState(); gameState.screen="Screen-04"; gameState.fiveDim.stamina=20
        local fans=gameState.fiveDim.fans
        click(renderScreen04,"btn_act_4"); ending("D01")
        expect(gameState.fiveDim.fans==fans,"death received stage rewards")
    end)
    test("death/offstream_wallet_zero",function()
        resetGameState(); gameState.screen="Screen-04"; gameState.fiveDim.wallet=3000
        click(renderScreen04,"btn_act_8"); ending("D02")
    end)
    test("death/settlement_heat_decay",function()
        resetGameState(); gameState.fiveDim.heat=15; gameState.fiveDim.fans=10000000
        settleCurrentChapter(false); ending("D04")
    end)
    test("death/already_landed_is_locked",function()
        resetGameState(); gameState.triggeredEnding="H01"; gameState.isCleared=true; gameState.screen="Screen-07"
        gameState.fiveDim.stamina=0; settleCurrentChapter(false)
        expect(gameState.triggeredEnding=="H01" and gameState.screen=="Screen-07","landed ending changed")
    end)
    test("gallery/all_26_deaths",function()
        resetGameState(); click(renderScreen09,"tab_death")
        local seen={}; local count=0
        for page=1,4 do
            render(renderScreen09)
            for _,s in ipairs(texts) do local id=s:match("^(D%d%d):"); if id and not seen[id] then seen[id]=true; count=count+1 end end
            if count==26 then break end
            expect(clickButtonById("gallery_next"),"missing next page")
        end
        expect(count==26,"only "..count.." deaths accessible")
        for i=1,26 do expect(seen[string.format("D%02d",i)],"missing death "..i) end
        render(renderScreen09); expect(not clickButtonById("gallery_next"),"last page overran")
        click(renderScreen09,"gallery_prev"); render(renderScreen09); expect(contains("D01:"),"previous page failed")
        click(renderScreen09,"tab_hidden"); render(renderScreen09); expect(contains("H01:"),"category did not reset page")
    end)
    test("gallery/all_50_and_page_bounds",function()
        resetGameState(); gameState.galleryTab="all"; local seen={}; local count=0
        for page=1,4 do
            render(renderScreen09)
            for _,s in ipairs(texts) do local id=s:match("^([MDH]%d%d):"); if id and not seen[id] then seen[id]=true; count=count+1 end end
            if page<4 then expect(clickButtonById("gallery_next"),"all missing next") end
        end
        expect(count==50,"only "..count.." total endings accessible")
        gameState.galleryPage=999; render(renderScreen09); expect(contains("H12:"),"page not clamped to last")
        gameState.galleryPage=-2; render(renderScreen09); expect(contains("M01:"),"page not clamped to first")
    end)
    for _, info in ipairs(endingsData.endings) do
        test("copy/"..info.ending_id,function()
            resetGameState(); gameState.triggeredEnding=info.ending_id
            local kind=info.ending_id:sub(1,1)
            gameState.isDead=kind=="D"; gameState.isCleared=kind~="D"
            render(kind=="D" and renderScreen06 or renderScreen07)
            expect(contains(info.name),"wrong ending name")
            expect(not contains("六章通关大圆满") and not contains("历经六章"),"false six-chapter claim")
            if kind=="H" then expect(contains("隐藏结局"),"hidden ending called main") end
            if kind=="M" then expect(contains("生涯结局"),"main ending category missing") end
            render(renderScreen08)
            expect(contains(info.name),"wrong share card name")
            expect(contains(info.life_quote:sub(1,48)),"wrong share card quote")
            expect(not contains("年度风云人物证书"),"death/hidden incorrectly crowned")
        end)
    end
    test("date/copy_matches_frozen_spec",function()
        resetGameState(); gameState.screen="Screen-04"; gameState.fiveDim.fans=100000
        render(renderScreen04); expect(not contains("状态 +10，情商 +1"),"unspecified attribute promised")
        local emotion=gameState.attributes["情商"]; local stamina=gameState.fiveDim.stamina
        expect(clickButtonById("btn_act_7"),"date missing")
        expect(gameState.attributes["情商"]==emotion and gameState.fiveDim.stamina==stamina+10,"date changed frozen effect")
    end)
    test("rollback/new_keys_and_card_position",function()
        local c=card({}, {state_writes={"Flag_审计新增 = 1"}}); setup(c); selectCardOption("A")
        expect(rollbackSnapshot(),"valid snapshot rejected")
        expect(gameState.variables["Flag_审计新增"]==nil,"post-snapshot key survived")
        expect(gameState.currentCardIndex==1 and gameState.currentCard==c,"card position not restored")
        expect(not rollbackSnapshot(),"snapshot replay allowed")
    end)
    test("rollback/reset_and_cross_chapter",function()
        setup(card()); takeSnapshot(); resetGameState(); expect(not rollbackSnapshot(),"previous run snapshot survived")
        setup(card()); takeSnapshot(); gameState.currentChapter=2
        expect(not rollbackSnapshot(),"cross-chapter snapshot accepted")
    end)
    test("rollback/malformed_snapshot",function()
        resetGameState(); gameState.snapshot={}; expect(not rollbackSnapshot(),"malformed snapshot accepted")
        render(renderScreen06); expect(not clickButtonById("btn_revive_ad"),"invalid snapshot consumed revive")
        expect(gameState.adUsage.reviveOrRepick==0,"failed revive charged")
    end)
    test("rollback/invalid_card_position",function()
        for _,index in ipairs({0,999,1.5}) do
            setup(card()); takeSnapshot(); gameState.snapshot.cardIndex=index
            expect(not rollbackSnapshot(),"invalid card position accepted")
        end
        setup(card()); takeSnapshot(); gameState.chapterQueue[1]={card_id="REPLACED"}
        expect(not rollbackSnapshot(),"replaced queue accepted")
    end)
    test("rollback/real_death_button_once",function()
        setup(card({stamina=-80})); selectCardOption("A"); ending("D01")
        render(renderScreen06); local callback
        for _,button in ipairs(clickableButtons) do if button.id=="btn_revive_ad" then callback=button.onClick end end
        expect(callback,"revive button missing"); callback(); callback()
        expect(gameState.adUsage.reviveOrRepick==1 and not gameState.isDead,"revive repeated or failed")
        expect(gameState.fiveDim.stamina==80 and gameState.currentCardIndex==1,"revive did not restore precard state")
    end)
    test("rollback/stale_button_cannot_touch_new_run",function()
        setup(card({stamina=-80})); selectCardOption("A"); render(renderScreen06); local callback
        for _,button in ipairs(clickableButtons) do if button.id=="btn_revive_ad" then callback=button.onClick end end
        expect(callback,"old revive missing")
        setup(card({stamina=-80})); selectCardOption("A"); local snapshot=gameState.snapshot
        callback()
        expect(gameState.isDead and gameState.snapshot==snapshot and gameState.adUsage.reviveOrRepick==0,"stale callback crossed run")
    end)
    test("points/unspent_warning_and_explicit_continue",function()
        resetGameState(); click(renderScreen01,"attr_minus_颜值"); click(renderScreen01,"btn_start_schedule")
        expect(gameState.screen=="Screen-01","unspent points silently skipped")
        render(renderScreen01); expect(contains("还有 1 点未分配"),"warning missing")
        expect(clickButtonById("btn_start_schedule"),"confirm missing"); expect(gameState.screen=="Screen-02","explicit continue blocked")
    end)
    test("points/spend_then_continue",function()
        resetGameState(); click(renderScreen01,"attr_minus_颜值"); click(renderScreen01,"btn_start_schedule")
        click(renderScreen01,"attr_plus_才艺"); click(renderScreen01,"btn_start_schedule")
        expect(gameState.screen=="Screen-02" and gameState.remainingBasePoints==0,"spending points failed")
    end)
    local passed=0; for _,r in ipairs(rows) do if r.pass then passed=passed+1 end end
    local payload={total=#rows,passed=passed,failed=#rows-passed,assertions=rows}
    local out=File(os.getenv("ZHUBO_TEST_OUT") or "audit_regression_result.json",FILE_WRITE)
    assert(out:IsOpen(),"test output unavailable"); out:WriteString(cjson.encode(payload)); out:Flush(); out:Close()
end
]=]
assert(load(src .. extra,"@audit-regression-main.lua"))()
