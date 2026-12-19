local Config = {}
local cards={"might","frenzy","quickcast","finisher","reinforcements","fortitude"}
local function normalize(list,key)
    local result={}
    for i,name in pairs(list) do
        assert(type(i)=="number" and i>=1 and i%1==0 and type(name)=="string","Expected a list in "..key)
        local id=name:lower()
        assert(table.find(cards,id),"Unknown card in "..key..": "..name)
        result[i]=id
    end
    local unique={}
    for _,id in ipairs(result) do
        if not table.find(unique,id) then table.insert(unique,id) end
    end
    return unique
end
local defaults = {
    CardStrategy="Adaptive",CollectFirst={"might","frenzy","quickcast","finisher"},CardPriority=cards,
    WebhookURL="", Enabled=true, StartPaused=false, AutoEnter=true, AutoRetry=true, AutoNextWave=true, ForfeitWave=0,
    AutoPickCards=true, PreferredCard="Might", BossGuardMinHP=1e6, WaitForBossGuard=true, AutoGuards=true, AutoAbilities=true, AbilitiesOnGuardBreak=false,
    CollectChestsBeforeForfeit=true, PreserveSessionStats=true,
    CollectGemChests=true, BoostFPS=true, FPSCap=0, BlackScreenOverlay=true,
}
function Config.read(raw)
    local c=table.clone(defaults)
    for k,v in pairs(raw or {}) do
        if k=="BossGuardMinHP" and type(v)=="string" then
            local number,suffix=v:lower():match("^%s*(%d+%.?%d*)%s*([kmb]?)%s*$")
            assert(number,"BossGuardMinHP expects a number or shorthand such as 1m")
            v=tonumber(number)*(({k=1e3,m=1e6,b=1e9})[suffix] or 1)
        end
        assert(type(v)==type(defaults[k]), "Check DefenseConfig."..tostring(k))
        c[k]=v
    end
    assert(c.BossGuardMinHP>=0 and c.BossGuardMinHP<math.huge,"Invalid BossGuardMinHP")
    assert(c.FPSCap>=0 and c.FPSCap<=1000 and c.FPSCap%1==0,"Invalid FPSCap")
    assert(c.ForfeitWave>=0 and c.ForfeitWave%1==0,"ForfeitWave must be a nonnegative integer")
    c.PreferredCard=string.lower(c.PreferredCard)
    assert(table.find({"might","fortitude","quickcast","reinforcements","frenzy","finisher","auto"},c.PreferredCard),"Unknown PreferredCard")
    if raw and raw.PreferredCard and not raw.CardStrategy and not raw.CardPriority and not raw.CollectFirst then
        c.CardStrategy="Priority"
        c.CardPriority={"might","frenzy","finisher","quickcast","fortitude","reinforcements"}
        if c.PreferredCard~="auto" then table.insert(c.CardPriority,1,c.PreferredCard) end
    end
    c.CardStrategy=c.CardStrategy:lower()
    assert(c.CardStrategy=="adaptive" or c.CardStrategy=="priority","Use Adaptive or Priority for CardStrategy")
    c.CollectFirst=normalize(c.CollectFirst,"CollectFirst")
    c.CardPriority=normalize(c.CardPriority,"CardPriority")
    for _,id in ipairs(cards) do
        if not table.find(c.CardPriority,id) then table.insert(c.CardPriority,id) end
    end
    return c
end

function Config.queue(config, http, gameId, saved)
    return string.format([[
if not game:IsLoaded() then game.Loaded:Wait() end
local env=getgenv()
if game.GameId~=%d or env.AnimeChampionsDashboard or (env.NightfallRunner and not env.NightfallRunner.stopped) then return end
env.NightfallDefenseSession=%s
env.DefenseConfig=game:GetService("HttpService"):JSONDecode(%q)
loadstring(game:HttpGet("https://raw.githubusercontent.com/eduardonash/nightfall-defense/main/NightfallDefense.luau",true))()
]],gameId,saved and string.format('game:GetService("HttpService"):JSONDecode(%q)',http:JSONEncode(saved)) or "nil",http:JSONEncode(config))
end
return Config
