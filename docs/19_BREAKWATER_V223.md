# Breakwater GP v2.2.3 — pause input hotfix

Open the RBXLX and press Play. In Practice or a solo race, press **O** (letter O, not zero) or click **PAUSE**. Press O again or click RESUME to continue. The car and lap clock freeze; held driving input is cleared on pause. Online Live Sprint cannot be paused.

The prior client listened only to ContextActionService after binding O successfully, so a registered but undelivered action could leave the direct keyboard input ignored. The new implementation accepts both CAS and UserInputService (even game-processed O), deduplicates the physical press until release, respects focused text boxes, and updates the pause menu title for Practice.

Local Lua scene mocks test successful but undelivered CAS, both event orders, CAS-only input, key repeat, text focus, HUD Pause/Resume buttons, frozen car and lap/boost/tyre/fuel state, and all prior suites. Actual Studio keyboard delivery still requires a live check on the user's machine. No changes to vehicle physics, collision, track, textures, limits, or pit rules.
