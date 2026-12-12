//! Lowered from `y/src/shatterbelt/flying.test.y`. Each test says, in a comment, the path its Y source declares it covers.
//! An `or fail` in a test's `given` or `when` lowers to `expect`: a failure there fails the test.

use super::*;
use y_window::{block_on, Frame};

/// A game in wave 1 with no rock in it yet: its ship at the centre, still and pointing up, no longer guarded, and two more
/// ships waiting.
///
/// - Returns the game.
fn in_flight() -> Game {
    let mut game = new_game(7);
    let k0_0_f64: f64 = 0.0;
    game.ship.guarded = k0_0_f64;
    game.wave = 1;
    game.wave_due = false;
    game
}

/// A rock that drifts.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `speed_x`: how fast it drifts across, in pixels a second.
/// - `speed_y`: how fast it drifts down, in pixels a second.
/// - `size`: its size.
/// - Returns the rock.
fn drifting_rock(x: f64, y: f64, speed_x: f64, speed_y: f64, size: RockSize) -> Rock {
    Rock { at: Vector { x, y }, velocity: Vector { x: speed_x, y: speed_y }, size, made_of: Material::Stone, hits_left: 1 }
}

/// A rock that stays where it is.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `size`: its size.
/// - Returns the rock.
fn resting_rock(x: f64, y: f64, size: RockSize) -> Rock {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Rock { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, size, made_of: Material::Stone, hits_left: 1 }
}

/// A shot that stays where it is, with half a second left.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - Returns the shot.
fn resting_shot(x: f64, y: f64) -> Shot {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    let k0_5_f64: f64 = 0.5;
    Shot { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, left: k0_5_f64 }
}

/// Frames that each hold the same keys down.
///
/// - `keys`: the keys held.
/// - `count`: how many frames.
/// - Returns the frames.
fn holding(keys: List<Key>, count: u32) -> List<Frame> {
    List::from(list::repeated(Frame { keys: (keys).to_vec(), clicks: Vec::new() }, count))
}

/// Frames that hold Up and Space, then a frame with nothing held, then one that presses Space: a game flown, then the
/// scores shown until the player goes on.
///
/// - `count`: how many frames hold Up and Space.
/// - Returns the frames.
fn flown_then_going_on(count: u32) -> List<Frame> {
    let mut out = holding(list![Key::Up, Key::Space], count);
    out.push(Frame::default());
    out.push(Frame { keys: vec![Key::Space], clicks: Vec::new() });
    out
}

/// Frames that press Space and let it go, one frame each, over and over.
///
/// - `count`: how many presses.
/// - Returns the frames.
fn tapping(count: u32) -> List<Frame> {
    let mut out: List<Frame> = List::new();
    while list::count(&out) < count * 2 { // y: #more, else #done
        out.push(Frame { keys: vec![Key::Space], clicks: Vec::new() });
        out.push(Frame::default());
    }
    out
}

/// Small rocks in a line up the middle of the field, each 24 pixels above the last, from just above a ship at the bottom.
///
/// - `count`: how many.
/// - Returns the rocks.
fn in_a_line(count: u32) -> List<Rock> {
    let mut out: List<Rock> = List::new();
    let mut y = 700.0;
    while list::count(&out) < count { // y: #more, else #done
        let k640_0_f64: f64 = 640.0;
        out.push(resting_rock(k640_0_f64, y, RockSize::Small));
        y -= 24.0;
    }
    out
}

/// A game whose ship sits at the bottom of the field, pointing up a line of small rocks.
///
/// - `count`: how many rocks.
/// - Returns the game.
fn under_a_line(count: u32) -> Game {
    let mut game = in_flight();
    let k640_0_f64: f64 = 640.0;
    let k780_0_f64: f64 = 780.0;
    game.ship.at = Vector { x: k640_0_f64, y: k780_0_f64 };
    game.rocks = in_a_line(count);
    game
}

/// A frame that presses Space, frames with nothing held, and another that presses Space.
///
/// - `gap`: how many frames with nothing held.
/// - Returns the frames.
fn firing_twice(gap: u32) -> List<Frame> {
    let mut out: List<Frame> = list![Frame { keys: vec![Key::Space], clicks: Vec::new() }];
    out.extend(holding(List::new(), gap));
    out.push(Frame { keys: vec![Key::Space], clicks: Vec::new() });
    out.extend(holding(List::new(), 30));
    out
}

/// A rock that stays where it is, of crystal.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `size`: its size.
/// - Returns the rock.
fn resting_crystal(x: f64, y: f64, size: RockSize) -> Rock {
    let mut crystal = resting_rock(x, y, size);
    crystal.made_of = Material::Crystal;
    crystal
}

/// A rock that stays where it is, of iron, with some of its hits left.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `size`: its size.
/// - `hits`: the hits it takes yet.
/// - Returns the rock.
fn resting_iron(x: f64, y: f64, size: RockSize, hits: u32) -> Rock {
    let mut iron = resting_rock(x, y, size);
    iron.made_of = Material::Iron;
    iron.hits_left = hits;
    iron
}

/// How many of the rocks are iron.
///
/// - `rocks`: the rocks.
/// - Returns how many.
fn iron_in(rocks: &List<Rock>) -> u32 {
    let mut found = 0;
    for &one in rocks { // y: #one, else #no_rock
        if one.made_of == Material::Iron { // y: #iron
            found += 1;
        } else { // y: #not_iron
            continue;
        }
    }
    found
}

/// A game in flight in a wave.
///
/// - `wave`: the wave, from 1.
/// - Returns the game.
fn in_wave(wave: u32) -> Game {
    let mut game = in_flight();
    game.wave = wave;
    game
}

