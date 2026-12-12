//! Lowered from the Y modules in `y/src/shatterbelt/game/`, which lower together to the Rust module `game`.
//! Each Y facet is a Rust module of the same name, so a member's path keeps the facet.
//! Each named decision of the Y source is marked `// y: #name` where its condition is tested.

use std::{time::Duration, time::Instant};
use y_collections::{list, List};
use y_runtime::{acting::Acting, list, require, store::RecordFailure, store::Schema, store::Store, store::StoreError, Clock, Forever, Random};
use y_string::YString;
use y_window::{Colour, Key, Window};
use self::{blinks::*, breaking::*, devices::*, drawing::*, flight::*, geometry::*, guns::*, losing::*, pickups::*, raids::*, ranking::*, rolling::*, scores::*, scoring::*, session::*, steering::*, stepping::*, waves::*, world::*};

#[cfg(test)]
mod drawing_tests;
#[cfg(test)]
mod drones_tests;
#[cfg(test)]
mod flight_tests;
#[cfg(test)]
mod piloting_tests;
#[cfg(test)]
mod pods_tests;
#[cfg(test)]
mod ranking_tests;
#[cfg(test)]
mod rocks_tests;
#[cfg(test)]
mod scores_tests;
#[cfg(test)]
mod scoring_tests;
#[cfg(test)]
mod session_tests;
#[cfg(test)]
mod space_tests;
#[cfg(test)]
mod state_tests;
#[cfg(test)]
mod step_tests;
#[cfg(test)]
mod waves_tests;
#[cfg(test)]
mod flying_tests;
#[cfg(test)]
mod standing_tests;

/// The Y facet `devices`: the window a pilot flies in, and the best ten as this computer keeps them.
mod devices {
    use super::*;

    /// How long a step of the game is, as the clock counts it: 1/60 s, to the microsecond.
    mod pacing {
        use super::*;

        const STEP_TIME = Duration::from_micros(16667);
    }

    /// Why the best ten could not be used.
    #[derive(Clone, Debug, PartialEq, Eq)]
    enum BestTenError {
        Unreadable { failure },
        Unwritable { error },
    }

    /// Y's `or fail` on a `StoreError` converts through `BestTenError`'s one case that carries it (Y § 3.4).
    impl From for BestTenError {
        fn from(error) {
            BestTenError::Unwritable { error }
        }
    }

    /// The game's window, narrowed to what Shatterbelt needs: drawing a frame, reading the keys, and waiting for the next
    /// frame.
    struct Cockpit {
        window,
        clock,
        forever,
    }

    impl Cockpit {
        /// Gives the keys held down now, of those a game reads: the arrows, W, A, S and D, Space and Enter.
        ///
        /// - Returns the keys held.
        fn keys_held(self) {
            List::from(self.window.keys_held())
        }

        /// Gives the time now, to pace the steps by.
        ///
        /// - Returns the time now.
        fn now(self) {
            self.clock.now()
        }

        /// Draws one frame of a game, and waits for the window to show it.
        ///
        /// - `game`: the game to draw.
        async fn show(self, game) {
            {
                // y: inject(window = me.window, forever = me.forever)
                let window = &mut self.window;
                let forever = &mut self.forever;
                draw_game(game, window);
                window.next_frame(forever).await; // y: region frame_shown is forever because "a hidden window shows no frames, and the game waits until it is shown"
            }
        }

        /// Tells whether the player has closed the window.
        ///
        /// - Returns whether the window was closed.
        fn closed(self) {
            self.window.close_requested()
        }

        /// Shows the title screen, with how to play and the best ten, until the player presses Space or Enter, or closes
        /// the window.
        ///
        /// - `best`: the best ten, best first.
        /// - Returns whether the player asked for a game; false when the window was closed.
        async fn title(self, best) {
            {
                // y: inject(window = me.window, forever = me.forever)
                let window = &mut self.window;
                let forever = &mut self.forever;
                while !window.close_requested() { // y: #waiting, else #closed_at_once
                    if pressed_go(&List::from(window.keys_pressed())) { // y: #starting
                        return true;
                    } else { // y: #idle
                        draw_title(best, window);
                        window.next_frame(forever).await; // y: region frame_shown is forever because "a hidden window shows no frames, and the title waits until it is shown"
                    }
                }
                return false;
            }
        }

        /// Shows how a game ended, and where its score stands among the best ten, until the player presses Space or
        /// Enter, or closes the window.
        ///
        /// - `ended`: what the game ended with.
        /// - `best`: the best ten to show, best first.
        /// - `place`: where the game's score is among them, if it is.
        /// - `warning`: what went wrong keeping the score, or nothing.
        /// - Returns whether the window is still open.
        async fn after(self, ended, best, place, warning) {
            {
                // y: inject(window = me.window, forever = me.forever)
                let window = &mut self.window;
                let forever = &mut self.forever;
                while !window.close_requested() { // y: #waiting, else #closed_at_once
                    if pressed_go(&List::from(window.keys_pressed())) { // y: #going_on
                        return true;
                    } else { // y: #idle
                        draw_standing(ended, best, place, warning, window);
                        window.next_frame(forever).await; // y: region frame_shown is forever because "a hidden window shows no frames, and the scores wait until they are shown"
                    }
                }
                return false;
            }
        }
    }

    /// The best ten as this computer keeps them, and nothing else that is stored.
    struct BestTenStore {
        kept,
    }

    impl BestTenStore {
        /// Reads the kept scores, best first.
        ///
        /// - Returns the kept scores.
        /// - Fails `Unreadable`: a kept score could not be read.
        fn read(self) {
            let found = List::new();
            for record in self.kept.read_all() { // y: #record, else #nothing_kept
                match record {
                    Ok(stored) => { // y: #stored.readable
                        found.push(stored);
                    }
                    Err(stored) => { // y: #stored.unreadable
                        return Err(BestTenError::Unreadable { failure: stored });
                    }
                }
            }
            Ok(List::from(list::sorted(&found)))
        }

        /// Keeps these scores, each under its place, and saves them.
        ///
        /// - `scores`: the scores to keep, best first.
        /// - Fails `Unwritable`: the scores could not be saved.
        fn write(self, scores) {
            for &one in scores { // y: #one, else #none_to_keep
                self.kept.put(&one);
            }
            match self.kept.save() {
                Ok(_) => Ok(()), // y: #saved.done
                Err(saved) => Err(BestTenError::Unwritable { error: saved }), // y: #saved.failed
            }
        }
    }
}

/// The Y facet `drawing`: what is drawn in the window: the field in flight, the title screen and the scores.
mod drawing {
    use super::*;

    /// The window's size, in pixels: the field's.
    mod screen {
        const WIDTH = 1280;

        const HEIGHT = 800;
    }

    /// The colours of what is drawn.
    mod palette {
        use super::*;

        const SPACE = Colour::rgb(8, 10, 20);

        const ROCK = Colour::rgb(120, 112, 102);

        const ROCK_CORE = Colour::rgb(86, 80, 74);

        const CRYSTAL = Colour::rgb(110, 176, 255);

        const CRYSTAL_CORE = Colour::rgb(64, 120, 210);

        const IRON = Colour::rgb(224, 112, 74);

        const IRON_CORE = Colour::rgb(48, 22, 16);

        const SHIP = Colour::rgb(230, 236, 245);

        const SHOT = Colour::rgb(255, 214, 120);

        const TEXT = Colour::rgb(220, 224, 232);

        const MARKED = Colour::rgb(255, 214, 120);

        const RAPID = Colour::rgb(255, 120, 90);

        const SPREAD = Colour::rgb(120, 230, 140);

        const SHIELD = Colour::rgb(120, 200, 255);

        const DRONE = Colour::rgb(255, 59, 59);
    }

    /// Whether Space or Enter is among the keys pressed: what starts a game, and goes back to the title screen.
    ///
    /// - `pressed`: the keys pressed.
    /// - Returns whether one of them is Space or Enter.
    fn pressed_go(pressed) {
        pressed.contains(&Key::Space) || pressed.contains(&Key::Enter)
    }

    /// Draws a game: the rock, the shots, the ship while it is in the field, the score, the wave and the ships left, and
    /// the blink bar.
    ///
    /// - `game`: the game.
    /// - `window`: the Y `injected` parameter.
    fn draw_game(game, window) {
        window.clear(palette::SPACE);
        draw_rocks(&game.rocks, window);
        draw_pods(&game.pods, window);
        draw_drones(&game.drones, window);
        draw_shots(&game.shots, window);
        draw_zaps(&game.zaps, window);
        window.write(&format!("Score {}   Wave {}   Ships {}", game.score, game.wave, game.spare), 16, 32, 28, palette::TEXT);
        draw_blink_bar(game, window);
        draw_ship_if_shown(game, window);
    }

    /// Draws a bar under the score when the ship can blink.
    ///
    /// - `game`: the game.
    /// - `window`: the Y `injected` parameter.
    fn draw_blink_bar(game, window) {
        if game.flying && game.blink_steps == 0 { // y: #ready
            window.fill(16, 44, 120, 6, palette::MARKED);
        } else { // y: #charging
        }
    }

    /// Draws every rock.
    ///
    /// - `rocks`: the rocks.
    /// - `window`: the Y `injected` parameter.
    fn draw_rocks(rocks, window) {
        for &one in rocks { // y: #one, else #no_rock
            draw_rock(&one, window);
        }
    }

    /// Draws every shot: a small dot.
    ///
    /// - `shots`: the shots.
    /// - `window`: the Y `injected` parameter.
    fn draw_shots(shots, window) {
        for &one in shots { // y: #one, else #no_shots
            let round_i32 = one.at.x.round();
            let round_i32_2 = one.at.y.round();
            window.circle(round_i32, round_i32_2, 2, palette::SHOT);
        }
    }

    /// Draws the ship, while it is in the field and not blinked out.
    ///
    /// - `game`: the game.
    /// - `window`: the Y `injected` parameter.
    fn draw_ship_if_shown(game, window) {
        if game.flying && shown_now(&game.ship) { // y: #aboard
            draw_ship(&game.ship, window);
            draw_shield(game, window);
        } else { // y: #unseen
        }
    }

