# Vakantie-Slingshot

Godot 4.7.2 Standard project, written in GDScript. The current main scene is a small web-export smoke test. It uses the Compatibility renderer and disables Web threads so it can be served on GitHub Pages without custom cross-origin headers.

## Run locally

Open this repository root in Godot 4.7.2 Standard and run the main scene with F6/F5. Click or tap the game view to check pointer input.

## Export locally

Install the Godot 4.7.2 export templates, then select **Project > Export > Web > Export Project**. The preset writes the release build to `build/web/index.html`; keep all generated files together.

## GitHub Pages

The workflow at `.github/workflows/pages.yml` imports the project, installs the matching Standard export templates on a GitHub Actions runner, exports the Web preset, and deploys `build/web` to GitHub Pages on pushes to `main`. It can also be started manually from the repository's **Actions** tab.

In the repository's **Settings > Pages**, set the publishing source to **GitHub Actions**. The repository must contain this workflow on `main` for the first deployment to run.

## Supabase Autoloads

`GameState` keeps the authenticated player, active level, attempt start time, retry-power-up flag, and result/reward data. `SupabaseClient` provides email sign-up/sign-in, token refresh/logout, active-level/profile/reward reads, and the `submit_score` RPC.

Set `url` and `publishable_key` under `[supabase]` in `project.godot` (or call `SupabaseClient.configure(url, publishable_key)` at startup). The publishable key is a public client key; never put a `service_role` key in this game. The browser stores the Supabase session in Godot's `user://` storage. Connect to `SupabaseClient.request_completed` and `authentication_changed` from the login/game UI.