/// A game with two hundred small rocks of one material in a grid, 60 pixels apart, with a shot resting on each, and the
/// ship at the bottom, clear of them.
///
/// - `made_of`: what the rocks are made of.
/// - Returns the game.
fn a_grid_shot_at(made_of: Material) -> Game {
    let mut game = in_flight();
    let k640_0_f64: f64 = 640.0;
    let k780_0_f64: f64 = 780.0;
    game.ship.at = Vector { x: k640_0_f64, y: k780_0_f64 };
    let mut rocks = List::new();
    let mut shots = List::new();
    let mut y = 100.0;
    while rocks.count() < 200 { // y: #rows, else #grid_done
        let mut x = 40.0;
        while { let k80_0_f64: f64 = 80.0; x < field::WIDTH - k80_0_f64 } { // y: #columns, else #row_done
            let mut one = resting_rock(x, y, RockSize::Small);
            one.made_of = made_of;
            rocks.push(one);
            shots.push(resting_shot(x, y));
            x += 60.0;
        }
        y += 60.0;
    }
    game.rocks = rocks;
    game.shots = shots;
    game
}

/// A pod that drifts across.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `speed_x`: how fast it drifts across, in pixels a second.
/// - `holds`: what it holds.
/// - Returns the pod.
fn drifting_pod(x: f64, y: f64, speed_x: f64, holds: PodKind) -> Pod {
    let k0_0_f64: f64 = 0.0;
    Pod { at: Vector { x, y }, velocity: Vector { x: speed_x, y: k0_0_f64 }, holds, steps_left: pods::LASTS }
}

/// A game whose ship sits at the centre on a pod, with one rock resting in a far corner, so that no wave comes.
///
/// - `holds`: what the pod holds.
/// - Returns the game.
fn on_a_pod(holds: PodKind) -> Game {
    let mut game = in_flight();
    game.rocks = list![resting_rock(1200.0_f64, 740.0_f64, RockSize::Small)];
    game.pods = list![drifting_pod(640.0_f64, 400.0_f64, 0.0_f64, holds)];
    game
}

/// Frames with nothing held, then frames that hold Space.
///
/// - `waiting`: how many frames with nothing held.
/// - `firing`: how many frames that hold Space.
/// - Returns the frames.
fn waiting_then_firing(waiting: u32, firing: u32) -> List<Frame> {
    let mut out = holding(List::new(), waiting);
    out.extend(holding(list![Key::Space], firing));
    out
}

/// Frames with nothing held, then frames that press Space and let it go, one frame each, over and over.
///
/// - `waiting`: how many frames with nothing held.
/// - `presses`: how many presses.
/// - Returns the frames.
fn waiting_then_tapping(waiting: u32, presses: u32) -> List<Frame> {
    let mut out = holding(List::new(), waiting);
    out.extend(tapping(presses));
    out
}

/// How many pods hold what.
///
/// - `pods`: the pods.
/// - `holds`: what they hold.
/// - Returns how many.
fn holding_pods(pods: &List<Pod>, holds: PodKind) -> u32 {
    let mut found = 0;
    for &one in pods { // y: #one, else #no_pod
        if one.holds == holds { // y: #same
            found += 1;
        } else { // y: #other
            continue;
        }
    }
    found
}

/// A game in wave 1 with one rock resting in a far corner, so that no wave is due, a drone due in the next step, and a
/// ship nothing can hurt for 100 s.
///
/// - Returns the game.
fn drone_on_the_way() -> Game {
    let mut game = in_flight();
    game.rocks = list![resting_rock(1200.0_f64, 740.0_f64, RockSize::Small)];
    let k0_01_f64: f64 = 0.01;
    game.drone_in = k0_01_f64;
    let k100_0_f64: f64 = 100.0;
    game.ship.guarded = k100_0_f64;
    game
}

/// A drone that stays where it is.
///
/// - `x`: where it is across.
/// - `y`: where it is down.
/// - `hunter`: whether it is a hunter.
/// - `steps`: how many steps until it may fire.
/// - Returns the drone.
fn resting_drone(x: f64, y: f64, hunter: bool, steps: u32) -> Drone {
    let k0_0_f64: f64 = 0.0;
    let k0_0_f64_2: f64 = 0.0;
    Drone { at: Vector { x, y }, velocity: Vector { x: k0_0_f64, y: k0_0_f64_2 }, hunter, fire_steps: steps }
}

/// New drones, one after another, for the wave the game is in.
///
/// - `game`: the game, whose dice are rolled.
/// - `count`: how many.
/// - Returns the drones.
fn drones_sent(game: &mut Game, count: u32) -> List<Drone> {
    let mut out: List<Drone> = List::new();
    while list::count(&out) < count { // y: #more, else #done
        let one = new_drone(game);
        out.push(one);
    }
    out
}

/// How many of the drones are hunters.
///
/// - `crossing`: the drones.
/// - Returns how many.
fn hunters_in(crossing: &List<Drone>) -> u32 {
    let mut found = 0;
    for &one in crossing { // y: #one, else #no_drone
        if one.hunter { // y: #hunting
            found += 1;
        } else { // y: #large
            continue;
        }
    }
    found
}

/// How many of the rocks are crystal.
///
/// - `rocks`: the rocks.
/// - Returns how many.
fn crystal_in(rocks: &List<Rock>) -> u32 {
    let mut found = 0;
    for &one in rocks { // y: #one, else #no_rock
        if one.made_of == Material::Crystal { // y: #crystal
            found += 1;
        } else { // y: #stone
            continue;
        }
    }
    found
}

/// A game that waits for a wave of fourteen large rocks, due in the next step.
///
/// - `wave`: the wave before it, from 13.
/// - Returns the game.
fn waiting_for_wave(wave: u32) -> Game {
    let mut game = in_flight();
    game.wave = wave;
    game.wave_due = true;
    let k0_01_f64: f64 = 0.01;
    game.wave_in = k0_01_f64;
    game
}

/// A frame that presses Down, frames with nothing held, and another that presses Down.
///
/// - `gap`: how many frames with nothing held.
/// - Returns the frames.
fn blinking_twice(gap: u32) -> List<Frame> {
    let mut out: List<Frame> = list![Frame { keys: vec![Key::Down], clicks: Vec::new() }];
    out.extend(holding(List::new(), gap));
    out.push(Frame { keys: vec![Key::Down], clicks: Vec::new() });
    out
}

