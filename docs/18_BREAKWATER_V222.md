# Breakwater GP v2.2.2 — dark materials and track limits

Open the RBXLX in Roblox Studio and press Play. No extra asset upload is required for the procedural texture path. The Formula22 mesh geometry from v2.2.1 is unchanged.

- Carbon and tyre textures now contain dark RGB pixels directly; they no longer depend on the renderer multiplying a bright map by MeshPart.Color. The native dark material is retained as fallback.
- Track limits are checked independently of traction: at least one tyre contact patch must intersect the area inside the outer white line (Kerbs are outside). The marked automatic pit entrance and service path are legal.
- Grass/gravel still reduce speed and grip with the same physics as v2.2.1. An invalid lap remains invalid until the next lap; boost is still replenished on each gate-complete lap.
- This is a geometry-based game-rule approximation of FIA 2026 Section B B1.8.6, not a full FIA steward/strike system. No new sporting time penalties.
- Tested using local Lua/scene mocks and XML packaging checks; actual Roblox rendering and on-track confirmation are still required.