    /// Draws a line under the ship, in the shield's colour, while it has a shield.
    ///
    /// - `game`: the game.
    /// - `window`: the Y `injected` parameter.
    fn draw_shield(game, window) {
        if game.shielded { // y: #ringed
            let round_i32 = game.ship.at.x.round();
            let x = round_i32;
            let round_i32_2 = game.ship.at.y.round();
            let y = round_i32_2;
            window.line(x - 20, y + 20, x + 20, y + 20, 2, palette::SHIELD);
        } else { // y: #bare
        }
    }

    /// Draws every drone: a red disc of its size.
    ///
    /// - `crossing`: the drones.
    /// - `window`: the Y `injected` parameter.
    fn draw_drones(crossing, window) {
        for &one in crossing { // y: #one, else #no_drone
            let round_i32 = one.at.x.round();
            let round_i32_2 = one.at.y.round();
            let round_i32_3 = kind_of_drone(one.hunter).radius.round();
            window.circle(round_i32, round_i32_2, round_i32_3, palette::DRONE);
        }
    }

    /// Draws every drone's shot: a red dot.
    ///
    /// - `zaps`: the shots.
    /// - `window`: the Y `injected` parameter.
    fn draw_zaps(zaps, window) {
        for &one in zaps { // y: #one, else #no_zap
            let round_i32 = one.at.x.round();
            let round_i32_2 = one.at.y.round();
            window.circle(round_i32, round_i32_2, 3, palette::DRONE);
        }
    }

    /// Draws every pod: a disc in the colour of what it holds.
    ///
    /// - `pods`: the pods.
    /// - `window`: the Y `injected` parameter.
    fn draw_pods(pods, window) {
        for &one in pods { // y: #one, else #no_pod
            let round_i32 = one.at.x.round();
            let round_i32_2 = one.at.y.round();
            window.circle(round_i32, round_i32_2, 9, pod_colour(one.holds));
        }
    }

    /// The colour of a pod, by what it holds.
    ///
    /// - `holds`: what it holds.
    /// - Returns its colour.
    fn pod_colour(holds) {
        if holds == PodKind::Rapid { // y: #rapid
            palette::RAPID
        } else { // y: #not_rapid
            if holds == PodKind::Spread { // y: #spread
                palette::SPREAD
            } else { // y: #shield
                palette::SHIELD
            }
        }
    }

    /// Draws a rock: a disc of its size, with a darker core; crystal is blue, and iron is rust with a crack once hit.
    ///
    /// - `rock`: the rock.
    /// - `window`: the Y `injected` parameter.
    fn draw_rock(rock, window) {
        let round_i32 = kind_of(rock.size).radius.round();
        let radius = round_i32;
        let round_i32_2 = rock.at.x.round();
        let x = round_i32_2;
        let round_i32_3 = rock.at.y.round();
        let y = round_i32_3;
        if rock.made_of == Material::Crystal { // y: #blue
            window.circle(x, y, radius, palette::CRYSTAL);
            window.circle(x, y, radius - 4, palette::CRYSTAL_CORE);
        } else { // y: #not_blue
            if rock.made_of == Material::Iron { // y: #rust
                window.circle(x, y, radius, palette::IRON);
                window.circle(x, y, radius - 4, palette::IRON_CORE);
                draw_crack(rock, x, y, radius, window);
            } else { // y: #grey
                window.circle(x, y, radius, palette::ROCK);
                window.circle(x, y, radius - 4, palette::ROCK_CORE);
            }
        }
    }

    /// Draws a crack across an iron rock that has been hit and not yet broken.
    ///
    /// - `rock`: the rock.
    /// - `x`: its centre across.
    /// - `y`: its centre down.
    /// - `radius`: its radius.
    /// - `window`: the Y `injected` parameter.
    fn draw_crack(rock, x, y, radius, window) {
        let taken = belt::IRON_HITS - rock.hits_left.min(belt::IRON_HITS);
        if taken == 0 { // y: #whole
        } else { // y: #cracked
            window.line(x - radius, y - radius / 2, x + radius / 2, y + radius, 2, palette::IRON);
        }
    }

    /// Draws the ship: a triangle pointing the way it heads.
    ///
    /// - `ship`: the ship.
    /// - `window`: the Y `injected` parameter.
    fn draw_ship(ship, window) {
        let k0_0_f64 = 0.0;
        let across = Vector { x: k0_0_f64 - ship.heading.y, y: ship.heading.x };
        let k18_0_f64 = 18.0;
        let nose = plus(&ship.at, &scaled(&ship.heading, k18_0_f64));
        let kneg12_0_f64 = -12.0;
        let back = plus(&ship.at, &scaled(&ship.heading, kneg12_0_f64));
        let kneg11_0_f64 = -11.0;
        let left = plus(&back, &scaled(&across, kneg11_0_f64));
        let k11_0_f64 = 11.0;
        let right = plus(&back, &scaled(&across, k11_0_f64));
        edge(&nose, &left, window);
        edge(&left, &right, window);
        edge(&right, &nose, window);
    }

    /// Draws one edge of the ship.
    ///
    /// - `from`: where it starts.
    /// - `to`: where it ends.
    /// - `window`: the Y `injected` parameter.
    fn edge(from, to, window) {
        let round_i32 = from.x.round();
        let round_i32_2 = from.y.round();
        let round_i32_3 = to.x.round();
        let round_i32_4 = to.y.round();
        window.line(round_i32, round_i32_2, round_i32_3, round_i32_4, 2, palette::SHIP);
    }

    /// Whether a ship is drawn in this frame: a guarded ship blinks, four times a second.
    ///
    /// - `ship`: the ship.
    /// - Returns whether it is drawn.
    fn shown_now(ship) {
        let k0_0_f64 = 0.0;
        if ship.guarded > k0_0_f64 { // y: #guarded
            let k8_0_f64 = 8.0;
            let round_i32 = (ship.guarded * k8_0_f64).round();
            round_i32 % 2 == 0
        } else { // y: #unguarded
            true
        }
    }

    /// Draws the title screen: the name, how to play, and the best ten.
    ///
    /// - `best`: the best ten, best first.
    /// - `window`: the Y `injected` parameter.
    fn draw_title(best, window) {
        window.clear(palette::SPACE);
        window.write("SHATTERBELT", 460, 160, 64, palette::TEXT);
        window.write("Left and Right, or A and D, turn. Up or W thrusts. Space fires.", 300, 230, 26, palette::TEXT);
        window.write("Press Space or Enter to launch.", 470, 280, 26, palette::MARKED);
        draw_best(best, None, 360, window);
    }

    /// Draws how a game ended, and the best ten with its score marked.
    ///
    /// - `ended`: what the game ended with.
    /// - `best`: the best ten to show, best first.
    /// - `place`: where the game's score is among them, if it is.
    /// - `warning`: what went wrong keeping the score, or nothing.
    /// - `window`: the Y `injected` parameter.
    fn draw_standing(ended, best, place, warning, window) {
        window.clear(palette::SPACE);
        window.write("GAME OVER", 500, 160, 56, palette::TEXT);
        window.write(&format!("Score {}, in wave {}. Press Space or Enter.", ended.score, ended.wave), 400, 220, 28, palette::TEXT);
        window.write(warning.as_str(), 400, 260, 24, palette::MARKED);
        draw_best(best, place, 320, window);
    }

    /// Draws the best ten, one line each, from a height down, marking one place.
    ///
    /// - `best`: the best ten, best first.
    /// - `place`: the place to mark, if any.
    /// - `top`: the height of the first line, in pixels from the top.
    /// - `window`: the Y `injected` parameter.
    fn draw_best(best, place, top, window) {
        let y = top;
        for &one in best { // y: #one, else #none_kept
            window.write(&format!("{}.  {}   wave {}", one.place, one.score, one.wave), 540, y, 26, shade_of(&one, place));
            y += 32;
        }
    }

    /// The colour a line of the best ten is written in: the place just won stands out.
    ///
    /// - `one`: the kept score.
    /// - `place`: the place just won, if any.
    /// - Returns the colour.
    fn shade_of(one, place) {
        if place == Some(one.place) { // y: #won
            palette::MARKED
        } else { // y: #others
            palette::TEXT
        }
    }
}

/// The Y facet `raids`: how drones come, fly, fire and are shot down, and what they do to the ship.
mod raids {
    use super::*;

    /// The drones that cross the field and shoot.
    mod drones {
        use super::*;

        /// How far from its centre a large drone is hit, in pixels.
        const LARGE_RADIUS = 20.0;

        /// How far from its centre a hunter is hit, in pixels.
        const HUNTER_RADIUS = 11.0;

        /// How fast a large drone crosses, in pixels a second.
        const LARGE_SPEED = 110.0;

        /// How fast a hunter crosses, in pixels a second.
        const HUNTER_SPEED = 165.0;

        /// What shooting down a large drone is worth.
        const LARGE_WORTH = 250;

        /// What shooting down a hunter is worth.
        const HUNTER_WORTH = 700;

        /// How many steps a large drone waits between two shots: 1.3 s.
        const LARGE_RELOAD = 78;

        /// How many steps a hunter waits between two shots: 1 s.
        const HUNTER_RELOAD = 60;

        /// How many steps a new drone waits before its first shot: 0.8 s.
        const FIRST_SHOT = 48;

        /// How fast a drone's shot flies, in pixels a second.
        const SHOT_SPEED = 330.0;

        /// How long a drone's shot lasts, in seconds.
        const SHOT_LIFE = 1.8;

        /// The first wave a hunter may come in.
        const HUNTER_FROM = 3;

        /// The share of that wave's drones that are hunters, in hundredths.
        const HUNTER_FIRST = 20;

        /// How many hundredths more of each later wave's drones are hunters.
        const HUNTER_MORE = 8;

        /// The most of a wave's drones that are hunters, in hundredths.
        const HUNTER_MOST = 70;

        /// The share of drones shot down that leave a pod.
        const POD_SHARE = 0.5;

        /// The least time a wave waits for a drone, before the pace of later waves, in seconds.
        const SHORTEST_WAIT = 13.0;

        /// How much longer it may wait, in seconds.
        const LONGER_WAIT = 9.0;

        /// How far beyond its side of the field a drone comes in, in pixels.
        const COMING_IN = 30.0;

        /// How far beyond the other side a drone is gone, in pixels.
        const GONE_BEYOND = 40.0;

        /// The widest a hunter misses the ship, as the tangent of the angle, and the narrowest it gets in later waves.
        const WIDEST_MISS = 0.45;