/// A cockpit whose window shows these frames and is then closed, and whose clock moves on one step, 1/60 s, each frame.
///
/// - `frames`: the keys held in each frame.
/// - Returns the cockpit.
fn step_by_step(frames: List<Frame>) -> Cockpit {
    Cockpit { window: Window::fake_frames(frames.into_vec()), clock: Clock::fake(Duration::from_micros(16667)), forever: Forever::fake() }
}

/// A cockpit whose window shows these frames and is then closed, and whose clock moves on a quarter of a second, 15 steps,
/// each frame.
///
/// - `frames`: the keys held in each frame.
/// - Returns the cockpit.
fn quarter_by_quarter(frames: List<Frame>) -> Cockpit {
    Cockpit { window: Window::fake_frames(frames.into_vec()), clock: Clock::fake(Duration::from_millis(250)), forever: Forever::fake() }
}

/// A game from a seed, moved on a step at a time with the same keys held, without a window: the rules alone.
///
/// - `seed`: the seed.
/// - `keys`: the keys held at every step.
/// - `count`: the most steps.
/// - Returns the game.
fn replayed(seed: u64, keys: &List<Key>, count: u32) -> Game {
    let mut game = new_game(seed);
    let mut steps = 0;
    while !game.over && steps < count { // y: #going, else #over
        advance(&mut game, &controls_from(keys));
        steps += 1;
    }
    game
}

/// Whether every rock is at an edge of the field, and at least 240 pixels from a point.
///
/// - `rocks`: the rocks.
/// - `from`: the point.
/// - Returns whether they are.
fn at_the_edges_clear_of(rocks: &List<Rock>, from: &Vector) -> bool {
    let mut all = true;
    for &one in rocks { // y: #one, else #no_rock
        let k5_0_f64: f64 = 5.0;
        let at_an_edge = one.at.x < k5_0_f64 || { let k1275_0_f64: f64 = 1275.0; one.at.x > k1275_0_f64 } || { let k5_0_f64_2: f64 = 5.0; one.at.y < k5_0_f64_2 } || { let k795_0_f64: f64 = 795.0; one.at.y > k795_0_f64 };
        if !at_an_edge || { let k240_0_f64: f64 = 240.0; distance(&one.at, from) < k240_0_f64 } { // y: #wrong
            all = false;
        } else { // y: #right
            continue;
        }
    }
    all
}

#[test]
fn a_player_launches_a_game() {
    // y: covers use case launch_a_game
    let mut onlooker = Acting::given("player.onlooker");
    let mut random = Random::seeded(7);
    let started = launch(&mut onlooker, &mut random);
    let value_v = started.game.wave_due && started.game.wave == 0 && { let k1_5_f64: f64 = 1.5; started.game.wave_in == k1_5_f64 };
    assert!(value_v, "wave_one_coming");
    assert!(started.game.flying && started.game.spare == 2, "three_ships");
    assert!(started.game.score == 0, "no_score");
    assert!(started.pilot.role() == "player.pilot", "piloted");
}

#[test]
fn a_pilot_flies_a_game_to_its_end() {
    // y: covers use case fly_a_game
    let mut game = new_game(7);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = quarter_by_quarter(holding(list![Key::Up, Key::Space], 400));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit)).expect("when");
    assert!(game.over, "over");
    assert!(ended == Summary { score: game.score, wave: game.wave }, "scored");
    assert!(ended.score > 0, "something_scored");
    assert!(cockpit.window.frames_shown() < 400, "drawn_before_the_window_closed");
}

#[test]
fn a_window_closed_ends_a_game() {
    // y: covers use case fly_a_game > play.closed
    let mut game = new_game(7);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Up, Key::Space], 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Err(FlightEnd::WindowClosed), "closed");
    assert!(!game.over, "not_over");
    assert!(cockpit.window.frames_shown() == 30, "every_frame_drawn");
}

#[test]
fn a_player_flies_alone() {
    // y: covers journey fly_alone
    let mut onlooker = Acting::given("player.onlooker");
    let mut cockpit = quarter_by_quarter(flown_then_going_on(244));
    let mut store = BestTenStore { kept: Store::fake(&[]) };
    let mut random = Random::seeded(7);
    let open = block_on(one_game(&mut onlooker, &mut cockpit, &mut store, &mut random));
    assert!(open, "still_open");
    assert!(cockpit.window.written().iter().any(|line| line == "Score 1780   Wave 1   Ships 0"), "ended_with_a_score");
}

#[test]
fn left_turns_the_ship() {
    // y: covers requirement ship_handling > turns
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Left], 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let kneg0_0733_f64: f64 = -0.0733;
    let value_v = game.ship.heading.x > kneg0_0733_f64 && { let kneg0_0732_f64: f64 = -0.0732; game.ship.heading.x < kneg0_0732_f64 };
    assert!(value_v, "one_step_left");
    let kneg0_997_f64: f64 = -0.997;
    assert!(game.ship.heading.y < kneg0_997_f64, "still_up");
}

#[test]
fn d_turns_the_ship_at_its_rate() {
    // y: covers requirement ship_handling > turns
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::D], 15));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k0_890_f64: f64 = 0.890;
    let value_v = game.ship.heading.x > k0_890_f64 && { let k0_892_f64: f64 = 0.892; game.ship.heading.x < k0_892_f64 };
    assert!(value_v, "across");
    let kneg0_455_f64: f64 = -0.455;
    let value_v_2 = game.ship.heading.y > kneg0_455_f64 && { let kneg0_452_f64: f64 = -0.452; game.ship.heading.y < kneg0_452_f64 };
    assert!(value_v_2, "up");
}

#[test]
fn up_thrusts_the_ship() {
    // y: covers requirement ship_handling > thrusts
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Up], 60));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let kneg340_01_f64: f64 = -340.01;
    let value_v = game.ship.velocity.y > kneg340_01_f64 && { let kneg339_99_f64: f64 = -339.99; game.ship.velocity.y < kneg339_99_f64 };
    assert!(value_v, "speed");
}

