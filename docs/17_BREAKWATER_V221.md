# Breakwater GP v2.2.1 · Compact HUD and automatic pit

## Start

Open Formula-BreakwaterGP-v2.2.1.rbxlx in Roblox Studio, then press F5. The four-button grid menu has START RACE, PRACTICE, GARAGE and SETTINGS. The current track and race mode appear above the start button. Choose SETTINGS (Tab) to change track, mode, tyre compound, difficulty, fuel, weather, sound, racing line or effects. Wall drills and flying starts remain available there. Existing keyboard shortcuts are retained. The in-race HUD uses a smaller desktop scale while preserving the stopwatch and S1–S3 above the standings. At 1430×690 its panel dimensions are approximately 27% smaller than v2.2; at 1920×1080 approximately 28% smaller. Touch controls retain their independent scale.

## Automatic pit

On the approach to the finish straight, steer into the right-hand marked AUTO PIT lane. The car takes over when the centre is sufficiently within the entry (x = -125 to -90 metres, z = 10 to 13 metres). It automatically brakes, centres in the lane, stops at the box, performs the chosen service, and leaves the pit. No strategy button or wheel-gun action is required. Existing Space wheel-gun bonus is optional. I still opens pit strategy before entry. Default service replaces worn tyres, refuels and repairs damage. Once per lap, except the final lap in race mode; live sprint has no pit service.

## Formula mesh allocation fix

The user's Studio output reported that the editable mesh budget was exhausted. v2.2 reserved twelve dynamically sized meshes at the same time. v2.2.1 prioritizes the vehicle before surface maps, creates one transient mesh at a time and converts it to opaque DataModelContent when available. If opaque conversion is unavailable, it uses fixed-size EditableMesh copies. The transient object is destroyed before the next group. All six cars still share the same twelve groups. The Formula22 geometry, UV mapping and livery remain unchanged.

After F5, look for `Formula mesh ready: 12 baked, 0 fixed-size, 0 imported` or an equivalent total of 12 groups in Output. If `MESH FALLBACK` still appears, send the full Output warning. An experience can restrict mesh/image creation, and device-specific allocation may still fail. To use imported mesh assets instead, see [v2.2 vehicle setup](16_BREAKWATER_V22.md); the included FBX and tools/install_meshes.lua are unchanged. Allow Mesh / Image APIs for published experiences per Roblox Creator Hub.

## Test scope

Automated Lua tests exercise the client, UI layout, all 12 mesh groups under mocked memory constraints and automatic pit service without input. Actual Studio Play, device GPU memory and published experience permissions still need validation. Vehicle physics, steering, acceleration, boost, collisions, bot logic and core track coordinates retain v2.2 implementations; only the pit entry and approach logic has changed. See the [v2.2 full guide](16_BREAKWATER_V22.md) for other controls.
