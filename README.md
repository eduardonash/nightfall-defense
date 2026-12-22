# Nightfall Defense

Standalone Defense runner for Anime Champions X · v1.0.14

The quick loader now targets wave 25. With **CollectChestsBeforeForfeit** on, the runner must see three different Gem Chests, find none alive and confirm a net gain of 7,500 gems at full rate or 834 at the current repeat rate for 0.65 seconds. A custom wave 20 cutoff checks two chests instead. Avoid spending gems during collection. If confirmation is missing after 60 seconds, combat resumes without forcing an unverified exit.

### Farming after daily Defense

Set **FarmAfterDailyRuns** to Ant Invasion, Curse City, Desert Race, Pirate Town, Land of Ninjas or Blue Planet. World IDs also work. Desert Runner is accepted as an alias for Desert Race. Leave the setting at Off to keep the existing daily behavior.

When the game shows zero full-reward runs left, Defense finishes the active run and returns to the overworld. A selected world takes precedence over StopAfterDailyRuns. Teleport continuation requires queue support. A locked or unknown destination shows a status and blocks farming. At daily reset the runner releases the group and resumes Defense if AutoEnter is enabled.

Farming uses the largest living hostile group in the selected world, breaking ties by distance. It finishes the current group before switching, skips bosses and objects, and temporarily skips a stalled target after 90 seconds. It checks every 0.4 seconds and can attack immediately after moving, with at least one second between orders. AutoAbilities and AbilitiesOnGuardBreak still apply.

**StopAfterDailyRuns** defaults off. Turn it on to finish the last full-reward run and pause before retrying or starting another lobby. The overlay shows full runs left out of 20 from the game counter, including runs outside this session. An unknown count blocks new entries and retries while this option is on. Press Start after the daily reset to resume. Existing private loaders must explicitly change ForfeitWave to 25.

Set `ForfeitWave` to 0 to play until defeat. Older custom configurations without the wave also play until defeat. Forfeit can return you to the overworld. AutoEnter needs teleport continuation to start another run there.