#[test]
fn w_thrusts_to_the_top_speed() {
    // y: covers requirement ship_handling > thrusts
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::W], 120));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let kneg430_01_f64: f64 = -430.01;
    let value_v = game.ship.velocity.y > kneg430_01_f64 && { let kneg429_99_f64: f64 = -429.99; game.ship.velocity.y < kneg429_99_f64 };
    assert!(value_v, "top_speed");
}

#[test]
fn a_ship_slows_without_thrust() {
    // y: covers requirement ship_handling > thrusts
    let mut game = in_flight();
    let k100_0_f64: f64 = 100.0;
    let k0_0_f64: f64 = 0.0;
    game.ship.velocity = Vector { x: k100_0_f64, y: k0_0_f64 };
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 60));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k54_87_f64: f64 = 54.87;
    let value_v = game.ship.velocity.x > k54_87_f64 && { let k54_89_f64: f64 = 54.89; game.ship.velocity.x < k54_89_f64 };
    assert!(value_v, "slowed");
}

#[test]
fn space_fires_a_shot() {
    // y: covers requirement ship_handling > fires
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 1, "one_shot");
    let k0_0_f64: f64 = 0.0;
    let kneg640_0_f64: f64 = -640.0;
    assert!(list::at_number(&game.shots, 1).velocity == Vector { x: k0_0_f64, y: kneg640_0_f64 }, "forward");
    let k0_95_f64: f64 = 0.95;
    assert!(list::at_number(&game.shots, 1).left < k0_95_f64, "lasting");
}

#[test]
fn space_held_fires_every_quarter_second() {
    // y: covers requirement ship_handling > fires
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 2, "twice");
}

#[test]
fn fresh_presses_fire_sooner_up_to_five() {
    // y: covers requirement ship_handling > fires
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(tapping(12));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() >= 3, "three_in_under_half_a_second");
}

#[test]
fn at_most_five_shots_fly() {
    // y: covers requirement ship_handling > fires
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(tapping(25));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 5, "five");
}

#[test]
fn everything_wraps_at_every_edge() {
    // y: covers requirement ship_handling > wraps_at_every_edge
    let mut game = in_flight();
    let k1279_0_f64: f64 = 1279.0;
    let k400_0_f64: f64 = 400.0;
    game.ship.at = Vector { x: k1279_0_f64, y: k400_0_f64 };
    let k120_0_f64: f64 = 120.0;
    let k0_0_f64: f64 = 0.0;
    game.ship.velocity = Vector { x: k120_0_f64, y: k0_0_f64 };
    game.rocks = list![drifting_rock(2.0_f64, 100.0_f64, -240.0_f64, 0.0_f64, RockSize::Small), drifting_rock(100.0_f64, 798.0_f64, 0.0_f64, 240.0_f64, RockSize::Small)];
    game.shots = list![Shot { at: Vector { x: 900.0_f64, y: 3.0_f64 }, velocity: Vector { x: 0.0_f64, y: -640.0_f64 }, left: 0.5_f64 }];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k2_0_f64: f64 = 2.0;
    assert!(game.ship.at.x < k2_0_f64, "ship_on_the_left");
    let k1277_0_f64: f64 = 1277.0;
    assert!(list::at_number(&game.rocks, 1).at.x > k1277_0_f64, "rock_on_the_right");
    let k3_0_f64: f64 = 3.0;
    assert!(list::at_number(&game.rocks, 2).at.y < k3_0_f64, "rock_at_the_top");
    let k792_0_f64: f64 = 792.0;
    assert!(list::at_number(&game.shots, 1).at.y > k792_0_f64, "shot_at_the_bottom");
}

#[test]
fn down_jumps_the_ship_ahead() {
    // y: covers requirement blink > jumps_ahead
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Down], 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k640_0_f64: f64 = 640.0;
    let k170_0_f64: f64 = 170.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k170_0_f64 }, "ahead");
}

#[test]
fn s_jumps_the_ship_the_way_it_points() {
    // y: covers requirement blink > jumps_ahead
    let mut game = in_flight();
    let k1_0_f64: f64 = 1.0;
    let k0_0_f64: f64 = 0.0;
    game.ship.heading = Vector { x: k1_0_f64, y: k0_0_f64 };
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::S], 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k870_0_f64: f64 = 870.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k870_0_f64, y: k400_0_f64 }, "ahead");
}

#[test]
fn nothing_hurts_a_ship_just_blinked() {
    // y: covers requirement blink > guarded
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 170.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Down], 20));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.flying, "unhurt");
}

#[test]
fn the_blinks_guard_runs_out() {
    // y: covers requirement blink > guarded
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 170.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Down], 40));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(!game.flying, "lost");
}

#[test]
fn a_blink_does_not_recharge_early() {
    // y: covers requirement blink > recharges
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(blinking_twice(100));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k640_0_f64: f64 = 640.0;
    let k170_0_f64: f64 = 170.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k170_0_f64 }, "once");
    assert!(cockpit.window.fills() == 0, "no_bar");
}

#[test]
fn a_blink_recharges_in_three_seconds() {
    // y: covers requirement blink > recharges
    let mut game = in_flight();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(blinking_twice(185));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k640_0_f64: f64 = 640.0;
    let k740_0_f64: f64 = 740.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k740_0_f64 }, "twice");
    assert!(cockpit.window.fills() > 0 && cockpit.window.fills() < 10, "bar_once_ready");
}

#[test]
fn quick_hits_keep_a_streak_going() {
    // y: covers requirement streaks > keeps_going
    let mut game = under_a_line(6);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 100));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "all_hit");
    assert!(game.streak == 6, "one_streak");
    assert!(game.score == 840, "sixth_doubled");
}

#[test]
fn a_long_gap_ends_a_streak() {
    // y: covers requirement streaks > keeps_going
    let mut game = under_a_line(2);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(firing_twice(120));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "both_hit");
    assert!(game.streak == 1, "a_new_streak");
}

#[test]
fn the_multiplier_rises_to_four() {
    // y: covers requirement streaks > multiplier
    let mut game = under_a_line(21);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 380));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "all_hit");
    assert!(game.streak == 21, "one_streak");
    assert!(game.score == 6480, "multiplied");
}

