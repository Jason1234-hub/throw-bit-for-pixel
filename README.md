# Throw Bits For Pixels

Open `ThrowBitsForPixels.rbxlx` in Roblox Studio and press Play.

- **Balance:** every price, chance and zone is in `src/shared/Config.luau`.
- **New creatures:** draw them as 8x8 text in `src/shared/Sprites.luau`.
- **Bits:** shapes, colours and trails are in `src/shared/BitArt.luau`; prices and luck are in `Config.luau`.
- **Saving:** publish the game, then turn on Game Settings > Security > Enable Studio Access to API Services. Until then progress is not kept.
- **Game passes:** create them on the Creator Dashboard and paste their ids into `Config.luau`. They stay hidden while the id is 0.
- **Rebuild after editing files:** `rojo build -o ThrowBitsForPixels.rbxlx`
- **Tests:** `luau tests/logic.luau` (rules) and `luau tests/pacing.luau` (how long each zone takes).

- **Sounds:** all ids and volumes are at the top of `src/client/Sfx.luau`.

Known gaps: no trading, and saves are not locked between servers (add this before adding trading).