        const NARROWEST_MISS = 0.06;
    }

    /// What a drone is like: how big, how fast, what it is worth, and how many steps it waits between two shots.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct DroneKind {
        radius,
        speed,
        worth,
        reload,
    }

    /// How long a wave waits for its next drone: 13 to 22 s in wave 1, six hundredths less each wave after, down to 0.45 of
    /// that.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - Returns the wait, in seconds.
    fn drone_wait(game) {
        let sooner = (6 * (game.wave.max(1) - 1)).min(55);
        let value_f64 = 100 - sooner;
        let k100_0_f64 = 100.0;
        let pace = value_f64 / k100_0_f64;
        (drones::SHORTEST_WAIT + rolled(game) * drones::LONGER_WAIT) * pace
    }

    /// The share of a wave's drones that are hunters: none before wave 3, a fifth in wave 3, and eight hundredths more each
    /// wave after, to at most seven tenths.
    ///
    /// - `wave`: the wave, from 1.
    /// - Returns the share, from 0 up to 1.
    fn hunter_share(wave) {
        if wave < drones::HUNTER_FROM { // y: #early
            let k0_0_f64 = 0.0;
            k0_0_f64
        } else { // y: #hunting
            let hundredths = (drones::HUNTER_FIRST + drones::HUNTER_MORE * (wave - drones::HUNTER_FROM)).min(drones::HUNTER_MOST);
            let hundredths_f64 = hundredths;
            let k100_0_f64 = 100.0;
            hundredths_f64 / k100_0_f64
        }
    }

    /// What a drone is like: a hunter is small, fast, worth 700 and fires every second; a large drone is worth 250 and fires
    /// every 1.3 s.
    ///
    /// - `hunter`: whether it is a hunter.
    /// - Returns what it is like.
    fn kind_of_drone(hunter) {
        if hunter { // y: #hunting
            DroneKind { radius: drones::HUNTER_RADIUS, speed: drones::HUNTER_SPEED, worth: drones::HUNTER_WORTH, reload: drones::HUNTER_RELOAD }
        } else { // y: #large
            DroneKind { radius: drones::LARGE_RADIUS, speed: drones::LARGE_SPEED, worth: drones::LARGE_WORTH, reload: drones::LARGE_RELOAD }
        }
    }

    /// Sends a drone, moves the drones and their shots a step on, and lets the drones fire. A drone flies straight across;
    /// one past the far side is gone.
    ///
    /// - `game`: the game, which changes.
    fn fly_drones(game) {
        send_drone(game);
        game.zaps = flown(&game.zaps);
        let crossing = game.drones.clone(); // y: a copy, because `game.drones` is replaced while `crossing` is read
        game.drones = List::new();
        for &one in &crossing { // y: #one, else #no_drone
            let moved = Drone { at: plus(&one.at, &scaled(&one.velocity, handling::STEP)), velocity: one.velocity, hunter: one.hunter, fire_steps: one.fire_steps.max(1) - 1 };
            let k0_0_f64 = 0.0;
            if moved.at.x < k0_0_f64 - drones::GONE_BEYOND || moved.at.x > field::WIDTH + drones::GONE_BEYOND { // y: #gone
                continue;
            } else { // y: #across
                let fired = drone_fire(game, &moved);
                game.drones.push(fired);
            }
        }
    }

    /// Sends a drone in from one side when no drone is in the field, a wave's rock is, and the wave has waited long
    /// enough.
    ///
    /// - `game`: the game, which changes.
    fn send_drone(game) {
        if game.drones.is_empty() && !game.wave_due && !game.rocks.is_empty() { // y: #waiting
            game.drone_in -= handling::STEP;
            let k0_0_f64 = 0.0;
            if game.drone_in <= k0_0_f64 { // y: #due
                let sent = new_drone(game);
                game.drones.push(sent);
                game.drone_in = drone_wait(game);
            } else { // y: #not_yet
            }
        } else { // y: #busy
        }
    }

    /// A new drone, a hunter for the wave's share of rolls, coming in from the left or the right at a random height
    /// between 15% and 85% of the field's.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - Returns the drone.
    fn new_drone(game) {
        let hunter = rolled(game) < hunter_share(game.wave);
        let speed = kind_of_drone(hunter).speed;
        let k0_15_f64 = 0.15;
        let k0_7_f64 = 0.7;
        let y = field::HEIGHT * (k0_15_f64 + k0_7_f64 * rolled(game));
        let k0_5_f64 = 0.5;
        if rolled(game) < k0_5_f64 { // y: #from_left
            let k0_0_f64 = 0.0;
            let k0_0_f64_2 = 0.0;
            Drone { at: Vector { x: k0_0_f64 - drones::COMING_IN, y }, velocity: Vector { x: speed, y: k0_0_f64_2 }, hunter, fire_steps: drones::FIRST_SHOT }
        } else { // y: #from_right
            let k0_0_f64_3 = 0.0;
            let k0_0_f64_4 = 0.0;
            Drone { at: Vector { x: field::WIDTH + drones::COMING_IN, y }, velocity: Vector { x: k0_0_f64_3 - speed, y: k0_0_f64_4 }, hunter, fire_steps: drones::FIRST_SHOT }
        }
    }

    /// Lets a drone fire, when it has waited long enough and is over the field: then it waits again.
    ///
    /// - `game`: the game, which changes.
    /// - `one`: the drone.
    /// - Returns the drone.
    fn drone_fire(game, one) {
        if one.fire_steps == 0 && { let k0_0_f64 = 0.0; one.at.x > k0_0_f64 } && one.at.x < field::WIDTH { // y: #firing
            let direction = aim(game, one);
            game.zaps.push(Shot { at: one.at, velocity: scaled(&direction, drones::SHOT_SPEED), left: drones::SHOT_LIFE });
            let reloaded = *one;
            reloaded.fire_steps = kind_of_drone(one.hunter).reload;
            reloaded
        } else { // y: #holding
            *one
        }
    }

    /// Which way a drone fires: a hunter at the ship, if it is in the field, missing by up to 0.45 less 0.04 a wave, and at
    /// least 0.06; otherwise in a random direction. The miss is the tangent of the angle off, since Y has no trigonometry.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `one`: the drone.
    /// - Returns a vector of length 1.
    fn aim(game, one) {
        if one.hunter && game.flying { // y: #hunting
            let towards = unit(&Vector { x: game.ship.at.x - one.at.x, y: game.ship.at.y - one.at.y });
            let k0_04_f64 = 0.04;
            let wave_f64 = game.wave;
            let widest = (drones::WIDEST_MISS - k0_04_f64 * wave_f64).max(drones::NARROWEST_MISS);
            let k2_0_f64 = 2.0;
            let k1_0_f64 = 1.0;
            let off = (rolled(game) * k2_0_f64 - k1_0_f64) * widest;
            let k0_0_f64 = 0.0;
            unit(&plus(&towards, &scaled(&Vector { x: k0_0_f64 - towards.y, y: towards.x }, off)))
        } else { // y: #anywhere
            random_direction(game)
        }
    }

    /// Shoots down every drone a shot touches, and uses the shots up.
    ///
    /// - `game`: the game, which changes.
    fn shoot_drones(game) {
        let crossing = game.drones.clone(); // y: a copy, because `game.drones` is replaced while `crossing` is read
        game.drones = List::new();
        for &one in &crossing { // y: #one, else #no_drone
            let reach = kind_of_drone(one.hunter).radius;
            if shot_near(&game.shots, &one.at, reach) { // y: #struck
                game.shots = shots_away(&game.shots, &one.at, reach);
                down(game, &one);
            } else { // y: #missed
                game.drones.push(one);
            }
        }
    }

    /// Whether any of the shots is near a point.
    ///
    /// - `shots`: the shots.
    /// - `at`: the point.
    /// - `reach`: how near, in pixels.
    /// - Returns whether one is.
    fn shot_near(shots, at, reach) {
        for &one in shots { // y: #one, else #no_shots
            if distance(&one.at, at) < reach { // y: #close
                return true;
            } else { // y: #far
                continue;
            }
        }
        false
    }

    /// The shots that are not near a point.
    ///
    /// - `shots`: the shots.
    /// - `at`: the point.
    /// - `reach`: how near, in pixels.
    /// - Returns the shots further off.
    fn shots_away(shots, at, reach) {
        let kept = List::new();
        for &one in shots { // y: #one, else #no_shots
            if distance(&one.at, at) < reach { // y: #close
                continue;
            } else { // y: #far
                kept.push(one);
            }
        }
        kept
    }

    /// Shoots a drone down: its worth is scored, and it leaves a pod for half the rolls of the dice.
    ///
    /// - `game`: the game, which changes.
    /// - `one`: the drone.
    fn down(game, one) {
        score_hit(game, kind_of_drone(one.hunter).worth);
        award_ships(game);
        if rolled(game) < drones::POD_SHARE { // y: #dropped
            let left_behind = new_pod(game, one.at);
            game.pods.push(left_behind);
        } else { // y: #kept
        }
    }

    /// Hurts the ship with every drone that touches it, and downs the drone, as if shot.
    ///
    /// - `game`: the game, which changes.
    fn ram_drones(game) {
        let crossing = game.drones.clone(); // y: a copy, because `game.drones` is replaced while `crossing` is read
        game.drones = List::new();
        for &one in &crossing { // y: #one, else #no_drone
            if exposed(game) && distance(&game.ship.at, &one.at) < kind_of_drone(one.hunter).radius + handling::SHIP_RADIUS { // y: #rammed
                hurt(game);
                down(game, &one);
            } else { // y: #clear
                game.drones.push(one);
            }
        }
    }

    /// Hurts the ship with a drone's shot that touches it, which is used up.
    ///
    /// - `game`: the game, which changes.
    fn zap_ship(game) {
        let flying = game.zaps.clone(); // y: a copy, because `game.zaps` is replaced while `flying` is read
        game.zaps = List::new();
        for &one in &flying { // y: #one, else #no_zap
            if exposed(game) && distance(&game.ship.at, &one.at) < handling::SHIP_RADIUS { // y: #struck
                hurt(game);
            } else { // y: #missed
                game.zaps.push(one);
            }
        }
    }
}

/// The Y facet `flight`: flying one game alone.
mod flight {
    use super::*;

    /// A game just started, and the player who now flies it.
    #[derive(Clone, Debug, PartialEq)]
    struct Launched {
        game,
        pilot,
    }

