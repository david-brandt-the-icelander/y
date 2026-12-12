module main

from shatterbelt.game.devices import devices.best_ten_store, devices.cockpit
from shatterbelt.game.drawing import drawing.screen
from shatterbelt.game.session import session.play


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
