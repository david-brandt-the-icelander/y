//! Lowered from `y/src/main.y`, the Y component `main`: the entry point.

use shatterbelt_example::game::play;
use shatterbelt_example::game::screen;
use shatterbelt_example::game::{BestTenStore, Cockpit};
use y_runtime::System;
use y_window::SystemWindow;

/// The window opens before any code runs, so the title and size that `system.window(…)` names open it here,
/// and the entry point runs on the window's executor.
fn main() {
    y_window::run("Shatterbelt", screen::WIDTH, screen::HEIGHT, entry());
}

/// Plays Shatterbelt in a window, one game after another, until the window is closed. The player
/// starts at the title screen, as an onlooker.
///
/// - `system`: the Y `injected` parameter.
async fn entry() -> Result<(), ()> {
    let system = System::root();
    {
        // y: inject(cockpit = cockpit(window: system.window(title: "Shatterbelt", width: screen.width, height: screen.height), clock: system.clock(), forever: system.forever()), store = best_ten_store(kept: system.store(path"shatterbelt-best-ten.store")), random = system.random(), onlooker = system.acting(player.onlooker))
        let mut cockpit = Cockpit { window: system.window(), clock: system.clock(), forever: system.forever() };
        let mut store = BestTenStore { kept: system.store("shatterbelt-best-ten.store") };
        let mut random = system.random();
        let mut onlooker = system.acting("player.onlooker");
        play(&mut onlooker, &mut cockpit, &mut store, &mut random).await;
    }
    Ok(())
}