    /// Why a game ended before its last ship was lost.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum FlightEnd {
        WindowClosed,
    }

    /// Starts a game alone, from a new seed: wave 1 comes 1.5 s later, with three ships and no score.
    ///
    /// - `onlooker`, `random`: the Y `injected` parameters.
    /// - Returns the new game and its pilot.
    fn launch(onlooker, random) {
        let index_below_u64 = random.index_below(2147483646);
        let seed = index_below_u64 + 1;
        Launched { game: new_game(seed), pilot: onlooker.turned_into("player.pilot") }
    }

    /// Flies a game, a step of 1/60 s at a time, each step drawn, until every ship is lost.
    ///
    /// - `game`: the game, which changes.
    /// - `pilot`, `cockpit`: the Y `injected` parameters.
    /// - Returns what the game ended with.
    /// - Fails `WindowClosed`: the window was closed during the game.
    async fn fly(game, pilot, cockpit) {
        let last_step = cockpit.now();
        while !game.over { // y: #going, else #over_already
            if cockpit.closed() { // y: #closed
                return Err(FlightEnd::WindowClosed);
            } else { // y: #open
                let held = controls_from(&cockpit.keys_held());
                last_step = catch_up(game, &held, last_step, cockpit.now());
                cockpit.show(game).await;
            }
        }
        Ok(Summary { score: game.score, wave: game.wave })
    }

    /// Moves a game on one step for each step time that has passed since its last step, so that a slow frame does not
    /// slow the game.
    ///
    /// - `game`: the game, which changes.
    /// - `held`: what the pilot holds down.
    /// - `last_step`: when the game last stepped.
    /// - `now`: the time now.
    /// - Returns when the game last stepped once it has caught up.
    fn catch_up(game, held, last_step, now) {
        let step = last_step;
        while !game.over && now - step >= pacing::STEP_TIME { // y: #due, else #not_due
            advance(game, held);
            step += pacing::STEP_TIME;
        }
        step
    }
}

/// The Y facet `steering`: what the pilot holds down, and how the ship turns and thrusts.
mod steering {
    use super::*;

    /// How a ship handles, and how it fires. A step is 1/60 s.
    mod handling {
        use super::*;

        /// The length of a step, in seconds.
        const STEP = 0.016666666666666666;

        /// The cosine of the turn in one step: 4.4 radians a second, for a step.
        const TURN_COSINE = 0.9973123159156969;

        /// The sine of the turn in one step.
        const TURN_SINE = 0.07326762260964392;

        /// What thrust adds to the speed in a second, in pixels a second.
        const THRUST = 340.0;

        /// The fastest a ship flies, in pixels a second.
        const TOP_SPEED = 430.0;

        /// What the speed is multiplied by in a step without thrust: e^(-0.6/60).
        const DRAG = 0.9900498337491681;

        /// How far from its centre a ship is hit, in pixels.
        const SHIP_RADIUS = 14.0;

        /// How fast a shot flies, in pixels a second.
        const SHOT_SPEED = 640.0;

        /// How long a shot lasts, in seconds.
        const SHOT_LIFE = 0.95;

        /// The least time between two shots of fresh presses, in seconds.
        const FRESH_FIRE = 0.1;

        /// The time between two shots while Space is held, in seconds.
        const HELD_FIRE = 0.24;

        /// The most shots of one ship in flight.
        const MOST_SHOTS = 5;

        /// The time between two shots while Space is held, with rapid fire, in seconds.
        const RAPID_FIRE = 0.075;

        /// The most shots in flight with rapid fire.
        const MOST_RAPID_SHOTS = 8;

        /// The most shots in flight with spread shot.
        const MOST_SPREAD_SHOTS = 9;

        /// The cosine of the angle between a spread's shots: 0.2 radians.
        const SPREAD_COSINE = 0.9800665778412416;

        /// The sine of that angle.
        const SPREAD_SINE = 0.19866933079506122;
    }

    /// What the pilot holds down in a step.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    struct Controls {
        left,
        right,
        thrust,
        fire,
        blink,
    }

    /// What the pilot holds down, from the keys held: Left or A, Right or D, Up or W, Space, and Down or S.
    ///
    /// - `held`: the keys held.
    /// - Returns the controls.
    fn controls_from(held) {
        Controls { left: either(held, Key::Left, Key::A), right: either(held, Key::Right, Key::D), thrust: either(held, Key::Up, Key::W), fire: held.contains(&Key::Space), blink: either(held, Key::Down, Key::S) }
    }

    /// Whether either of two keys is held.
    ///
    /// - `held`: the keys held.
    /// - `one`: a key.
    /// - `other`: another key.
    /// - Returns whether one of them is held.
    fn either(held, one, other) {
        held.contains(&one) || held.contains(&other)
    }

    /// Turns, thrusts and moves the ship, if it is in the field.
    ///
    /// - `game`: the game, which changes.
    /// - `controls`: what the pilot holds down.
    fn steer(game, controls) {
        if game.flying { // y: #aboard
            game.ship = handled(&game.ship, controls);
        } else { // y: #waiting
        }
    }

    /// A ship one step on: turned, thrust or slowed, moved across edges that wrap, and a step less guarded.
    ///
    /// - `before`: the ship.
    /// - `controls`: what the pilot holds down.
    /// - Returns the ship a step on.
    fn handled(before, controls) {
        let heading = turned_right(&turned_left(&before.heading, controls.left), controls.right);
        let velocity = thrusted(&before.velocity, &heading, controls.thrust);
        let k0_0_f64 = 0.0;
        Ship { at: wrapped(&plus(&before.at, &scaled(&velocity, handling::STEP))), velocity, heading, guarded: (before.guarded - handling::STEP).max(k0_0_f64) }
    }

    /// A heading turned left by a step's turn, when the pilot turns left.
    ///
    /// - `heading`: the way the ship points.
    /// - `turning`: whether the pilot turns left.
    /// - Returns the way it points after the step.
    fn turned_left(heading, turning) {
        if turning { // y: #left
            let c = handling::TURN_COSINE;
            let s = handling::TURN_SINE;
            unit(&Vector { x: heading.x * c + heading.y * s, y: heading.y * c - heading.x * s })
        } else { // y: #straight
            *heading
        }
    }

    /// A heading turned right by a step's turn, when the pilot turns right.
    ///
    /// - `heading`: the way the ship points.
    /// - `turning`: whether the pilot turns right.
    /// - Returns the way it points after the step.
    fn turned_right(heading, turning) {
        if turning { // y: #right
            let c = handling::TURN_COSINE;
            let s = handling::TURN_SINE;
            unit(&Vector { x: heading.x * c - heading.y * s, y: heading.y * c + heading.x * s })
        } else { // y: #straight
            *heading
        }
    }

    /// A ship's velocity after a step: thrust adds to it, up to the top speed; without thrust it slows.
    ///
    /// - `velocity`: the velocity.
    /// - `heading`: the way the ship points.
    /// - `thrusting`: whether the pilot thrusts.
    /// - Returns the velocity after the step.
    fn thrusted(velocity, heading, thrusting) {
        if thrusting { // y: #pushing
            capped(&plus(velocity, &scaled(heading, handling::THRUST * handling::STEP)))
        } else { // y: #coasting
            scaled(velocity, handling::DRAG)
        }
    }

    /// A velocity no faster than the top speed.
    ///
    /// - `velocity`: the velocity.
    /// - Returns the velocity, slowed to the top speed if it is faster.
    fn capped(velocity) {
        let speed = length(velocity);
        if speed > handling::TOP_SPEED { // y: #too_fast
            scaled(velocity, handling::TOP_SPEED / speed)
        } else { // y: #within
            *velocity
        }
    }
}

/// The Y facet `blinks`: how the ship blinks ahead, and recharges.
mod blinks {
    use super::*;

    /// How a ship blinks.
    mod jumping {
        use super::*;

        /// How far ahead a blink puts the ship, in pixels.
        const DISTANCE = 230.0;

        /// How many steps a blink takes to recharge: 3 s.
        const RECHARGE = 180;

        /// How long nothing can hurt the ship after a blink, in seconds.
        const GUARD = 0.5;
    }

    /// Blinks the ship ahead when Down is pressed afresh, the ship is in the field and its blink has recharged; otherwise
    /// the blink recharges a step.
    ///
    /// - `game`: the game, which changes.
    /// - `controls`: what the pilot holds down.
    fn blink(game, controls) {
        if controls.blink && !game.blink_held && game.flying && game.blink_steps == 0 { // y: #blinking
            game.ship = blinked(&game.ship);
            game.blink_steps = jumping::RECHARGE;
        } else { // y: #recharging
            game.blink_steps = game.blink_steps.max(1) - 1;
        }
        game.blink_held = controls.blink;
    }

    /// A ship blinked: 230 pixels ahead of where it points, across edges that wrap, and guarded for at least 0.5 s.
    ///
    /// - `before`: the ship.
    /// - Returns the ship, blinked.
    fn blinked(before) {
        Ship { at: wrapped(&plus(&before.at, &scaled(&before.heading, jumping::DISTANCE))), velocity: before.velocity, heading: before.heading, guarded: before.guarded.max(jumping::GUARD) }
    }
}

/// The Y facet `guns`: how the ship fires, and how its shots fly.
mod guns {
    use super::*;

    /// Fires a shot when Space is held and the ship may fire.
    ///
    /// - `game`: the game, which changes.
    /// - `controls`: what the pilot holds down.
    fn fire(game, controls) {
        if controls.fire && may_shoot(game) { // y: #shooting
            game.shots.extend(volley(&game.ship, game.gun));
            let k0_0_f64 = 0.0;
            game.since_shot = k0_0_f64;
        } else { // y: #holding_fire
            game.since_shot += handling::STEP;
        }
        game.trigger_held = controls.fire;
    }

    /// Whether the ship may fire in this step: it is in the field, its next volley keeps it within the most shots its gun
    /// has in flight, and it has waited long enough since its last.
    ///
    /// - `game`: the game.
    /// - Returns whether it may.
    fn may_shoot(game) {
        let waited = game.since_shot + handling::STEP;
        let room = list::count(&game.shots) <= most_in_flight(game.gun) - volley_size(game.gun);
        game.flying && waited >= reload_time(game.trigger_held, game.gun) && room
    }

