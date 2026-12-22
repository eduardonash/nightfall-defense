getgenv().DefenseConfig = {
    Enabled = true,                  -- false stops Nightfall Defense
    AutoReconnect = true,          -- Rejoin the overworld on disconnect 266 or 277.
    ReconnectDelay = 10,           -- Seconds before trying (1-120).
    MaxReconnectAttempts = 5,      -- 1-10 per disconnected client.
    StartPaused = false,             -- wait for Start before entering or fighting
    AutoEnter = true,                -- solo or ready your existing Defense lobby
    AutoRetry = true,
    ForfeitWave = 25,                -- 0 disables early forfeits
    CollectChestsBeforeForfeit = true, -- Wait for all 3 at wave 25 or both at wave 20.
    StopAfterDailyRuns = false,      -- Pause after the last full-reward run.
    FarmAfterDailyRuns = "Off",      -- Off or an unlocked world. Overrides daily pause.
    -- Ant Invasion, Curse City, Desert Race, Pirate Town, Land of Ninjas, Blue Planet
    PreserveSessionStats = true,     -- keep overlay and webhook totals across teleports
    AutoNextWave = true,             -- wait for threats, chests and drafts
    AutoPickCards = true,
    CardStrategy = "Adaptive",       -- Adaptive or Priority
    CollectFirst = {"Might", "Frenzy", "Quickcast", "Finisher"},
    CardPriority = {"Might", "Frenzy", "Quickcast", "Finisher", "Reinforcements", "Fortitude"},
    BossPriority = true,            -- Gem Chests, bosses, elites, then nearest crystal threats
    AutoGuards = true,              -- place the best available reserves at outposts
    AutoAbilities = true,
    AbilitiesOnGuardBreak = false,
    CollectGemChests = true,         -- attack Gem Chests before enemies
    BoostFPS = true,
    FPSCap = 0,                      -- 0 leaves the frame limit alone
    BlackScreenOverlay = true,
    WebhookURL = "",                 -- optional Discord webhook. Keep your URL private.
}
loadstring(game:HttpGet("https://raw.githubusercontent.com/eduardonash/nightfall-defense/main/NightfallDefense.luau", true))()
