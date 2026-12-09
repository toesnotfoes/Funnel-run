# Funnel Run — Godot full catalogue migration (0.2)

This is an untested Godot 4.5.1 source project, not a playable export. It expands the foundation from 26 loaded routes to 391 selectable route definitions, loaded on demand with a bounded cache. All route IDs are retained. Both loop variants have provisional collision meshes generated from the original path and up vectors; the basket is a terminal piece. Whirlpool geometry uses a provisional triangle collision surface. Special mechanism entries marked * still require their original gameplay logic, and most models still use generic geometry. Branch selection, full village, characters, original train and cameras are not feature-complete. The original HTML is retained under migration/ for reference. All 200 CC0 Kenney Food Kit GLBs are included.

Use Godot 4.5.1 and matching templates. Import and run project.godot on a build machine. Web export requires a host; iPhone Files cannot launch this project. See the included GitHub Actions workflow for an untested build/deploy configuration. A GitHub Pages public deployment is public, so do not publish source/assets you wish to keep private. A native iPhone build requires Apple signing and Xcode.

Validation: all 391 route JSON files parse and contain positive finite box sizes, with routes and terminal exits preserved. No Godot runtime was available to execute or test GDScript or exported gameplay.


Continuity pass (0.3): saved route IDs and slope settings are stored under user:// and restored at startup. Added orbit, chase, onboard and overhead camera modes. These are provisional and have not been tested in Godot; browser persistence depends on the host and browser storage. No claim of original artwork/mechanism parity.

Village and gameplay pass (0.4): native branch socket selection and saved branch choices, staggered release, rigid-body gift mode, auto-release, basket delivery triggers, boost/brake triggers, continuous instanced snow mounds, stone supports, festive stone walls, food market stalls, lanterns, and pitched gingerbread/workshop roofs. This is still an untested migration preview, not full parity. Detailed landmarks, custom animated mechanisms, train retrieval and original sculpted characters remain unported. New track clears the current layout; detached tracks are not yet supported.
