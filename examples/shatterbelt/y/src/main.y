-- The program: Shatterbelt in a window, one game after another.
component main


import:
    shatterbelt.game:
        devices: best_ten_store, cockpit
        drawing: screen
        session: play


------------------------------------------------------------------------------------------------
Plays Shatterbelt in a window, one game after another, until the window is closed. The player
starts at the title screen, as an onlooker.

system: The root capability, from which the window, the clock, the randomness, the right to wait,
  the store and the player at the keyboard come, as system.
------------------------------------------------------------------------------------------------
function main(injected system):
    inject(
            cockpit = cockpit(
                window: system.window(title: "Shatterbelt", width: screen.width, height: screen.height),
                clock: system.clock(),
                forever: system.forever()),
            store = best_ten_store(kept: system.store(path"shatterbelt-best-ten.store")),
            random = system.random(),
            onlooker = system.acting(player.onlooker)):
        play()
