# Your own sounds

1. Open the game in Roblox Studio and open the Toolbox (View > Toolbox).
2. Choose the Creator Store tab and pick Audio (music or sound effects).
3. Search, for example "office ambience" or "cat meow", and press play to listen.
4. Prefer audio by the creator "Roblox": it is allowed in every game.
5. Right-click the sound and choose Copy Asset ID.
6. Open `src/shared/SoundMap.luau` and find the line PASTE CREATOR STORE IDS BELOW.
7. Paste the number between the quotes: `Kitchen = { id = "NUMBER", volume = 0.25 }`, or for an effect `SoundMap.custom = { meow = "NUMBER" }`.
8. Save, let Rojo sync (or build again), press Play. No sound? Look for a red line in Output and pick another one.