    /// How many shots a gun fires at once: three with spread shot, and one otherwise.
    ///
    /// - `firing`: the gun.
    /// - Returns the shots.
    fn volley_size(firing) {
        if firing == Gun::Spread { // y: #three
            3
        } else { // y: #one
            1
        }
    }

    /// The most shots a gun has in flight: eight with rapid fire, nine with spread shot, and five otherwise.
    ///
    /// - `firing`: the gun.
    /// - Returns the shots.
    fn most_in_flight(firing) {
        if firing == Gun::Rapid { // y: #rapid
            handling::MOST_RAPID_SHOTS
        } else { // y: #not_rapid
            if firing == Gun::Spread { // y: #spread
                handling::MOST_SPREAD_SHOTS
            } else { // y: #plain
                handling::MOST_SHOTS
            }
        }
    }

    /// The shots a ship fires at once: with spread shot one straight ahead and one 0.2 radians to each side, and
    /// otherwise one straight ahead.
    ///
    /// - `ship`: the ship.
    /// - `firing`: the gun.
    /// - Returns the shots.
    fn volley(ship, firing) {
        if firing == Gun::Spread { // y: #spread
            let k0_0_f64 = 0.0;
            let left = turned_by(ship, handling::SPREAD_COSINE, k0_0_f64 - handling::SPREAD_SINE);
            let right = turned_by(ship, handling::SPREAD_COSINE, handling::SPREAD_SINE);
            list![shot_from(&left), shot_from(ship), shot_from(&right)]
        } else { // y: #straight
            list![shot_from(ship)]
        }
    }

    /// A ship turned by an angle, clockwise on the screen for a positive sine.
    ///
    /// - `before`: the ship.
    /// - `cosine`: the angle's cosine.
    /// - `sine`: the angle's sine.
    /// - Returns the ship, pointing the new way.
    fn turned_by(before, cosine, sine) {
        let h = before.heading;
        Ship { at: before.at, velocity: before.velocity, heading: Vector { x: h.x * cosine - h.y * sine, y: h.y * cosine + h.x * sine }, guarded: before.guarded }
    }

    /// How long a ship waits between two shots: less for a fresh press than while Space is held, unless it has rapid fire.
    ///
    /// - `held`: whether Space was held in the step before.
    /// - `firing`: the gun.
    /// - Returns the time between shots, in seconds.
    fn reload_time(held, firing) {
        if held { // y: #holding
            if firing == Gun::Rapid { // y: #rapid
                handling::RAPID_FIRE
            } else { // y: #steady
                handling::HELD_FIRE
            }
        } else { // y: #pressed
            handling::FRESH_FIRE
        }
    }

    /// A shot fired from a ship: from its nose, forward.
    ///
    /// - `ship`: the ship.
    /// - Returns the shot.
    fn shot_from(ship) {
        Shot { at: plus(&ship.at, &scaled(&ship.heading, handling::SHIP_RADIUS)), velocity: scaled(&ship.heading, handling::SHOT_SPEED), left: handling::SHOT_LIFE }
    }

    /// Shots a step on, without those whose time is up.
    ///
    /// - `shots`: the shots.
    /// - Returns the shots still flying.
    fn flown(shots) {
        let kept = List::new();
        for &one in shots { // y: #one, else #no_shots
            let moved = Shot { at: wrapped(&plus(&one.at, &scaled(&one.velocity, handling::STEP))), velocity: one.velocity, left: one.left - handling::STEP };
            let k0_0_f64 = 0.0;
            if moved.left <= k0_0_f64 { // y: #spent
                continue;
            } else { // y: #lasting
                kept.push(moved);
            }
        }
        kept
    }
}

/// The Y facet `pickups`: how a pod is dropped, drifts, is collected and wears off.
mod pickups {
    use super::*;

    /// What broken crystal leaves behind.
    mod pods {
        use super::*;

        /// The share of broken crystal rocks that leaves a pod.
        const DROP_SHARE = 0.22;

        /// How far from its centre a pod is collected, in pixels.
        const RADIUS = 13.0;

        /// How fast a pod drifts, in pixels a second.
        const SPEED = 25.0;

        /// How many steps a pod lasts: 9 s.
        const LASTS = 540;

        /// How many steps rapid fire or spread shot lasts: 10 s.
        const POWER_LASTS = 600;

        /// How long nothing can hurt a ship after its shield takes a hit, in seconds.
        const SHIELD_GUARD = 1.0;
    }

    /// Leaves a pod where a broken crystal rock was, for 22 rolls of the dice in a hundred; other rock leaves none and rolls
    /// nothing.
    ///
    /// - `game`: the game, which changes.
    /// - `rock`: the rock broken.
    fn drop_pod(game, rock) {
        if rock.made_of == Material::Crystal { // y: #crystal
            if rolled(game) < pods::DROP_SHARE { // y: #dropped
                let dropped_pod = new_pod(game, rock.at);
                game.pods.push(dropped_pod);
            } else { // y: #kept
            }
        } else { // y: #not_crystal
        }
    }

    /// A new pod, drifting off from a point in a random direction, and holding what the dice say.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `at`: where it is.
    /// - Returns the pod.
    fn new_pod(game, at) {
        let velocity = scaled(&random_direction(game), pods::SPEED);
        let holds = pod_kind_of(rolled(game));
        Pod { at, velocity, holds, steps_left: pods::LASTS }
    }

    /// What a pod holds, from a roll of the dice: rapid fire, spread shot or a shield, a third of the rolls each.
    ///
    /// - `roll`: the roll, from 0 up to 1.
    /// - Returns what it holds.
    fn pod_kind_of(roll) {
        let k3_0_f64 = 3.0;
        let thirds = roll * k3_0_f64;
        let k1_0_f64 = 1.0;
        if thirds < k1_0_f64 { // y: #first
            PodKind::Rapid
        } else { // y: #not_first
            let k2_0_f64 = 2.0;
            if thirds < k2_0_f64 { // y: #second
                PodKind::Spread
            } else { // y: #third
                PodKind::Shield
            }
        }
    }

    /// Pods a step on, across edges that wrap, without those whose time is up.
    ///
    /// - `pods`: the pods.
    /// - Returns the pods still in the field.
    fn pods_on(pods) {
        let kept = List::new();
        for &one in pods { // y: #one, else #no_pod
            let left = one.steps_left.max(1) - 1;
            if left == 0 { // y: #gone
                continue;
            } else { // y: #drifting
                kept.push(Pod { at: wrapped(&plus(&one.at, &scaled(&one.velocity, handling::STEP))), velocity: one.velocity, holds: one.holds, steps_left: left });
            }
        }
        kept
    }

    /// Collects every pod the ship touches.
    ///
    /// - `game`: the game, which changes.
    fn collect_pods(game) {
        let drifting = game.pods.clone(); // y: a copy, because `game.pods` is replaced while `drifting` is read
        game.pods = List::new();
        for &one in &drifting { // y: #one, else #no_pod
            if game.flying && distance(&game.ship.at, &one.at) < pods::RADIUS + handling::SHIP_RADIUS { // y: #touched
                take(game, one.holds);
            } else { // y: #missed
                game.pods.push(one);
            }
        }
    }

    /// Gives the ship what a pod holds: a shield, or rapid fire or spread shot for 10 s in place of any power it had.
    ///
    /// - `game`: the game, which changes.
    /// - `holds`: what the pod holds.
    fn take(game, holds) {
        if holds == PodKind::Shield { // y: #shield
            game.shielded = true;
        } else { // y: #power
            game.power_steps = pods::POWER_LASTS;
            if holds == PodKind::Rapid { // y: #rapid
                game.gun = Gun::Rapid;
            } else { // y: #spread
                game.gun = Gun::Spread;
            }
        }
    }

    /// Wears a power down a step: when its 10 s are up, the gun is plain again.
    ///
    /// - `game`: the game, which changes.
    fn wear_off(game) {
        game.power_steps = game.power_steps.max(1) - 1;
        if game.power_steps == 0 { // y: #worn
            game.gun = Gun::Plain;
        } else { // y: #lasting
        }
    }
}

/// The Y facet `ranking`: where a score stands among the best ten.
mod ranking {
    use super::*;

    /// A score as kept, version 1.
    #[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
    struct KeptScore {
        place,
        score,
        wave,
    }

    /// How a `kept_score` is stored: by its `place`, its other fields separated by `;`, and each earlier version read and migrated.
    impl Schema for KeptScore {
        const NAME = "kept_score";
        const VERSION = 1;

        fn key(self) {
            self.place.to_string()
        }

        fn encode(self) {
            [self.score.to_string(), self.wave.to_string()].join(";")
        }

        fn decode(key, version, text) {
            let place = key.parse().map_err(|_| format!("`{key}` is not a place"))?;
            let fields = text.split(';').collect_vec_str();
            match (version, fields.as_slice()) {
                (1, [score_text, wave_text]) => {
                    let score = score_text.parse().map_err(|_| format!("`{score_text}` is not a score"))?;
                    let wave = wave_text.parse().map_err(|_| format!("`{wave_text}` is not a wave"))?;
                    Ok(KeptScore { place, score, wave })
                }
                _ => Err(format!("not a kept_score of version {version}")),
            }
        }
    }

    /// The best ten after a game, and where the game's score is among them.
    #[derive(Clone, Debug, PartialEq, Eq)]
    struct Standing {
        best,
        place,
    }

    /// The best ten after a game: with its score in its place, if it is above zero and beats the tenth best or fewer
    /// than ten are kept.
    ///
    /// - `best`: the best ten before the game, best first.
    /// - `ended`: what the game ended with.
    /// - Returns the best ten after it, and the score's place among them.
    fn placed(best, ended) {
        let position = place_among(&best, ended.score);
        if ended.score > 0 && position <= 10 { // y: #kept
            Standing { best: inserted(&best, position, ended), place: Some(position) }
        } else { // y: #not_kept
            Standing { best, place: None }
        }
    }

    /// The place a score would take among the best ten: below every kept score as good or better, so that a tie places
    /// it below the older one.
    ///
    /// - `best`: the best ten, best first.
    /// - `score`: the score.
    /// - Returns its place, from 1.
    fn place_among(best, score) {
        let place = 1;
        for &one in best { // y: #one, else #none_kept
            if one.score >= score { // y: #ahead
                place += 1;
            } else { // y: #behind
                continue;
            }
        }
        place
    }

