# Nightfall Defense

Standalone Defense runner for Anime Champions X Â· v1.0.8

The quick-copy loader targets both wave 20 Gem Chests before forfeiting. It requires two distinct chests, no surviving chest, and at least 10,000 additional gems confirmed for 0.65 seconds. If confirmation is missing after 60 seconds, normal combat resumes without forcing an unverified exit. Starting midway through wave 20 can prevent confirmation. Set `ForfeitWave = 0` to play until defeat. Older custom configs that omit this field keep playing until defeat. Forfeit can return you to the overworld, where AutoEnter starts the next run if teleport continuation is available. In co-op you may leave your teammates behind.

### Quick copy

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/eduardonash/nightfall-defense/main/loader.luau", true))()
```

For custom settings, copy [loader.luau](loader.luau) and edit the values before running it. The quick copy uses defaults. No Hub or Raid Runner download is required. Starting Defense replaces an active Nightfall Hub or Raid Runner. It uses your equipped team and Defense reserves. AutoGuards ranks available reserves with the game’s ChampionRanking function. It visits uncovered outposts first, favoring the lane closest to the current threat. Existing guards stay in place. If loaded mid-run, it may need to wait for a run ID from a snapshot, card draft or reset.

### Discord webhook

Set `WebhookURL` in a private copy of the loader. Leave it empty to disable delivery. Keep the URL secret, including in any shared executor logs or teleport scripts. The runner carries the URL through the teleport queue.

One embed per run reports victory, defeat or a forfeit request, wave, crystal health, upgrade count, duration and net Defense Crystal, gem and gold changes. Totals and hourly estimates cover the current runner session, including queued teleports by default. A forfeit report is sent when the request goes out, before the server confirms departure. A fast teleport can interrupt delivery. Check the overlay for Discord status. The runner retries a short Discord rate limit once and does not retry ambiguous network failures.

### Running Defense

Start from the overworld or an active Defense match. With AutoEnter enabled, the runner requests a solo match or readies your existing Defense party. It waits if your lobby is for another activity. Teleport continuation needs executor queue support. If unavailable, run the loader again after entering Defense.

With CollectGemChests enabled, a targetable Gem Chest takes priority even during combat. Once no chests remain, the runner targets enemies nearest the crystal with a 24-stud margin for the current target. It rechecks a new target 0.15 seconds after moving over 40 studs and keeps at least one second between attack orders.

| DefenseConfig | Default | Behavior |
| --- | --- | --- |
| WebhookURL | Empty | Optional Discord webhook for run reports. |
| Enabled | true | Set false and execute the configured loader to stop. |
| StartPaused | false | Wait for Start before queuing or fighting. |
| AutoEnter | true | Set false to join Defense manually. |
| AutoRetry | true | Vote once after results. Party votes may affect the outcome. |
| ForfeitWave | 20 in loader | Zero disables forfeits. Other waves trigger immediate departure. |
| CollectChestsBeforeForfeit | true | Require both payouts at wave 20. Overrides CollectGemChests on that wave. False leaves immediately. |
| PreserveSessionStats | true | Carry the timer, run count, best wave and net currency totals through queued teleports. A fresh manual launch starts a new session. |
| AutoNextWave | true | Request the next unlocked wave after targets and pending drafts clear. The game can still advance automatically. |
| AutoPickCards | true | Disable for manual drafting. |
| CardStrategy | Adaptive | Adaptive picks missing CollectFirst cards first. Priority always picks the highest ranked offer. |
| CollectFirst | Might, Frenzy, Quickcast, Finisher | Cards to collect once each per run. |
| CardPriority | Might, Frenzy, Quickcast, Finisher, Reinforcements, Fortitude | Break ties and choose repeats. Omitted cards are appended in default order. |

| BossGuardMinHP | `"1m"` | Only wait for bosses and minibosses at or above this maximum HP. Accepts numbers or shorthand like `"750k"`, `"1.5m"` and `"2B"`. Zero includes every boss. |
| WaitForBossGuard | true | Wait for qualifying bosses to reach a living guard. Continue clearing Gem Chests and ordinary enemies. Engage immediately without guards or within 290 studs of the crystal. |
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