#[test]
fn about_one_rock_in_six_is_crystal() {
    // y: covers requirement crystal_rocks > how_often
    let mut game = waiting_for_wave(13);
    let made = new_rocks(&mut game, 1400);
    assert!(crystal_in(&made) >= 210 && crystal_in(&made) <= 322, "about_a_sixth");
}

#[test]
fn crystal_is_drawn_blue() {
    // y: covers requirement crystal_rocks > how_often
    let mut game = in_flight();
    game.rocks = list![resting_crystal(200.0_f64, 150.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(cockpit.window.drawn_in(palette::CRYSTAL) == 1, "blue");
}

#[test]
fn a_crystal_rock_breaks_in_three() {
    // y: covers requirement crystal_rocks > splits_in_three
    let mut game = in_flight();
    game.rocks = list![resting_crystal(640.0_f64, 150.0_f64, RockSize::Large)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 3, "three");
    assert!(crystal_in(&game.rocks) == 3, "crystal");
}

#[test]
fn crystal_is_worth_double() {
    // y: covers requirement crystal_rocks > worth_double
    let mut game = in_flight();
    game.rocks = list![resting_crystal(200.0_f64, 150.0_f64, RockSize::Large), resting_crystal(640.0_f64, 150.0_f64, RockSize::Medium), resting_crystal(1080.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(200.0_f64, 150.0_f64), resting_shot(640.0_f64, 150.0_f64), resting_shot(1080.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.score == 410, "worth");
}

#[test]
fn no_iron_before_wave_three() {
    // y: covers requirement iron_rocks > from_wave_three
    let mut game = in_wave(2);
    let made = new_rocks(&mut game, 1400);
    assert!(iron_in(&made) == 0, "none");
}

#[test]
fn wave_three_is_about_a_tenth_iron() {
    // y: covers requirement iron_rocks > from_wave_three
    let mut game = in_wave(3);
    let made = new_rocks(&mut game, 1400);
    assert!(iron_in(&made) >= 98 && iron_in(&made) <= 182, "about_a_tenth");
}

#[test]
fn later_waves_are_about_three_tenths_iron() {
    // y: covers requirement iron_rocks > from_wave_three
    let mut game = in_wave(12);
    let made = new_rocks(&mut game, 1400);
    assert!(iron_in(&made) >= 350 && iron_in(&made) <= 490, "about_three_tenths");
}

#[test]
fn a_first_hit_leaves_iron_whole() {
    // y: covers requirement iron_rocks > two_hits
    let mut game = in_flight();
    game.rocks = list![resting_iron(640.0_f64, 150.0_f64, RockSize::Large, 2)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 1 && list::at_number(&game.rocks, 1).size == RockSize::Large, "whole");
    assert!(game.score == 0, "nothing_scored");
    assert!(game.shots.is_empty(), "spent");
}

#[test]
fn a_second_hit_breaks_iron() {
    // y: covers requirement iron_rocks > two_hits
    let mut game = in_flight();
    game.rocks = list![resting_iron(640.0_f64, 150.0_f64, RockSize::Large, 1)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 2, "two");
    assert!(iron_in(&game.rocks) == 2, "iron");
    assert!(list::at_number(&game.rocks, 1).hits_left == 2 && list::at_number(&game.rocks, 2).hits_left == 2, "two_hits_each");
}

#[test]
fn a_hit_iron_rock_is_drawn_cracked() {
    // y: covers requirement iron_rocks > two_hits
    let mut game = in_flight();
    game.rocks = list![resting_iron(640.0_f64, 150.0_f64, RockSize::Large, 2)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(cockpit.window.drawn_in(palette::IRON) == 2, "rust");
}

#[test]
fn iron_is_worth_triple() {
    // y: covers requirement iron_rocks > worth_triple
    let mut game = in_flight();
    game.rocks = list![resting_iron(200.0_f64, 150.0_f64, RockSize::Large, 1), resting_iron(640.0_f64, 150.0_f64, RockSize::Medium, 1), resting_iron(1080.0_f64, 150.0_f64, RockSize::Small, 1)];
    game.shots = list![resting_shot(200.0_f64, 150.0_f64), resting_shot(640.0_f64, 150.0_f64), resting_shot(1080.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.score == 615, "worth");
}

#[test]
fn broken_crystal_leaves_pods() {
    // y: covers requirement pods > dropped_by_crystal
    let mut game = a_grid_shot_at(Material::Crystal);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "all_broken");
    assert!(game.pods.count() >= 26 && game.pods.count() <= 62, "about_a_fifth");
    assert!(holding_pods(&game.pods, PodKind::Rapid) > 0 && holding_pods(&game.pods, PodKind::Spread) > 0 && holding_pods(&game.pods, PodKind::Shield) > 0, "every_kind");
}

#[test]
fn broken_stone_leaves_no_pod() {
    // y: covers requirement pods > dropped_by_crystal
    let mut game = a_grid_shot_at(Material::Stone);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "all_broken");
    assert!(game.pods.is_empty(), "none");
}

#[test]
fn a_pod_drifts_for_nine_seconds() {
    // y: covers requirement pods > dropped_by_crystal
    let mut game = on_a_pod(PodKind::Shield);
    game.pods = list![drifting_pod(200.0_f64, 200.0_f64, 25.0_f64, PodKind::Shield)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 539));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.pods.count() == 1, "there");
    let k424_5_f64: f64 = 424.5;
    let value_v = list::at_number(&game.pods, 1).at.x > k424_5_f64 && { let k424_7_f64: f64 = 424.7; list::at_number(&game.pods, 1).at.x < k424_7_f64 };
    assert!(value_v, "drifted");
}

#[test]
fn a_pod_is_gone_after_nine_seconds() {
    // y: covers requirement pods > dropped_by_crystal
    let mut game = on_a_pod(PodKind::Shield);
    game.pods = list![drifting_pod(200.0_f64, 200.0_f64, 25.0_f64, PodKind::Shield)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 540));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.pods.is_empty(), "gone");
}

