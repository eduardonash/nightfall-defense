local Config = {}
local defaults = {
    WebhookURL="", Enabled=true, StartPaused=false, AutoEnter=true, AutoRetry=true, AutoNextWave=true, ForfeitWave=0,
    AutoPickCards=true, PreferredCard="Might", BossGuardMinHP=1e6, WaitForBossGuard=true, AutoGuards=true, AutoAbilities=true, AbilitiesOnGuardBreak=false,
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
    return c
end

function Config.queue(config, http, gameId)
    return string.format([[
if not game:IsLoaded() then game.Loaded:Wait() end
local env=getgenv()
if game.GameId~=%d or env.AnimeChampionsDashboard or (env.NightfallRunner and not env.NightfallRunner.stopped) then return end
env.DefenseConfig=game:GetService("HttpService"):JSONDecode(%q)
loadstring(game:HttpGet("https://raw.githubusercontent.com/eduardonash/nightfall-defense/main/NightfallDefense.luau",true))()
]],gameId,http:JSONEncode(config))
end
return Config
