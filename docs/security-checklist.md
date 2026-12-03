# Security checklist (APP-SECURITY, 20 items) — 2026-11-26

Roblox game: there is no web backend, SQL, cookies or passwords. Roblox handles login, sessions, HTTPS and payments,
so most backend items don't apply. What matters here is **server authority over every RemoteEvent**.

| # | Item | Status | Notes |
|---|---|---|---|
| 1 | Hide API keys | Applied | No keys in `src/` or `tools/`. Asset uploads go through Studio's `open_cloud_invoke` (the user's Studio sign-in); nothing is stored. HttpService is not used. |
| 2 | Purge Git secrets | N/A | The folder is not a git repo, and there are no secrets to purge. |
| 3 | Public DB key client-side | N/A | DataStores are server-only; the client never touches them. |
| 4 | Row-level security | N/A (equivalent applied) | Each player's save is keyed by UserId and only loaded by the server for that player. |
| 5 | Encrypt sensitive data | N/A | No PII is stored, only game progress. Roblox encrypts DataStores and network traffic. |
| 6 | Server-side auth | Applied | Every remote handler gets the `Player` from Roblox (it can't be forged) and looks up that player's own data. |
| 7 | Lock record access | Applied | Animal actions look up `uid` inside the sender's own `d.animals`; one player can't touch another's records. |
| 8 | Block field tampering | Applied | Clients send only intents (an index, key or phase). The server sets cash, rolls, `ez`, gifts and prices. Settings writes only `sfx`, `music` and `calm`, all type-checked and clamped. |
| 9 | Secure session cookies | N/A | Roblox handles sessions. |
| 10 | Hash passwords | N/A | There are no passwords. |
| 11 | Rate limit | Applied | `PlayerService.limited` covers ThrowBegin (0.3 s), Gift (0.4 s), Buy (1 s), Settings (0.5 s), ThrowDone, Animal and Gym. ThrowRelease is single-use per meter start. |
| 12 | Bot protection | N/A | No public forms or signup. |
| 13 | Parameterize queries | N/A | No SQL. |
| 14 | Validate input | Applied | `typeof` checks, NaN checks, `math.floor` and clamps on every remote. Throw phase is checked against the server's meter clock (±0.22 tolerance, ping-adjusted). Saves are sanitized on load (`DataService.reconcile`). |
| 15 | Escape user content | **Fixed today** | A display name went into a RichText label in the lucky-catch announcement; it is now escaped with `Util.escape`. No links are shown in-game. |
| 16 | Restrict file uploads | N/A | Players can't upload files. |
| 17 | Trim API responses | Applied | ThrowResult and state pushes send only what the UI shows; other players get only UserId, distance and toy. |
| 18 | Security headers | N/A | Not a website. |
| 19 | Force HTTPS | N/A | Roblox does this. |
| 20 | Scan dependencies | N/A | No third-party packages; all code is in `src/`. |

## Fixed in this pass
- **Gift farming by rejoining:** the playtime-gift timer restarted on every join, so leaving and rejoining every ~3 minutes
  farmed free x10 Lucky Throws. The gift session (start time + claimed gifts) is now saved, and a rejoin within 15 minutes
  continues it (`EventService.join`, `d.gifts`).
- **RichText injection:** display names are escaped in the announcement banner.
- **Studio-only `toy` debug command** was capped at toy 10; it now covers all 16. Studio only, so no live impact.

## Server goal / exclusives (new this week), checked
- The server goal counter only moves from `ThrowService.release` (a real, validated throw); clients only read workspace attributes.
- Exclusive scaling (`rec.ez`) is set only by the server (grant, maxZone update, load) and clamped to the saved `maxZone`.

## Admin panel (added 2026-11-27)
- `AdminService` decides admin status on the server only: `Config.AdminIds`, the game's owner (`game.CreatorId` for a
  user-owned game), or anyone in a Studio test. The client gets an `IsAdmin` attribute just to show the 🛠️ button.
- Every `Admin` remote call re-checks admin status (non-admins are refused and logged with `warn`), is rate-limited (0.15 s),
  only runs whitelisted commands, and validates/clamps every argument: amounts 0..1e30 with NaN refused, luck 1..100, boosts
  1..120 min, sizes/mutations/areas in range, animal ids looked up in Config. Targets are only "me", "all" or a player in this server.
- Every command is printed to the server output (`[Admin] who cmd -> target result`), so there is an audit trail.
- PERFECT throws from the panel are per-admin and re-checked (`S.Admin.perfect[p] and S.Admin.isAdmin(p)`) in `ThrowService.release`.

## Cash packs + stay reward (added 2026-11-27)
- Cash packs are granted only in ProcessReceipt (id 0 = Studio test grant). The amount is computed on the server from the
  player's own income (`Util.cashPackAmount`, same formula the client shows), so the client can't choose it.
- "Need cash?" offers are triggered only by a real failed `PlayerService.spend` on the server, and are rate-limited
  (`Config.CashOfferCooldown` = 5 min, and never within 30 s of another popup).
- The `Stay` remote (free x10 Lucky Throw on opening the Roblox menu) is once per session, rate-limited, and requires 3+ minutes
  since the server's own `SessionStart`. Tested: early claim refused, second claim refused.