    /// The best ten with a game's score put in at its place: those below move down one, and the eleventh drops out.
    ///
    /// - `best`: the best ten, best first.
    /// - `position`: the game's place.
    /// - `ended`: what the game ended with.
    /// - Returns the best ten, best first.
    fn inserted(best, position, ended) {
        let out = List::new();
        for &one in best { // y: #one, else #none_kept
            let moved = KeptScore { place: moved_down(one.place, position), score: one.score, wave: one.wave };
            if moved.place <= 10 { // y: #within
                out.push(moved);
            } else { // y: #dropped
                continue;
            }
        }
        out.push(KeptScore { place: position, score: ended.score, wave: ended.wave });
        List::from(list::sorted(&out))
    }

    /// A kept score's place once a new score is put in: one lower if it is at the new score's place or below.
    ///
    /// - `place`: the kept score's place.
    /// - `position`: the new score's place.
    /// - Returns its place after.
    fn moved_down(place, position) {
        if place >= position { // y: #below
            place + 1
        } else { // y: #above
            place
        }
    }
}

/// The Y facet `breaking`: how rock drifts, is hit and breaks into smaller pieces, and what it does to a ship that rams it.
mod breaking {
    use super::*;

    /// How the belt comes.
    mod belt {
        use super::*;

        /// How many large rocks wave 1 has.
        const FIRST_ROCKS = 4;

        /// The most large rocks a wave has.
        const MOST_ROCKS = 14;

        /// The least distance from the ship a rock appears at, in pixels.
        const CLEAR_DISTANCE = 240.0;

        /// How long after launch wave 1 comes, in seconds.
        const FIRST_DELAY = 1.5;

        /// How long after a wave is cleared the next comes, in seconds.
        const NEXT_DELAY = 2.5;

        /// The share of a wave's rocks that is crystal.
        const CRYSTAL_SHARE = 0.18;

        /// The first wave with iron rock in it.
        const IRON_FROM = 3;

        /// The share of that wave's rocks that is iron, in hundredths.
        const IRON_FIRST = 10;

        /// How many hundredths more of each later wave's rocks is iron.
        const IRON_MORE = 4;

        /// The most of a wave's rocks that is iron, in hundredths.
        const IRON_MOST = 30;

        /// The hits that break an iron rock.
        const IRON_HITS = 2;
    }

    /// What a size of rock is like.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct RockKind {
        radius,
        worth,
        speed,
    }

    /// Rocks a step on.
    ///
    /// - `rocks`: the rocks.
    /// - Returns the rocks moved.
    fn drifted(rocks) {
        let out = List::new();
        for &one in rocks { // y: #one, else #no_rock
            out.push(Rock { at: wrapped(&plus(&one.at, &scaled(&one.velocity, handling::STEP))), velocity: one.velocity, size: one.size, made_of: one.made_of, hits_left: one.hits_left });
        }
        out
    }

    /// Breaks every rock a shot touches, and uses the shots up.
    ///
    /// - `game`: the game, which changes.
    fn shoot_rocks(game) {
        let rocks = game.rocks.clone(); // y: a copy, because `game.rocks` is replaced while `rocks` is read
        game.rocks = List::new();
        for &one in &rocks { // y: #one, else #no_rock
            if touched_by(&game.shots, &one) { // y: #struck
                game.shots = missing(&game.shots, &one);
                hit(game, &one);
            } else { // y: #missed
                game.rocks.push(one);
            }
        }
    }

    /// Hits a rock with a shot: it breaks if that was its last hit, and is otherwise left in the field with a hit fewer to go.
    ///
    /// - `game`: the game, which changes.
    /// - `rock`: the rock hit.
    fn hit(game, rock) {
        let left = rock.hits_left.max(1) - 1;
        if left == 0 { // y: #broken
            break_up(game, rock);
        } else { // y: #dented
            let still = *rock;
            still.hits_left = left;
            game.rocks.push(still);
        }
    }

    /// Whether any of the shots touches a rock.
    ///
    /// - `shots`: the shots.
    /// - `rock`: the rock.
    /// - Returns whether one does.
    fn touched_by(shots, rock) {
        for &one in shots { // y: #one, else #no_shots
            let k0_0_f64 = 0.0;
            if within_reach(&one.at, rock, k0_0_f64) { // y: #hit
                return true;
            } else { // y: #passed
                continue;
            }
        }
        false
    }

    /// The shots that do not touch a rock.
    ///
    /// - `shots`: the shots.
    /// - `rock`: the rock.
    /// - Returns the shots that miss it.
    fn missing(shots, rock) {
        let kept = List::new();
        for &one in shots { // y: #one, else #no_shots
            let k0_0_f64 = 0.0;
            if within_reach(&one.at, rock, k0_0_f64) { // y: #hit
                continue;
            } else { // y: #passed
                kept.push(one);
            }
        }
        kept
    }

    /// Whether a point is within a rock, or within a distance of its edge.
    ///
    /// - `point`: the point.
    /// - `rock`: the rock.
    /// - `margin`: how far outside its edge still counts, in pixels.
    /// - Returns whether the point is that close.
    fn within_reach(point, rock, margin) {
        distance(point, &rock.at) < kind_of(rock.size).radius + margin
    }

    /// Breaks a rock: its worth is scored, and its pieces join the belt.
    ///
    /// - `game`: the game, which changes.
    /// - `rock`: the rock broken.
    fn break_up(game, rock) {
        score_hit(game, kind_of(rock.size).worth * worth_times(rock.made_of));
        award_ships(game);
        let pieces = pieces_of(game, rock);
        game.rocks.extend(pieces);
        drop_pod(game, rock);
    }

    /// The pieces a broken rock leaves: a large one medium pieces, a medium one small pieces, and a small one nothing.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `rock`: the rock broken.
    /// - Returns the pieces, flying off in random directions.
    fn pieces_of(game, rock) {
        match rock.size {
            RockSize::Large => split(game, rock, RockSize::Medium), // y: #broken.large
            RockSize::Medium => split(game, rock, RockSize::Small), // y: #broken.medium
            _ => List::new(), // y: #broken.small
        }
    }

    /// The pieces of a broken rock, a size smaller and of what it was made of: three of crystal, two of anything else.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `rock`: the rock broken.
    /// - `size`: the pieces' size.
    /// - Returns the pieces.
    fn split(game, rock, size) {
        let first = piece(game, rock.at, size, rock.made_of);
        let second = piece(game, rock.at, size, rock.made_of);
        if rock.made_of == Material::Crystal { // y: #three
            list![first, second, piece(game, rock.at, size, rock.made_of)]
        } else { // y: #two
            list![first, second]
        }
    }

    /// What rock's worth is multiplied by for what it is made of: crystal is worth double, and iron triple.
    ///
    /// - `made_of`: what the rock is made of.
    /// - Returns the multiplier.
    fn worth_times(made_of) {
        if made_of == Material::Crystal { // y: #crystal
            2
        } else { // y: #not_crystal
            if made_of == Material::Iron { // y: #iron
                3
            } else { // y: #stone
                1
            }
        }
    }

    /// The hits a new rock takes to break, for what it is made of: two for iron, one for anything else.
    ///
    /// - `made_of`: what the rock is made of.
    /// - Returns the hits.
    fn hits_for(made_of) {
        if made_of == Material::Iron { // y: #iron
            belt::IRON_HITS
        } else { // y: #brittle
            1
        }
    }

    /// A new rock of a size at a point, flying off in a random direction, at up to half again its size's least speed.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `at`: where the rock is.
    /// - `size`: its size.
    /// - `made_of`: what it is made of.
    /// - Returns the rock.
    fn piece(game, at, size, made_of) {
        let k1_0_f64 = 1.0;
        let k0_5_f64 = 0.5;
        let speed = kind_of(size).speed * (k1_0_f64 + k0_5_f64 * rolled(game));
        Rock { at, velocity: scaled(&random_direction(game), speed), size, made_of, hits_left: hits_for(made_of) }
    }

    /// What a size of rock is like: large rock is slow, and small rock fast and worth the most.
    ///
    /// - `size`: the size.
    /// - Returns its radius, worth and speed.
    fn kind_of(size) {
        match size {
            RockSize::Large => { let k46_0_f64 = 46.0; let k40_0_f64 = 40.0; RockKind { radius: k46_0_f64, worth: 25, speed: k40_0_f64 } }, // y: #sized.large
            RockSize::Medium => { let k24_0_f64 = 24.0; let k70_0_f64 = 70.0; RockKind { radius: k24_0_f64, worth: 60, speed: k70_0_f64 } }, // y: #sized.medium
            _ => { let k12_0_f64 = 12.0; let k100_0_f64 = 100.0; RockKind { radius: k12_0_f64, worth: 120, speed: k100_0_f64 } }, // y: #sized.small
        }
    }

    /// Loses the ship to a rock that touches it, unless it is still guarded.
    ///
    /// - `game`: the game, which changes.
    fn ram_rocks(game) {
        if game.flying && { let k0_0_f64 = 0.0; game.ship.guarded <= k0_0_f64 } { // y: #exposed
            crash(game);
        } else { // y: #safe
        }
    }

    /// Hurts the ship with the first rock that touches it, which breaks as if shot; a ship its shield has just guarded is
    /// hurt by no other rock in the same step.
    ///
    /// - `game`: the game, which changes.
    fn crash(game) {
        let rocks = game.rocks.clone(); // y: a copy, because `game.rocks` is replaced while `rocks` is read
        game.rocks = List::new();
        for &one in &rocks { // y: #one, else #no_rock
            if exposed(game) && within_reach(&game.ship.at, &one, handling::SHIP_RADIUS) { // y: #rammed
                hurt(game);
                break_up(game, &one);
            } else { // y: #clear
                game.rocks.push(one);
            }
        }
    }
}

/// The Y facet `scores`: the best ten, as this computer keeps them.
mod scores {
    use super::*;

    /// Reads the best ten, best first, to show on the title screen.
    ///
    /// - `onlooker`, `store`: the Y `injected` parameters.
    /// - Returns the best ten, best first.
    /// - Fails `Unreadable`: a kept score could not be read.
    fn show_best(onlooker, store) {
        let best = store.read()?;
        Ok(best)
    }

