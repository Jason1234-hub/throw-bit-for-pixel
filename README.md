# Throw Bits For Pixels

Open `ThrowBitsForPixels.rbxlx` in Roblox Studio and press Play.

- **Balance:** every price, chance and zone is in `src/shared/Config.luau`.
- **Heroes:** names, zones and values are in `src/shared/Sprites.luau`; the drawings are in `src/shared/Heroes1.luau` to `Heroes8.luau`, one file per zone. Each hero has seven drawings, one per bit depth, and a small one that roams the zone. Add new heroes at the end of the list, because saves refer to them by position.
- **Bits:** shapes, colours and trails are in `src/shared/BitArt.luau`; prices and luck are in `Config.luau`.
- **Zone scenery:** props, floors and skylines are in `src/server/Scenery.luau`; the light and sky of each zone are in `src/client/Ambience.luau`. Both follow the order of `Config.Zones`. Small parts far from the camera are hidden by `src/client/Detail.luau`; its range numbers set how far phones and PCs see them.
- **Canyons, ridges and far mountains:** the `RELIEF` colours and `DEEP` in `src/server/Scenery.luau`. The lanes stay flat, because Bits land there.
- **Throwing line:** players stop at `FENCE_Z` in `src/shared/Layout.luau`; the fence and invisible walls are in `src/server/World.luau`.
- **Map size:** `ZONE_LENGTH` in `Config.luau`. The power each zone needs does not change with it.
- **Wild heroes:** `src/client/Critters.luau` has how many roam at once and which ones fly.
- **Saving:** publish the game, then turn on Game Settings > Security > Enable Studio Access to API Services. Until then progress is not kept.
- **Save locks:** `src/server/Saves.luau` lets only one server write a save at a time. Always save through it.
- **Reboot:** the Power needed and the bonus are the `REBOOT_` numbers in `Config.luau`.
- **Index rewards:** finding every creature of a zone, at any bit depth, gives `INDEX_BONUS` (`Config.luau`). Each new entry can also be claimed once for cash, and every finish found adds `FINISH_POWER`. The window is `src/client/Index.luau`. THROW HERE in the index aims at a zone players have outgrown.
- **Daily reward and quests:** `Daily`, `Quests` and `QUEST_REWARD` in `Config.luau`. Days change at midnight UTC.
- **Tutorial:** the steps are `Tutorial` in `Config.luau`, when each is done is `Logic.tutorial`, and the words and arrows are in `src/client/Tutorial.luau`. Saves from before the tutorial skip it.
- **Analytics:** `src/server/Analytics.luau`. On the Creator Dashboard, look for the onboarding funnel (tutorial steps), the "Zones" funnel, and the custom events Upgrade, Reward and Reboot. Nothing is recorded while testing in Studio.
- **Throw meter and luck:** `Grades` (BAD to PERFECT), `ZONE_LUCK` and `FRIEND_BONUS` in `Config.luau`.
- **Mutations:** `Sizes` and `Finishes` in `Config.luau` set how rare each one is and how much cash it gives. `storm = true` means it only appears during a Luck Storm.
- **My Pixels window:** `src/client/Pixels.luau`. The rack fills itself with the best pixels; picked up ones go to the bag, which SELL never touches.
- **Lucky catch banner:** shown to the whole server for catches rarer than `LUCKY_CATCH`.
- **Fusing, free chest, Luck Storm:** `FUSE_COUNT`, `CHEST_` and `EVENT_` numbers in `Config.luau`. The storm starts at the same moment on every server.
- **Stalls on each plot:** `src/server/World.luau`; their windows are in `src/client/Extras.luau`.
- **Robux store:** create the passes and developer products on the Creator Dashboard and paste their ids into `Passes` and `Products` in `Config.luau`. Each one stays hidden while its id is 0. Prices are read from Roblox. Never reuse or swap ids after launch.
- **Paid luck:** items marked `random = true` have an ODDS button and are hidden from players who may not buy random items. Keep the mark on anything that sells luck, eggs or cash, and sell those only inside the game, where the odds are shown. Rules: https://create.roblox.com/docs/production/monetization/paid-random-items
- **Rebuild after editing files:** `rojo build -o ThrowBitsForPixels.rbxlx`
- **Tests:** `luau tests/logic.luau` (rules), `luau tests/art.luau` (drawings), `luau tests/saves.luau` (saving) and `luau tests/pacing.luau` (how long each zone takes).

- **Sounds:** all ids and volumes are at the top of `src/client/Sfx.luau`.

Known gap: no trading.