#[test]
fn flying_into_a_pod_collects_it() {
    // y: covers requirement pods > collected_by_touch
    let mut game = on_a_pod(PodKind::Shield);
    game.pods = list![drifting_pod(640.0_f64, 330.0_f64, 0.0_f64, PodKind::Shield)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Up], 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.pods.is_empty(), "collected");
    assert!(game.shielded, "shield");
}

#[test]
fn a_pod_not_touched_stays() {
    // y: covers requirement pods > collected_by_touch
    let mut game = on_a_pod(PodKind::Shield);
    game.pods = list![drifting_pod(640.0_f64, 330.0_f64, 0.0_f64, PodKind::Shield)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.pods.count() == 1, "there");
    assert!(!game.shielded, "no_shield");
}

#[test]
fn rapid_fire_fires_every_seventy_five_thousandths() {
    // y: covers requirement pods > rapid_fire
    let mut game = on_a_pod(PodKind::Rapid);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 6, "six");
}

#[test]
fn rapid_fire_has_at_most_eight_in_flight() {
    // y: covers requirement pods > rapid_fire
    let mut game = on_a_pod(PodKind::Rapid);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Space], 120));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 8, "eight");
}

#[test]
fn rapid_fire_lasts_ten_seconds() {
    // y: covers requirement pods > rapid_fire
    let mut game = on_a_pod(PodKind::Rapid);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(waiting_then_firing(570, 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 6, "six");
}

#[test]
fn rapid_fire_runs_out() {
    // y: covers requirement pods > rapid_fire
    let mut game = on_a_pod(PodKind::Rapid);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(waiting_then_firing(600, 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 2, "twice");
    assert!(game.gun == Gun::Plain, "plain");
}

#[test]
fn spread_shot_fires_three_at_once() {
    // y: covers requirement pods > spread_shot
    let mut game = on_a_pod(PodKind::Spread);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(waiting_then_firing(1, 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 3, "three");
    let k0_0_f64: f64 = 0.0;
    let kneg640_0_f64: f64 = -640.0;
    assert!(list::at_number(&game.shots, 2).velocity == Vector { x: k0_0_f64, y: kneg640_0_f64 }, "straight");
    let kneg127_2_f64: f64 = -127.2;
    let value_v = list::at_number(&game.shots, 1).velocity.x > kneg127_2_f64 && { let kneg127_1_f64: f64 = -127.1; list::at_number(&game.shots, 1).velocity.x < kneg127_1_f64 };
    assert!(value_v, "left");
    let k127_1_f64: f64 = 127.1;
    let value_v_2 = list::at_number(&game.shots, 3).velocity.x > k127_1_f64 && { let k127_2_f64: f64 = 127.2; list::at_number(&game.shots, 3).velocity.x < k127_2_f64 };
    assert!(value_v_2, "right");
    let kneg627_3_f64: f64 = -627.3;
    let value_v_3 = list::at_number(&game.shots, 1).velocity.y > kneg627_3_f64 && { let kneg627_2_f64: f64 = -627.2; list::at_number(&game.shots, 1).velocity.y < kneg627_2_f64 };
    assert!(value_v_3, "tilted");
}

#[test]
fn spread_shot_has_at_most_nine_in_flight() {
    // y: covers requirement pods > spread_shot
    let mut game = on_a_pod(PodKind::Spread);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(waiting_then_tapping(1, 12));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 9, "nine");
}

#[test]
fn spread_shot_runs_out() {
    // y: covers requirement pods > spread_shot
    let mut game = on_a_pod(PodKind::Spread);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(waiting_then_firing(600, 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 1, "one");
}

#[test]
fn a_shield_takes_a_rocks_hit() {
    // y: covers requirement pods > shield
    let mut game = on_a_pod(PodKind::Shield);
    let k640_0_f64: f64 = 640.0;
    let k330_0_f64: f64 = 330.0;
    let k0_0_f64: f64 = 0.0;
    let k300_0_f64: f64 = 300.0;
    game.rocks.push(drifting_rock(k640_0_f64, k330_0_f64, k0_0_f64, k300_0_f64, RockSize::Small));
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.flying, "flying");
    assert!(game.spare == 2, "every_ship");
    assert!(!game.shielded, "spent");
    assert!(game.score == 120, "broken");
}

#[test]
fn a_shield_takes_one_hit() {
    // y: covers requirement pods > shield
    let mut game = on_a_pod(PodKind::Shield);
    let k640_0_f64: f64 = 640.0;
    let k330_0_f64: f64 = 330.0;
    let k0_0_f64: f64 = 0.0;
    let k300_0_f64: f64 = 300.0;
    game.rocks.push(drifting_rock(k640_0_f64, k330_0_f64, k0_0_f64, k300_0_f64, RockSize::Small));
    let k640_0_f64_2: f64 = 640.0;
    let k30_0_f64: f64 = 30.0;
    let k0_0_f64_2: f64 = 0.0;
    let k300_0_f64_2: f64 = 300.0;
    game.rocks.push(drifting_rock(k640_0_f64_2, k30_0_f64, k0_0_f64_2, k300_0_f64_2, RockSize::Small));
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 120));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.spare == 1, "lost");
}

#[test]
fn a_drone_comes_during_a_wave() {
    // y: covers requirement drones > large_drone
    let mut game = drone_on_the_way();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 2));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.drones.count() == 1, "one");
    assert!(!list::at_number(&game.drones, 1).hunter, "large");
    let kneg30_0_f64: f64 = -30.0;
    let value_v = list::at_number(&game.drones, 1).at.x > kneg30_0_f64 && { let kneg26_0_f64: f64 = -26.0; list::at_number(&game.drones, 1).at.x < kneg26_0_f64 };
    assert!(value_v, "coming_in");
}

