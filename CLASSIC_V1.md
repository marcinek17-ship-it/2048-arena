# Classic V1 — test build

Branch: arena-classic. Local matches against bots, no network matchmaking or rank economy yet.
All six abilities and four one-use powers are unlocked. Three distinct abilities and two distinct powers per saved deck, three saved decks. Both sides see scores, energy, mini ability icons and one-use powers; large cards follow the active turn.

Temporary balance: one energy per natural merge; costs 18/20/22/24/26/28; direct fusion gives score but no energy. Overcharge stacks additively, up to 80 bonus per activation, expires on valid swipe or turn end. Fusion source cap 32; transmutation values 2–32; reactor creates four 8 tiles. Explosion is clipped at board edges; selection commits on the final valid target. No charge for cancelled targets. Extra moves do not extend 30-second clock. Repeated tied overtime rounds are possible. Bot difficulty is heuristic, not calibrated to ranks.

Assets are under assets/arena_ui/equipment and assets/arena_ui/frames. Original assets retained. Offline screens retained as a separate tab. Existing sound settings apply; existing bomb/collect/win/lose sounds are reused. First-pass motion and particle effects are not final artwork.

To test: flutter pub get; flutter analyze; flutter test; run on Android and check both small and large phone layouts. No Flutter SDK available in the authoring environment, so runtime tests must be performed separately.
