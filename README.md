# Vakantie-Slingshot

Godot 4.7.2 Standard project, written in GDScript. The Compatibility renderer is configured for Web export without Web threads.

## Local browser run

1. Install the Godot 4.7.2 export templates.
2. In Godot, choose **Project > Export > Web > Export Project**. The preset exports the game to `build/web/New Game Project.html`.
3. Start a local server from the repository root:

   ```powershell
   py -m http.server 8000
   ```

4. Open `http://localhost:8000` in a browser and click **Start spel**. Godot checks the saved Supabase session: an existing session opens the current game scene; without a session, the login and registration form appears.

The current `main.tscn` is still the input/export probe, not the finished game.

## GitHub Pages

The workflow at `.github/workflows/pages.yml` imports the project, installs matching Standard export templates on a GitHub Actions runner, exports the Web preset, and deploys `build/web` to GitHub Pages on pushes to `main`. GitHub Pages must be enabled for the repository with **GitHub Actions** as the publishing source.

## Supabase Autoloads

`GameState` keeps the authenticated player, active level, attempt start time, retry-power-up flag, and result/reward data. `SupabaseClient` provides email sign-up/sign-in, token refresh/logout, active-level/profile/reward reads, and the `submit_score` RPC.

Set `url` and `publishable_key` under `[supabase]` in `project.godot` (or call `SupabaseClient.configure(url, publishable_key)` at startup). The publishable key is a public client key; never put a `service_role` key in this game. The browser stores the Supabase session in Godot's `user://` storage.