#[test]
fn a_large_drone_fires_anywhere() {
    // y: covers requirement drones > large_drone
    let mut game = drone_on_the_way();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 300));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    let k510_0_f64: f64 = 510.0;
    let value_v = list::at_number(&game.drones, 1).at.x > k510_0_f64 && { let k530_0_f64: f64 = 530.0; list::at_number(&game.drones, 1).at.x < k530_0_f64 };
    assert!(value_v, "crossing");
    assert!(game.zaps.count() == 2, "two");
    let k329_99_f64: f64 = 329.99;
    let value_v_2 = length(&list::at_number(&game.zaps, 1).velocity) > k329_99_f64 && { let k330_01_f64: f64 = 330.01; length(&list::at_number(&game.zaps, 1).velocity) < k330_01_f64 };
    assert!(value_v_2, "shot_speed");
    assert!(list::at_number(&game.zaps, 1).velocity != list::at_number(&game.zaps, 2).velocity, "different_ways");
}

#[test]
fn a_large_drone_crosses_and_is_gone() {
    // y: covers requirement drones > large_drone
    let mut game = drone_on_the_way();
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 750));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.drones.is_empty(), "gone");
}

#[test]
fn a_drones_shot_destroys_the_ship() {
    // y: covers requirement drones > large_drone
    let mut game = in_flight();
    game.rocks = list![resting_rock(1200.0_f64, 740.0_f64, RockSize::Small)];
    game.zaps = list![Shot { at: Vector { x: 540.0_f64, y: 400.0_f64 }, velocity: Vector { x: 330.0_f64, y: 0.0_f64 }, left: 1.8_f64 }];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 30));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.spare == 1, "lost");
}

#[test]
fn a_large_drone_is_worth_250() {
    // y: covers requirement drones > large_drone
    let mut game = in_flight();
    game.drones = list![resting_drone(640.0_f64, 150.0_f64, false, 30)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.drones.is_empty(), "downed");
    assert!(game.score == 250, "worth");
}

#[test]
fn no_hunter_before_wave_three() {
    // y: covers requirement drones > hunter
    let mut game = in_wave(2);
    let sent = drones_sent(&mut game, 1400);
    assert!(hunters_in(&sent) == 0, "none");
}

#[test]
fn hunters_come_from_wave_three() {
    // y: covers requirement drones > hunter
    let mut game = in_wave(3);
    let sent = drones_sent(&mut game, 1400);
    assert!(hunters_in(&sent) >= 196 && hunters_in(&sent) <= 364, "about_a_fifth");
}

#[test]
fn a_hunter_aims_at_the_ship() {
    // y: covers requirement drones > hunter
    let mut game = in_wave(3);
    game.rocks = list![resting_rock(1200.0_f64, 740.0_f64, RockSize::Small)];
    game.drones = list![resting_drone(200.0_f64, 400.0_f64, true, 1)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.zaps.count() == 1, "one");
    let k300_0_f64: f64 = 300.0;
    assert!(list::at_number(&game.zaps, 1).velocity.x > k300_0_f64, "at_the_ship");
    let kneg110_0_f64: f64 = -110.0;
    let value_v = list::at_number(&game.zaps, 1).velocity.y > kneg110_0_f64 && { let k110_0_f64: f64 = 110.0; list::at_number(&game.zaps, 1).velocity.y < k110_0_f64 };
    assert!(value_v, "within_the_miss");
}

#[test]
fn a_hunter_is_worth_700() {
    // y: covers requirement drones > hunter
    let mut game = in_wave(3);
    game.drones = list![resting_drone(640.0_f64, 150.0_f64, true, 30)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.drones.is_empty(), "downed");
    assert!(game.score == 700, "worth");
}

#[test]
fn a_shot_breaks_a_large_rock_in_two() {
    // y: covers requirement breaking_rock > large_into_two_medium
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Large)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 2, "two");
    assert!(list::at_number(&game.rocks, 1).size == RockSize::Medium && list::at_number(&game.rocks, 2).size == RockSize::Medium, "medium");
    assert!(game.shots.is_empty(), "spent");
}

#[test]
fn a_shot_breaks_a_medium_rock_in_two() {
    // y: covers requirement breaking_rock > medium_into_two_small
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Medium)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 2, "two");
    assert!(list::at_number(&game.rocks, 1).size == RockSize::Small && list::at_number(&game.rocks, 2).size == RockSize::Small, "small");
}

#[test]
fn a_shot_destroys_a_small_rock() {
    // y: covers requirement breaking_rock > small_is_destroyed
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.is_empty(), "none_left");
}

#[test]
fn a_shot_that_hits_is_spent() {
    // y: covers requirement breaking_rock > shot_is_spent
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Large)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64), resting_shot(200.0_f64, 600.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.shots.count() == 1, "one_left");
    let k200_0_f64: f64 = 200.0;
    let k600_0_f64: f64 = 600.0;
    assert!(list::at_number(&game.shots, 1).at == Vector { x: k200_0_f64, y: k600_0_f64 }, "the_miss");
}

#[test]
fn wave_one_comes_after_a_second_and_a_half() {
    // y: covers requirement waves > first_wave
    let mut game = new_game(7);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 91));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.wave == 1, "wave_one");
    assert!(game.rocks.count() == 4, "four");
    assert!(list::at_number(&game.rocks, 1).size == RockSize::Large && list::at_number(&game.rocks, 4).size == RockSize::Large, "large");
}

#[test]
fn wave_one_does_not_come_early() {
    // y: covers requirement waves > first_wave
    let mut game = new_game(7);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 85));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.wave == 0, "no_wave");
    assert!(game.rocks.is_empty(), "no_rock");
}

#[test]
fn wave_four_has_seven_rocks() {
    // y: covers requirement waves > one_more_each_wave
    let mut game = in_flight();
    game.wave = 3;
    game.wave_due = true;
    let k0_01_f64: f64 = 0.01;
    game.wave_in = k0_01_f64;
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.wave == 4, "wave_four");
    assert!(game.rocks.count() == 7, "seven");
}

#[test]
fn wave_twenty_has_fourteen_rocks() {
    // y: covers requirement waves > one_more_each_wave
    let mut game = in_flight();
    game.wave = 19;
    game.wave_due = true;
    let k0_01_f64: f64 = 0.01;
    game.wave_in = k0_01_f64;
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 14, "fourteen");
}

