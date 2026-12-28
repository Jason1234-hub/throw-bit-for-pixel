# Throw Bits For Pixels

Open `ThrowBitsForPixels.rbxlx` in Roblox Studio and press Play.

- **Balance:** every price, chance and zone is in `src/shared/Config.luau`.
- **New creatures:** draw the 8x8 form in `src/shared/Sprites.luau`, and its 12x12 and 16x16 evolutions in `src/shared/Forms.luau` (left half only). Add new ones at the end of both lists.
- **Bits:** shapes, colours and trails are in `src/shared/BitArt.luau`; prices and luck are in `Config.luau`.
- **Zone scenery:** props, floors and skylines are in `src/server/Scenery.luau`; the light and sky of each zone are in `src/client/Ambience.luau`. Both follow the order of `Config.Zones`. Small parts far from the camera are hidden by `src/client/Detail.luau`; its range numbers set how far phones and PCs see them.
- **Map size:** `ZONE_LENGTH` in `Config.luau`. The power each zone needs does not change with it.
- **Wild creatures:** `src/client/Critters.luau` has how many roam at once and which ones fly.
- **Saving:** publish the game, then turn on Game Settings > Security > Enable Studio Access to API Services. Until then progress is not kept.
- **Save locks:** `src/server/Saves.luau` lets only one server write a save at a time. Always save through it.
- **Reboot:** the Power needed and the bonus are the `REBOOT_` numbers in `Config.luau`.
- **Index rewards:** finding every creature of a zone, at any bit depth, gives `INDEX_BONUS` (`Config.luau`). THROW HERE in the index aims at a zone players have outgrown.
- **Daily reward and quests:** `Daily`, `Quests` and `QUEST_REWARD` in `Config.luau`. Days change at midnight UTC.
- **Tutorial:** the steps are `Tutorial` in `Config.luau`, when each is done is `Logic.tutorial`, and the words and arrows are in `src/client/Tutorial.luau`. Saves from before the tutorial skip it.
- **Analytics:** `src/server/Analytics.luau`. On the Creator Dashboard, look for the onboarding funnel (tutorial steps), the "Zones" funnel, and the custom events Upgrade, Reward and Reboot. Nothing is recorded while testing in Studio.
- **Game passes:** create them on the Creator Dashboard and paste their ids into `Config.luau`. They stay hidden while the id is 0. Auto throw is `PASS_AUTO_THROW`; the server throws for owners only.
- **Rebuild after editing files:** `rojo build -o ThrowBitsForPixels.rbxlx`
- **Tests:** `luau tests/logic.luau` (rules), `luau tests/art.luau` (drawings), `luau tests/saves.luau` (saving) and `luau tests/pacing.luau` (how long each zone takes).

- **Sounds:** all ids and volumes are at the top of `src/client/Sfx.luau`.

Known gap: no trading.