    /// Keeps a game's score among the best ten, if it is above zero and beats the tenth best, and gives the best ten with
    /// its place among them.
    ///
    /// - `ended`: what the game ended with.
    /// - `pilot`, `store`: the Y `injected` parameters.
    /// - Returns the best ten after the game, and the score's place among them.
    /// - Fails `Unreadable`: a kept score could not be read.
    /// - Fails `Unwritable`: the best ten could not be written.
    fn keep_score(ended, pilot, store) {
        let best = store.read()?;
        let now = placed(best, ended);
        if now.place.is_some() { // y: #improved
            store.write(&now.best)?;
            Ok(now)
        } else { // y: #unchanged
            Ok(now)
        }
    }
}

/// The Y facet `scoring`: what hits are worth, streaks included, and the ships high scores earn.
mod scoring {
    use super::*;

    /// How hits in quick succession are worth more.
    mod streaking {
        /// The most steps between two hits of a streak: 1.6 s.
        const WINDOW = 96;

        /// How many hits raise the multiplier by one.
        const HITS_A_LEVEL = 5;
    }

    /// Scores a hit: it goes on the streak if it came within 1.6 s of the last, and starts a new one otherwise, and its
    /// worth is multiplied by what the streak has reached.
    ///
    /// - `game`: the game, which changes.
    /// - `worth`: what the hit is worth alone.
    fn score_hit(game, worth) {
        if game.since_hit <= streaking::WINDOW { // y: #going_on
            game.streak += 1;
        } else { // y: #ended
            game.streak = 1;
        }
        game.since_hit = 0;
        game.score += worth * multiplier(game.streak);
    }

    /// What a streak multiplies a hit's worth by: one more for every five hits, up to four.
    ///
    /// - `streak`: the hits in the streak.
    /// - Returns the multiplier.
    fn multiplier(streak) {
        if streak > 3 * streaking::HITS_A_LEVEL { // y: #fourth
            4
        } else { // y: #below_fourth
            if streak > 2 * streaking::HITS_A_LEVEL { // y: #third
                3
            } else { // y: #below_third
                if streak > streaking::HITS_A_LEVEL { // y: #second
                    2
                } else { // y: #first
                    1
                }
            }
        }
    }

    /// Earns another ship for every 10,000 points.
    ///
    /// - `game`: the game, which changes.
    fn award_ships(game) {
        if game.score >= game.next_extra { // y: #earned
            game.spare += 1;
            game.next_extra += lives::EXTRA_EVERY;
        } else { // y: #not_yet
        }
    }
}

/// The Y facet `losing`: how the ship is hurt, lost and brought back.
mod losing {
    use super::*;

    /// How a pilot's ships go.
    mod lives {
        use super::*;

        /// The ships a game starts with.
        const SHIPS = 3;

        /// How long a lost ship takes to come back, in seconds.
        const BACK_AFTER = 2.0;

        /// How long nothing can hurt a new ship, in seconds.
        const GUARDED_FOR = 3.0;

        /// The points that earn another ship.
        const EXTRA_EVERY = 10000;
    }

    /// A new ship: at the centre, still, pointing up, and guarded.
    ///
    /// - Returns the ship.
    fn new_ship() {
        let k2_0_f64 = 2.0;
        let k2_0_f64_2 = 2.0;
        let k0_0_f64 = 0.0;
        let k0_0_f64_2 = 0.0;
        let k0_0_f64_3 = 0.0;
        let kneg1_0_f64 = -1.0;
        Ship { at: Vector { x: field::WIDTH / k2_0_f64, y: field::HEIGHT / k2_0_f64_2 }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, heading: Vector { x: k0_0_f64_3, y: kneg1_0_f64 }, guarded: lives::GUARDED_FOR }
    }

    /// Whether something can hurt the ship: it is in the field and no longer guarded.
    ///
    /// - `game`: the game.
    /// - Returns whether it can.
    fn exposed(game) {
        game.flying && { let k0_0_f64 = 0.0; game.ship.guarded <= k0_0_f64 }
    }

    /// Hurts the ship: a shield takes the hit and is gone, and nothing hurts the ship for 1 s; without one, the ship is
    /// lost.
    ///
    /// - `game`: the game, which changes.
    fn hurt(game) {
        if game.shielded { // y: #shielded
            game.shielded = false;
            game.ship.guarded = pods::SHIELD_GUARD;
        } else { // y: #bare
            lose_ship(game);
        }
    }

    /// Takes the ship out of the field, ending its streak: another comes back 2 s later if one is left, and otherwise the
    /// game is over.
    ///
    /// - `game`: the game, which changes.
    fn lose_ship(game) {
        game.flying = false;
        game.streak = 0;
        game.gun = Gun::Plain;
        game.power_steps = 0;
        game.shielded = false;
        if game.spare > 0 { // y: #spare_left
            game.spare -= 1;
            game.coming_back = true;
            game.back_in = lives::BACK_AFTER;
        } else { // y: #last
            game.over = true;
        }
    }

    /// Brings a lost ship back at the centre, when it is due.
    ///
    /// - `game`: the game, which changes.
    fn bring_back(game) {
        if game.coming_back { // y: #returning
            game.back_in -= handling::STEP;
            let k0_0_f64 = 0.0;
            if game.back_in <= k0_0_f64 { // y: #due
                game.coming_back = false;
                game.flying = true;
                game.ship = new_ship();
            } else { // y: #not_yet
            }
        } else { // y: #in_the_field
        }
    }
}

/// The Y facet `session`: playing in a window: the title screen, a game, and its score, one after another until the window is closed. What strings the use cases together at the touchpoint; `main` calls it.
mod session {
    use super::*;

    /// Plays Shatterbelt in a window, one game after another, until the window is closed.
    ///
    /// - `onlooker`, `cockpit`, `store`, `random`: the Y `injected` parameters.
    async fn play(onlooker, cockpit, store, random) {
        let open = true;
        while open { // y: #again
            open = one_round(onlooker, cockpit, store, random).await;
        }
    }

    /// The title screen, and a game if the player asks for one.
    ///
    /// - `onlooker`, `cockpit`, `store`, `random`: the Y `injected` parameters.
    /// - Returns whether the window is still open.
    async fn one_round(onlooker, cockpit, store, random) {
        let best = best_or_nothing(onlooker, store);
        if cockpit.title(&best).await { // y: #asked
            one_game(onlooker, cockpit, store, random).await
        } else { // y: #closed
            false
        }
    }

    /// The best ten for the title screen; none when they could not be read, and games play as usual.
    ///
    /// - `onlooker`, `store`: the Y `injected` parameters.
    /// - Returns the best ten, best first.
    fn best_or_nothing(onlooker, store) {
        match show_best(onlooker, store) {
            Ok(read) => read, // y: #read.shown
            Err(_) => List::new(), // y: #read.unreadable
        }
    }

    /// Launches a game, flies it, and keeps its score.
    ///
    /// - `onlooker`, `cockpit`, `store`, `random`: the Y `injected` parameters.
    /// - Returns whether the window is still open.
    async fn one_game(onlooker, cockpit, store, random) {
        let started = launch(onlooker, random);
        let game = started.game;
        let pilot = started.pilot;
        {
            // y: inject(pilot = pilot)
            let pilot = pilot;
            match fly(&mut game, &mut pilot, cockpit).await {
                Ok(flown) => { // y: #flown.over
                    return afterwards(&flown, &mut pilot, cockpit, store).await;
                }
                Err(_) => { // y: #flown.closed
                    return false;
                }
            }
        }
    }

    /// Keeps a game's score, and shows where it stands; when the best ten could not be read or written, the score is
    /// shown alone, and the pilot is told why.
    ///
    /// - `ended`: what the game ended with.
    /// - `pilot`, `cockpit`, `store`: the Y `injected` parameters.
    /// - Returns whether the window is still open.
    async fn afterwards(ended, pilot, cockpit, store) {
        match keep_score(ended, pilot, store) {
            Ok(kept) => cockpit.after(ended, &kept.best, kept.place, &YString::new("")).await, // y: #kept.done
            Err(kept) => cockpit.after(ended, &List::new(), None, &complaint(&kept)).await, // y: #kept.failed
        }
    }

    /// What the pilot is told when the best ten could not be used.
    ///
    /// - `error`: why.
    /// - Returns the line to show.
    fn complaint(error) {
        match error {
            BestTenError::Unreadable { .. } => YString::new("The best ten could not be read, so your score was not kept."), // y: #why.unreadable
            _ => YString::new("The best ten could not be saved, so your score will not be there next time."), // y: #why.unwritable
        }
    }
}

/// The Y facet `geometry`: the field, and the vectors everything in it moves by.
mod geometry {
    use super::*;

    /// The field the game is flown in, in pixels.
    mod field {
        use super::*;

        const WIDTH = 1280.0;

        const HEIGHT = 800.0;
    }

    /// A point or a velocity in the field: in pixels, or in pixels a second, x to the right and y down.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Vector {
        x,
        y,
    }

    /// The sum of two vectors.
    ///
    /// - `a`: one.
    /// - `b`: the other.
    /// - Returns their sum.
    fn plus(a, b) {
        Vector { x: a.x + b.x, y: a.y + b.y }
    }

    /// A vector multiplied by a number.
    ///
    /// - `v`: the vector.
    /// - `by`: the number.
    /// - Returns the vector, that many times as long.
    fn scaled(v, by) {
        Vector { x: v.x * by, y: v.y * by }
    }

    /// How long a vector is.
    ///
    /// - `v`: the vector.
    /// - Returns its length.
    fn length(v) {
        (v.x * v.x + v.y * v.y).sqrt()
    }

    /// A vector of length 1, the same way as one that is longer than nothing.
    ///
    /// - `v`: the vector.
    /// - Returns the vector of length 1.
    fn unit(v) {
        let k1_0_f64 = 1.0;
        scaled(v, k1_0_f64 / length(v))
    }

    /// The distance between two points, straight across the field.
    ///
    /// - `a`: one.
    /// - `b`: the other.
    /// - Returns the distance, in pixels.
    fn distance(a, b) {
        length(&Vector { x: a.x - b.x, y: a.y - b.y })
    }

    /// A point in the field: one past an edge comes back at the opposite one.
    ///
    /// - `point`: the point.
    /// - Returns the point in the field.
    fn wrapped(point) {
        Vector { x: wrapped_across(point.x, field::WIDTH), y: wrapped_across(point.y, field::HEIGHT) }
    }

    /// A position along one side of the field, wrapped into it.
    ///
    /// - `value`: the position.
    /// - `size`: the side's length.
    /// - Returns the position from 0 up to the side's length.
    fn wrapped_across(value, size) {
        let beyond = value;
        let k0_0_f64 = 0.0;
        if beyond < k0_0_f64 { // y: #beyond.before
            beyond + size
        } else if beyond >= size { // y: #beyond.after
            beyond - size
        } else { // y: #beyond.within
            beyond
        }
    }
}