#[test]
fn rocks_appear_clear_of_the_ship() {
    // y: covers requirement waves > clear_of_the_ship
    let mut game = in_flight();
    let k60_0_f64: f64 = 60.0;
    let k60_0_f64_2: f64 = 60.0;
    game.ship.at = Vector { x: k60_0_f64, y: k60_0_f64_2 };
    game.wave = 13;
    game.wave_due = true;
    let k0_01_f64: f64 = 0.01;
    game.wave_in = k0_01_f64;
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.rocks.count() == 14, "fourteen");
    assert!(at_the_edges_clear_of(&game.rocks, &game.ship.at), "clear");
}

#[test]
fn a_cleared_wave_brings_the_next() {
    // y: covers requirement waves > cleared_wave_brings_the_next
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 152));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.wave == 2, "wave_two");
    assert!(game.rocks.count() == 5, "five");
}

#[test]
fn the_next_wave_does_not_come_early() {
    // y: covers requirement waves > cleared_wave_brings_the_next
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 145));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.wave == 1, "still_wave_one");
    assert!(game.wave_due, "coming");
}

#[test]
fn a_game_starts_with_three_ships() {
    // y: covers requirement ships_and_lives > three_ships
    let mut onlooker = Acting::given("player.onlooker");
    let mut random = Random::seeded(11);
    let started = launch(&mut onlooker, &mut random);
    assert!(started.game.flying, "one_flying");
    assert!(started.game.spare == 2, "two_waiting");
}

#[test]
fn a_rock_destroys_the_ship() {
    // y: covers requirement ships_and_lives > rock_destroys_the_ship
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(!game.flying, "lost");
    assert!(game.spare == 1, "one_less");
    assert!(game.rocks.count() == 2, "broken");
    assert!(game.score == 25, "scored");
}

#[test]
fn a_lost_ship_comes_back_at_the_centre() {
    // y: covers requirement ships_and_lives > comes_back
    let mut game = in_flight();
    let k300_0_f64: f64 = 300.0;
    let k300_0_f64_2: f64 = 300.0;
    game.ship.at = Vector { x: k300_0_f64, y: k300_0_f64_2 };
    game.rocks = list![resting_rock(300.0_f64, 300.0_f64, RockSize::Small)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 122));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.flying, "back");
    let k640_0_f64: f64 = 640.0;
    let k400_0_f64: f64 = 400.0;
    assert!(game.ship.at == Vector { x: k640_0_f64, y: k400_0_f64 }, "at_the_centre");
    assert!(game.spare == 1, "one_waiting");
}

#[test]
fn a_lost_ship_does_not_come_back_early() {
    // y: covers requirement ships_and_lives > comes_back
    let mut game = in_flight();
    game.rocks = list![resting_rock(640.0_f64, 400.0_f64, RockSize::Small)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 115));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(!game.flying, "not_yet");
}

#[test]
fn a_new_ship_is_guarded() {
    // y: covers requirement ships_and_lives > new_ship_is_guarded
    let mut game = new_game(7);
    game.wave_due = false;
    game.rocks = list![resting_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 175));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.flying && game.spare == 2, "unhurt");
}

#[test]
fn a_new_ships_guard_runs_out() {
    // y: covers requirement ships_and_lives > new_ship_is_guarded
    let mut game = new_game(7);
    game.wave_due = false;
    game.rocks = list![resting_rock(640.0_f64, 400.0_f64, RockSize::Large)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 185));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(!game.flying, "lost");
}

#[test]
fn a_new_ship_blinks() {
    // y: covers requirement ships_and_lives > new_ship_is_guarded
    let mut game = new_game(7);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 60));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(cockpit.window.lines() > 30 && cockpit.window.lines() < 150, "sometimes");
}

#[test]
fn ten_thousand_points_earn_a_ship() {
    // y: covers requirement ships_and_lives > another_ship_every_ten_thousand
    let mut game = in_flight();
    game.score = 9990;
    game.rocks = list![resting_rock(640.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(640.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.spare == 3, "three_waiting");
    assert!(game.next_extra == 20000, "next_at_twenty_thousand");
}

#[test]
fn losing_the_last_ship_ends_the_game() {
    // y: covers requirement ships_and_lives > over_when_out_of_ships
    let mut game = in_flight();
    game.spare = 0;
    game.rocks = list![resting_rock(640.0_f64, 400.0_f64, RockSize::Small)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 10));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(ended == Ok(Summary { score: 120, wave: 1 }), "over");
    assert!(cockpit.window.frames_shown() == 1, "at_once");
}

#[test]
fn stone_is_worth_25_60_and_120() {
    // y: covers requirement points > stone
    let mut game = in_flight();
    game.rocks = list![resting_rock(200.0_f64, 150.0_f64, RockSize::Large), resting_rock(640.0_f64, 150.0_f64, RockSize::Medium), resting_rock(1080.0_f64, 150.0_f64, RockSize::Small)];
    game.shots = list![resting_shot(200.0_f64, 150.0_f64), resting_shot(640.0_f64, 150.0_f64), resting_shot(1080.0_f64, 150.0_f64)];
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(List::new(), 1));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game.score == 205, "worth");
}

#[test]
fn the_same_seed_and_keys_give_the_same_game() {
    // y: covers requirement replayable > same_seed_same_game
    let mut game = new_game(41);
    let mut pilot = Acting::given("player.pilot");
    let mut cockpit = step_by_step(holding(list![Key::Up, Key::Left, Key::Space], 600));
    let ended = block_on(fly(&mut game, &mut pilot, &mut cockpit));
    assert!(game == replayed(41, &list![Key::Up, Key::Left, Key::Space], 600), "the_same");
    assert!(game != replayed(42, &list![Key::Up, Key::Left, Key::Space], 600), "not_the_same_as_another_seed");
}

#[test]
fn the_dice_are_the_minimal_standard() {
    // y: covers requirement replayable > portable_arithmetic
    let mut game = new_game(1);
    let first = rolled(&mut game);
    assert!(game.dice.state == 48271, "state");
    let k0_0000224_f64: f64 = 0.0000224;
    let value_v = first > k0_0000224_f64 && { let k0_0000225_f64: f64 = 0.0000225; first < k0_0000225_f64 };
    assert!(value_v, "value");
}