### Quick copy

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/eduardonash/nightfall-defense/main/loader.luau", true))()
```

For custom settings, copy [loader.luau](loader.luau) and edit the values before running it. The quick copy uses defaults. No Hub or Raid Runner download is required. Starting Defense replaces an active Nightfall Hub or Raid Runner. It uses your equipped team and Defense reserves. AutoGuards ranks available reserves with the game�s ChampionRanking function. It visits uncovered outposts first, favoring the lane closest to the current threat. Existing guards stay in place. If loaded mid-run, it may need to wait for a run ID from a snapshot, card draft or reset.

### Auto Reconnect

Auto Reconnect defaults on for connection timeout (266) and connection loss (277). It waits 10 seconds before rejoining the Anime Champions X overworld and allows up to five attempts per disconnected client. An in-progress teleport gets up to 45 seconds before another attempt. Kicks, duplicate logins, and ordinary teleport failures do not start a reconnect cycle.

Recovery depends on the client and executor continuing to run, exposing the disconnect code or the standard English error prompt, and accepting a queued teleport. It cannot restart a closed or crashed client. Rejoining may put you in a different server. The interrupted instance is not restored.

Set `AutoReconnect = false` to disable recovery. `ReconnectDelay` accepts 1–120 seconds and `MaxReconnectAttempts` accepts 1–10. Pausing or stopping the runner prevents new attempts. A configured Discord webhook receives a reconnect notice after the runner reloads.

The runner uses the existing session checkpoint when `PreserveSessionStats` is on. `AutoEnter` controls whether a new Defense run starts.

### Lobby timing

Auto Enter checks the overworld lobby every 0.1 seconds. Ready can fire on the first eligible check after a solo lobby is created. Repeated create and Ready requests remain limited to once every 10 and 5 seconds respectively. The game controls its own countdown and teleport loading.

### Discord webhook

Run changes, session totals and hourly rates use thousands separators, such as +1,234,567.

Set `WebhookURL` in a private copy of the loader. Leave it empty to disable delivery. Keep the URL secret, including in any shared executor logs or teleport scripts. The runner carries the URL through the teleport queue.

One embed per run reports victory, defeat or a forfeit request, wave, crystal health, upgrade count, duration and net Defense Crystal, gem and gold changes. Totals and hourly estimates cover the current runner session, including queued teleports by default. A forfeit report is sent when the request goes out, before the server confirms departure. A fast teleport can interrupt delivery. Check the overlay for Discord status. The runner retries a short Discord rate limit once and does not retry ambiguous network failures.

### Running Defense

Start from the overworld or an active Defense match. With AutoEnter enabled, the runner requests a solo match or readies your existing Defense party. It waits if your lobby is for another activity. Teleport continuation needs executor queue support. If unavailable, run the loader again after entering Defense.

With CollectGemChests enabled, a targetable Gem Chest takes priority even during combat. Next it attacks bosses and minibosses immediately, then regular enemies closest to the crystal. Distance to the crystal breaks ties within each group. It rechecks a new target 0.15 seconds after moving over 40 studs and keeps at least one second between attack orders.

| DefenseConfig | Default | Behavior |
| --- | --- | --- |
| WebhookURL | Empty | Optional Discord webhook for run reports. |
| Enabled | true | Set false and execute the configured loader to stop. |
| AutoReconnect | true | Rejoin the overworld on error 266 or 277. |
| ReconnectDelay | 10 | Seconds before attempting a rejoin. |
| MaxReconnectAttempts | 5 | Limit on rejoin attempts. |
| StartPaused | false | Wait for Start before queuing or fighting. |
| AutoEnter | true | Set false to join Defense manually. |
| AutoRetry | true | Vote once after results. Party votes may affect the outcome. |
| FarmAfterDailyRuns | Off | Choose an unlocked world to farm once full rewards run out. Overrides the daily pause. |
| StopAfterDailyRuns | false | Pause before entering or retrying when all 20 full rewards have been used. |
| ForfeitWave | 25 in loader | Zero disables forfeits. Waves other than 20 and 25 trigger immediate departure. |
| CollectChestsBeforeForfeit | true | Require three chests at 25 or two at 20. Overrides CollectGemChests on the selected wave. False leaves immediately. |
| PreserveSessionStats | true | Carry the timer, run count, best wave and net currency totals through queued teleports. A fresh manual launch starts a new session. |
| AutoNextWave | true | Request the next unlocked wave after targets and pending drafts clear. The game can still advance automatically. |
| AutoPickCards | true | Disable for manual drafting. |
| CardStrategy | Adaptive | Adaptive picks missing CollectFirst cards first. Priority always picks the highest ranked offer. |
| CollectFirst | Might, Frenzy, Quickcast, Finisher | Cards to collect once each per run. |
| CardPriority | Might, Frenzy, Quickcast, Finisher, Reinforcements, Fortitude | Break ties and choose repeats. Omitted cards are appended in default order. |

| BossPriority | true | Target Gem Chests first, then bosses (including Boss-class minibosses), then Elites, then regular enemies. Within a tier, target the pack closest to the crystal. Disable to rank all enemies by crystal distance. Guard placement is independent. |
| AutoGuards | true | Place reserves up to current capacity, including new Reinforcements slots. |
| AutoAbilities | true | Cast ready abilities during combat. |
| AbilitiesOnGuardBreak | false | Restrict casts to a broken guard. |
| CollectGemChests | true | Attack Defense Gem Chests. No keys or currency are spent. |
| BoostFPS | true | Reduce visual effects in batches and restore them on stop. |
| FPSCap | 0 | Zero preserves the current limit. |
| BlackScreenOverlay | true | Show stats and suspend 3D rendering where supported. |

If no missing card is offered, Adaptive follows CardPriority and checks again next draft. Once all four are collected it stacks Might whenever offered. The game controls which cards appear. Wave 20 forfeit can end the run before repeats. Legacy PreferredCard-only configs retain their original fixed preference.

**Show game** restores the game view while combat continues. **Pause** suspends runner actions. **Stop** disconnects the runner and restores visuals. Game timers and previously issued orders remain active. The overlay reports net inventory changes and hourly estimates for the current runner session, including queued teleports by default. Same-server retries keep session totals.

### Development

Run `./build.ps1` to regenerate [NightfallDefense.luau](NightfallDefense.luau). Run `luau tests/defense.luau` and `luau tests/cycle.luau` for targeting, lobby, timing, queue, draft and retry tests.