/// The Y facet `world`: everything a game holds: the ship, the rock, the shots, the pods and the drones, and the game itself.
mod world {
    use super::*;

    /// The sizes of rock.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum RockSize {
        Large,
        Medium,
        Small,
    }

    /// What rock is made of.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum Material {
        Stone,
        Crystal,
        Iron,
    }

    /// What a pod holds.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum PodKind {
        Rapid,
        Spread,
        Shield,
    }

    /// How the ship's gun fires.
    #[derive(Clone, Copy, Debug, PartialEq, Eq)]
    enum Gun {
        Plain,
        Rapid,
        Spread,
    }

    /// A rock in the belt.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Rock {
        at,
        velocity,
        size,
        made_of,
        hits_left,
    }

    /// A shot in flight.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Shot {
        at,
        velocity,
        left,
    }

    /// A pod drifting in the field.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Pod {
        at,
        velocity,
        holds,
        steps_left,
    }

    /// A drone crossing the field.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Drone {
        at,
        velocity,
        hunter,
        fire_steps,
    }

    /// A ship.
    #[derive(Clone, Copy, Debug, PartialEq)]
    struct Ship {
        at,
        velocity,
        heading,
        guarded,
    }

    /// The game's own source of random numbers: a Park and Miller generator, which gives the same numbers on every
    /// machine.
    #[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
    struct Dice {
        state,
    }

    /// A game in progress.
    #[derive(Clone, Debug, PartialEq)]
    struct Game {
        seed,
        dice,
        ship,
        flying,
        spare,
        score,
        next_extra,
        wave,
        wave_due,
        wave_in,
        coming_back,
        back_in,
        since_shot,
        trigger_held,
        blink_steps,
        blink_held,
        shots,
        rocks,
        pods,
        gun,
        power_steps,
        shielded,
        drones,
        zaps,
        drone_in,
        streak,
        since_hit,
        over,
    }

    /// What a game ended with.
    #[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
    struct Summary {
        score,
        wave,
    }
}

/// The Y facet `rolling`: the game's dice: every random number a game uses comes from them, so a seed gives the same game.
mod rolling {
    use super::*;

    /// Rolls the game's dice: a number from 0 up to 1, and the dice moved on.
    ///
    /// - `game`: the game, whose dice move on.
    /// - Returns the number.
    fn rolled(game) {
        let next = game.dice.state * 48271 % 2147483647;
        game.dice = Dice { state: next };
        let value_f64 = next - 1;
        let k2147483646_0_f64 = 2147483646.0;
        value_f64 / k2147483646_0_f64
    }

    /// A random direction.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - Returns a vector of length 1.
    fn random_direction(game) {
        let k2_0_f64 = 2.0;
        let k1_0_f64 = 1.0;
        let across = rolled(game) * k2_0_f64 - k1_0_f64;
        let k1_0_f64_2 = 1.0;
        let down = (k1_0_f64_2 - across * across).sqrt();
        let k0_5_f64 = 0.5;
        if rolled(game) < k0_5_f64 { // y: #upward
            let k0_0_f64 = 0.0;
            Vector { x: across, y: k0_0_f64 - down }
        } else { // y: #downward
            Vector { x: across, y: down }
        }
    }
}


/// The Y facet `stepping`: a new game, and what one step does to it, in order.
mod stepping {
    use super::*;

    /// A new game from a seed: wave 1 is 1.5 s away, the ship is at the centre, and two more ships are waiting.
    ///
    /// - `seed`: the seed, from 1 to 2,147,483,646.
    /// - Returns the game.
    fn new_game(seed) {
        let k0_0_f64 = 0.0;
        let k1_0_f64 = 1.0;
        Game { seed, dice: Dice { state: seed }, ship: new_ship(), flying: true, spare: lives::SHIPS - 1, score: 0, next_extra: lives::EXTRA_EVERY, wave: 0, wave_due: true, wave_in: belt::FIRST_DELAY, coming_back: false, back_in: k0_0_f64, since_shot: k1_0_f64, trigger_held: false, blink_steps: 0, blink_held: false, shots: List::new(), rocks: List::new(), pods: List::new(), gun: Gun::Plain, power_steps: 0, shielded: false, drones: List::new(), zaps: List::new(), drone_in: drones::SHORTEST_WAIT + drones::LONGER_WAIT, streak: 0, since_hit: 0, over: false }
    }

    /// Moves a game on by one step: the ship handles, fires, blinks and moves; the shots and the rock move; shots break rock,
    /// rock breaks the ship; and lost ships and new waves come when they are due.
    ///
    /// - `game`: the game, which changes.
    /// - `controls`: what the pilot holds down in this step.
    fn advance(game, controls) {
        require(!game.over, "game::advance#playing");
        game.since_hit += 1;
        steer(game, controls);
        fire(game, controls);
        blink(game, controls);
        drift(game);
        fly_drones(game);
        shoot_rocks(game);
        shoot_drones(game);
        ram_rocks(game);
        ram_drones(game);
        zap_ship(game);
        collect_pods(game);
        wear_off(game);
        bring_back(game);
        clear_wave(game);
        start_wave_when_due(game);
    }

    /// Moves the shots and the rock a step on, across edges that wrap; shots whose time is up are gone.
    ///
    /// - `game`: the game, which changes.
    fn drift(game) {
        game.shots = flown(&game.shots);
        game.rocks = drifted(&game.rocks);
        game.pods = pods_on(&game.pods);
    }
}

/// The Y facet `waves`: how a wave is cleared, when the next comes, and where its rock appears.
mod waves {
    use super::*;

    /// When no rock is left and no wave is on its way, the next wave is due 2.5 s later.
    ///
    /// - `game`: the game, which changes.
    fn clear_wave(game) {
        if game.rocks.is_empty() && !game.wave_due { // y: #cleared
            game.wave_due = true;
            game.wave_in = belt::NEXT_DELAY;
        } else { // y: #rock_left
        }
    }

    /// Starts the wave on its way, when it is due.
    ///
    /// - `game`: the game, which changes.
    fn start_wave_when_due(game) {
        if game.wave_due { // y: #coming
            game.wave_in -= handling::STEP;
            let k0_0_f64 = 0.0;
            if game.wave_in <= k0_0_f64 { // y: #due
                game.wave_due = false;
                game.wave += 1;
                let made = new_rocks(game, rocks_in_wave(game.wave));
                game.rocks.extend(made);
                game.drone_in = drone_wait(game);
            } else { // y: #not_yet
            }
        } else { // y: #none_coming
        }
    }

    /// How many large rocks a wave has: four in wave 1, and one more each wave, up to fourteen.
    ///
    /// - `wave`: the wave, from 1.
    /// - Returns the large rocks.
    fn rocks_in_wave(wave) {
        (belt::FIRST_ROCKS + wave - 1).min(belt::MOST_ROCKS)
    }

    /// New large rocks at the edges of the field, of stone, crystal or iron for the wave the game is in.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - `count`: how many.
    /// - Returns the rocks.
    fn new_rocks(game, count) {
        let out = List::new();
        for each in 0..count { // y: #each, else #none
            let spot = edge_spot(game);
            let made_of = material_of(rolled(game), iron_share(game.wave));
            out.push(piece(game, clear_of(&spot, &game.ship.at), RockSize::Large, made_of));
        }
        out
    }

    /// What a wave's rock is made of, from a roll of the dice: iron for the wave's share of rolls, crystal for the next 18
    /// in a hundred, and stone otherwise.
    ///
    /// - `roll`: the roll, from 0 up to 1.
    /// - `iron`: the wave's share of iron, from 0 up to 1.
    /// - Returns what the rock is made of.
    fn material_of(roll, iron) {
        if roll < iron { // y: #ferrous
            Material::Iron
        } else { // y: #not_ferrous
            if roll < iron + belt::CRYSTAL_SHARE { // y: #crystal
                Material::Crystal
            } else { // y: #stone
                Material::Stone
            }
        }
    }

    /// The share of a wave's rocks that is iron: none before wave 3, a tenth in wave 3, and four hundredths more each wave
    /// after, to at most three tenths.
    ///
    /// - `wave`: the wave, from 1.
    /// - Returns the share, from 0 up to 1.
    fn iron_share(wave) {
        if wave < belt::IRON_FROM { // y: #early
            let k0_0_f64 = 0.0;
            k0_0_f64
        } else { // y: #ferrous
            let hundredths = (belt::IRON_FIRST + belt::IRON_MORE * (wave - belt::IRON_FROM)).min(belt::IRON_MOST);
            let hundredths_f64 = hundredths;
            let k100_0_f64 = 100.0;
            hundredths_f64 / k100_0_f64
        }
    }

    /// A random point on the top or the left edge of the field.
    ///
    /// - `game`: the game, whose dice are rolled.
    /// - Returns the point.
    fn edge_spot(game) {
        let along = rolled(game);
        let k0_5_f64 = 0.5;
        if rolled(game) < k0_5_f64 { // y: #top
            let k0_0_f64 = 0.0;
            Vector { x: along * field::WIDTH, y: k0_0_f64 }
        } else { // y: #left
            let k0_0_f64_2 = 0.0;
            Vector { x: k0_0_f64_2, y: along * field::HEIGHT }
        }
    }

    /// A point on an edge where a rock may appear: the one given, unless it is within 240 pixels of the ship; then the
    /// point on the top edge half the field across from the ship.
    ///
    /// - `spot`: the point.
    /// - `ship`: where the ship is.
    /// - Returns where the rock appears.
    fn clear_of(spot, ship) {
        if distance(spot, ship) < belt::CLEAR_DISTANCE { // y: #too_close
            let k2_0_f64 = 2.0;
            let k0_0_f64 = 0.0;
            Vector { x: wrapped_across(ship.x + field::WIDTH / k2_0_f64, field::WIDTH), y: k0_0_f64 }
        } else { // y: #far_enough
            *spot
        }
    }
}
