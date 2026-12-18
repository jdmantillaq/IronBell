import CoreGraphics

/// Keyframed stick-figure demonstrations for every exercise in `ExerciseLibrary`.
///
/// Angles follow the `Pose` convention: 0° up, 90° forward (the way the figure faces), 180° down, 270° back.
enum ExerciseMotions {
    static func motion(for id: String) -> Motion {
        if let motion = cache[id] { return motion }
        return fallback
    }

    private static let cache: [String: Motion] = {
        var all = kettlebell
        all.merge(doubles) { a, _ in a }
        all.merge(bodyweight) { a, _ in a }
        all.merge(gear) { a, _ in a }
        all.merge(stretches) { a, _ in a }
        return all
    }()

    /// Gentle breathing stand for anything without a dedicated animation.
    private static let fallback = Motion(keys: [
        stand.arms(175, 175).time(1.2),
        stand.arms(185, 185).time(1.2)
    ])

    // MARK: - Shared poses

    private static let stand = Pose()
    /// Bottom of the swing: hips back, bell high between the thighs.
    private static let backswing = Pose().torso(65).legs(160, 180).arms(220, 230)
    /// Top of the swing: standing tall, arms floating at chest height.
    private static let float = Pose().torso(-3).arms(92, 92)
    /// One-handed variants keep the free arm relaxed.
    private static let backswingOneArm = backswing.arms(200, 200, .far)
    private static let floatOneArm = float.arms(150, 155, .far)
    /// Front rack and overhead lockout arm angles.
    private static let rack = (upper: 160.0, lower: 10.0)
    private static let lockout = (upper: 2.0, lower: 0.0)
    private static let squatBottom = Pose().torso(35).legs(95, 205)
    private static let highPlank = Pose().torso(72).legs(252, 252).arms(175, 175)
    private static let pushUpBottom = Pose().torso(82).legs(262, 262).arms(232, 123)
    /// Lying on the back, knees bent, arms along the floor.
    private static let lyingKneesBent = Pose().torso(-80).legs(35, 150).arms(100, 100)
    /// Bell pulled from the floor between the feet.
    private static let deadliftBottom = Pose().torso(65).legs(103, 180)
    /// Bulgarian split squat: the front (near) foot is planted, the back (far) foot rests on a bench behind.
    /// Feet are placed hip-relative so the back foot stays on the bench while the hips travel down and back.
    private static let bssBench = Motion.Prop.box(x0: -0.78, x1: -0.47, height: 0.18)
    private static let bssTop = Pose().torso(8)
        .place(.near, 0.10, -0.47, knee: CGVector(dx: 1, dy: 0.2))
        .place(.far, -0.40, -0.28, knee: CGVector(dx: 0.3, dy: -1))
    private static let bssBottom = Pose().torso(16)
        .place(.near, 0.20, -0.30, knee: CGVector(dx: 1, dy: 0.3))
        .place(.far, -0.30, -0.11, knee: CGVector(dx: 0.3, dy: -1))
    private static func splitSquat(bellStyle: Motion.BellStyle = .auto, bell: BellHold = .none,
                                   arms: (Pose) -> Pose) -> Motion {
        Motion(bellStyle: bellStyle, bell: bell, props: [bssBench], keys: [
            arms(bssTop).time(0.9),
            arms(bssBottom).time(0.7)
        ])
    }

    // MARK: - Kettlebell

    private static let kettlebell: [String: Motion] = [
        "two_hand_swing": Motion(bell: .both, keys: [
            backswing.time(0.45),
            float.time(0.45)
        ]),
        "one_arm_swing": Motion(bell: .near, keys: [
            backswingOneArm.time(0.45),
            floatOneArm.time(0.45)
        ]),
        "alt_swing": Motion(keys: [
            // The bell switches hands at the weightless float, where both hands meet.
            backswingOneArm.bell(.near).time(0.45),
            float.bell(.far).time(0.45),
            backswing.arms(200, 200, .near).bell(.far).time(0.45),
            float.bell(.near).time(0.45)
        ]),
        "snatch": Motion(bell: .near, keys: [
            backswingOneArm.time(0.45),
            stand.torso(-2).arms(100, 45, .near).arms(170, 175, .far).time(0.25),
            stand.arms(lockout.upper, lockout.lower, .near).time(0.55),
            stand.arms(lockout.upper, lockout.lower, .near).time(0.4)
        ]),
        "kb_clean": Motion(bell: .near, keys: [
            backswingOneArm.time(0.45),
            stand.arms(rack.upper, rack.lower, .near).time(0.5),
            stand.arms(rack.upper, rack.lower, .near).time(0.35)
        ]),
        "high_pull": Motion(bellStyle: .below, bell: .both, keys: [
            Pose().torso(60).legs(100, 205).time(0.55),
            stand.torso(-3).arms(100, -45).time(0.35),
            stand.torso(-3).arms(100, -45).time(0.3)
        ]),
        "kb_deadlift": Motion(bellStyle: .below, bell: .both, keys: [
            deadliftBottom.time(0.9),
            stand.time(0.6),
            stand.time(0.5)
        ]),
        "sl_rdl": Motion(bellStyle: .below, bell: .far, keys: [
            stand.legs(185, 195, .far).time(0.9),
            Pose().torso(85).legs(172, 185, .near).legs(265, 265, .far).arms(150, 160, .near).time(0.6)
        ]),
        "goblet_squat": Motion(bellStyle: .below, bell: .both, keys: [
            stand.arms(170, 20).time(0.9),
            squatBottom.arms(180, 40).time(0.7)
        ]),
        "goblet_hold": Motion(bellStyle: .below, bell: .both, keys: [
            squatBottom.torso(30).arms(180, 40).time(1.4),
            squatBottom.torso(40).legs(97, 208).arms(182, 45).time(1.4)
        ]),
        "front_rack_lunge": Motion(bell: .near, keys: [
            stand.arms(rack.upper, rack.lower, .near).time(0.7),
            stand.arms(rack.upper, rack.lower, .near).legs(95, 180, .near).legs(200, 280, .far).time(0.6)
        ]),
        "goblet_bss": splitSquat(bellStyle: .below, bell: .both) { $0.arms(170, 20) },
        // Bell hangs in the far hand, opposite the front (near) leg.
        "suitcase_bss": splitSquat(bellStyle: .below, bell: .far) { $0.arms(178, 178, .far).arms(165, 110, .near) },
        "thruster": Motion(bellStyle: .below, bell: .both, keys: [
            squatBottom.arms(180, 40).time(0.45),
            stand.arms(165, 30).time(0.2),
            stand.arms(lockout.upper, lockout.lower).time(0.6),
            stand.arms(170, 20).time(0.35)
        ]),
        "clean_press": Motion(bell: .near, keys: [
            backswingOneArm.time(0.45),
            stand.arms(rack.upper, rack.lower, .near).time(0.5),
            stand.arms(lockout.upper, lockout.lower, .near).time(0.6),
            stand.arms(rack.upper, rack.lower, .near).time(0.45)
        ]),
        "strict_press": Motion(bell: .near, keys: [
            stand.arms(rack.upper, rack.lower, .near).time(0.9),
            stand.arms(lockout.upper, lockout.lower, .near).time(0.9)
        ]),
        "push_press": Motion(bell: .near, keys: [
            stand.arms(rack.upper, rack.lower, .near).time(0.35),
            stand.legs(160, 200).arms(rack.upper, rack.lower, .near).time(0.2),
            stand.lift(0.02).arms(90, 10, .near).time(0.25),
            stand.arms(lockout.upper, lockout.lower, .near).time(0.6)
        ]),
        "floor_press": Motion(bell: .near, keys: [
            lyingKneesBent.arms(110, 0, .near).time(0.9),
            lyingKneesBent.arms(5, 5, .near).time(0.8)
        ]),
        "bent_row": Motion(bellStyle: .below, bell: .near, keys: [
            Pose().torso(70).legs(160, 180, .near).legs(200, 190, .far).arms(175, 175, .far).time(0.8),
            Pose().torso(70).legs(160, 180, .near).legs(200, 190, .far).arms(175, 175, .far).arms(265, 180, .near).time(0.6)
        ]),
        "renegade_row": Motion(anchor: .feet, bellStyle: .below, bell: .pair, keys: [
            Pose().torso(66).legs(246, 246).arms(180, 180).time(0.8),
            Pose().torso(66).legs(246, 246).arms(180, 180, .far).arms(265, 180, .near).time(0.6)
        ]),
        "tgu": Motion(bell: .near, keys: [
            // Lying → elbow → hand → bridge → kneeling lunge → stand, then reverse.
            Pose().torso(-80).arms(2, 2, .near).arms(100, 100, .far).legs(35, 150, .near).legs(90, 90, .far).time(1.0),
            Pose().torso(-55).arms(2, 2, .near).arms(200, 250, .far).legs(35, 150, .near).legs(90, 90, .far).time(0.8),
            Pose().torso(-20).arms(2, 2, .near).arms(207, 207, .far).legs(35, 150, .near).legs(90, 90, .far).time(0.8),
            Pose().torso(-65).arms(2, 2, .near).arms(190, 190, .far).legs(70, 165, .near).legs(110, 110, .far).time(1.0),
            Pose().torso(5).arms(2, 2, .near).arms(180, 180, .far).legs(95, 180, .near).legs(180, 280, .far).time(1.0),
            Pose().arms(2, 2, .near).time(1.2),
            Pose().torso(5).arms(2, 2, .near).arms(180, 180, .far).legs(95, 180, .near).legs(180, 280, .far).time(0.9),
            Pose().torso(-65).arms(2, 2, .near).arms(190, 190, .far).legs(70, 165, .near).legs(110, 110, .far).time(0.8),
            Pose().torso(-20).arms(2, 2, .near).arms(207, 207, .far).legs(35, 150, .near).legs(90, 90, .far).time(0.8),
            Pose().torso(-55).arms(2, 2, .near).arms(200, 250, .far).legs(35, 150, .near).legs(90, 90, .far).time(0.8)
        ]),
        "halo": Motion(view: .front, bellStyle: .above, curve: .flow, bell: .both, keys: [
            Pose().anchor(far: 0.5).reach(.near, 0, 0.26, elbow: CGVector(dx: -1, dy: -1))
                .reach(.far, 0, 0.26, elbow: CGVector(dx: 1, dy: -1)).time(0.55),
            Pose().anchor(far: 0.5).reach(.near, 0.17, 0.42, elbow: CGVector(dx: -1, dy: -0.4))
                .reach(.far, 0.17, 0.42, elbow: CGVector(dx: 1, dy: -0.4)).time(0.55),
            Pose().anchor(far: 0.5).reach(.near, 0, 0.5, elbow: CGVector(dx: -1, dy: 0))
                .reach(.far, 0, 0.5, elbow: CGVector(dx: 1, dy: 0)).bellBehind().time(0.55),
            Pose().anchor(far: 0.5).reach(.near, -0.17, 0.42, elbow: CGVector(dx: -1, dy: -0.4))
                .reach(.far, -0.17, 0.42, elbow: CGVector(dx: 1, dy: -0.4)).time(0.55)
        ]),
        "around_world": Motion(view: .front, bellStyle: .below, curve: .flow, keys: [
            Pose().anchor(far: 0.5).reach(.both, 0, 0.1, elbow: CGVector(dx: 0, dy: -1)).bell(.near).time(0.45),
            Pose().anchor(far: 0.5).reach(.near, -0.26, 0.1, elbow: CGVector(dx: -1, dy: -1))
                .reach(.far, 0.2, 0.04, elbow: CGVector(dx: 1, dy: 0)).bell(.near).time(0.45),
            Pose().anchor(far: 0.5).reach(.both, 0, 0.12, elbow: CGVector(dx: 0, dy: -1)).bellBehind().bell(.far).time(0.45),
            Pose().anchor(far: 0.5).reach(.far, 0.26, 0.1, elbow: CGVector(dx: 1, dy: -1))
                .reach(.near, -0.2, 0.04, elbow: CGVector(dx: -1, dy: 0)).bell(.far).time(0.45)
        ]),
        "windmill": Motion(view: .front, bellStyle: .above, bell: .near, keys: [
            Pose().anchor(far: 0.5).legs(192, 180, .near).legs(168, 180, .far)
                .arms(lockout.upper, lockout.lower, .near).arms(180, 180, .far).time(1.0),
            Pose().torso(58).anchor(far: 0.5).dx(-0.04).legs(192, 180, .near).legs(168, 180, .far)
                .arms(-2, 0, .near).arms(178, 180, .far).time(1.0)
        ]),
        "russian_twist": Motion(view: .front, curve: .flow, keys: [
            // Seen from the front: knees up, torso rotating so both hands touch the floor beside each hip.
            Pose().torso(-18).legs(-12, 192, .near).legs(12, 168, .far)
                .reach(.near, -0.32, 0.04, elbow: CGVector(dx: -0.3, dy: 1))
                .reach(.far, -0.26, 0.06, elbow: CGVector(dx: 0.3, dy: -1)).anchor(far: 0.5).time(0.55),
            Pose().torso(18).legs(-12, 192, .near).legs(12, 168, .far)
                .reach(.far, 0.32, 0.04, elbow: CGVector(dx: 0.3, dy: 1))
                .reach(.near, 0.26, 0.06, elbow: CGVector(dx: -0.3, dy: -1)).anchor(far: 0.5).time(0.55)
        ]),
        "farmer_carry": walk(bell: .pair),
        "suitcase_carry": walk(bell: .near),
    ]

    // MARK: - Double kettlebell

    private static let doubles: [String: Motion] = [
        "double_swing": Motion(bell: .pair, keys: [
            backswing.time(0.45),
            float.time(0.45)
        ]),
        "double_clean": Motion(bell: .pair, keys: [
            backswing.time(0.45),
            stand.arms(rack.upper, rack.lower).time(0.5),
            stand.arms(rack.upper, rack.lower).time(0.35)
        ]),
        "double_front_squat": Motion(bell: .pair, keys: [
            stand.arms(rack.upper, rack.lower).time(0.9),
            squatBottom.torso(25).arms(168, 18).time(0.7)
        ]),
        "double_bss": splitSquat(bell: .pair) { $0.arms(rack.upper, rack.lower) },
        "double_press": Motion(bell: .pair, keys: [
            stand.arms(rack.upper, rack.lower).time(0.9),
            stand.arms(lockout.upper, lockout.lower).time(0.9)
        ]),
    ]

    // MARK: - Bodyweight

    private static let bodyweight: [String: Motion] = [
        "burpee": Motion(keys: [
            stand.time(0.3),
            Pose().torso(70).legs(95, 205).arms(172, 175).time(0.3),
            highPlank.dx(-0.57).time(0.35),
            pushUpBottom.dx(-0.57).time(0.3),
            highPlank.dx(-0.57).time(0.3),
            Pose().torso(70).legs(95, 205).arms(172, 175).time(0.3),
            stand.lift(0.15).legs(180, 190).arms(5, 5).time(0.35)
        ]),
        "push_up": Motion(keys: [
            highPlank.time(0.8),
            pushUpBottom.time(0.6)
        ]),
        "pike_push_up": Motion(keys: [
            Pose().torso(135).legs(215, 215).arms(135, 135).time(0.8),
            Pose().torso(140, head: 20).legs(225, 225).arms(172, 85).time(0.6)
        ]),
        "air_squat": Motion(keys: [
            stand.time(0.8),
            squatBottom.arms(90, 90).time(0.6)
        ]),
        "jump_squat": Motion(keys: [
            squatBottom.arms(215, 215).time(0.4),
            stand.lift(0.14).legs(180, 188).arms(10, 10).time(0.3)
        ]),
        "lunge": Motion(keys: [
            stand.time(0.5),
            stand.legs(95, 180, .near).legs(200, 280, .far).time(0.5),
            stand.time(0.001),
            stand.anchor(far: 1).time(0.5),
            stand.anchor(far: 1).legs(95, 180, .far).legs(200, 280, .near).time(0.5),
            stand.anchor(far: 1).time(0.001)
        ]),
        "glute_bridge": Motion(keys: [
            // Hips start on the floor and drive up until shoulders, hips and knees line up.
            Pose().torso(-80).legs(35, 150).arms(100, 100).time(0.8),
            Pose().torso(-120, head: 30).legs(80, 175).arms(90, 90).time(0.8)
        ]),
        "mountain_climber": Motion(anchor: .hands, curve: .flow, keys: [
            highPlank.legs(100, 240, .near).time(0.28),
            highPlank.legs(100, 240, .far).time(0.28)
        ]),
        "jumping_jack": Motion(view: .front, keys: [
            Pose().anchor(far: 0.5).arms(186, 180, .near).arms(174, 180, .far)
                .legs(184, 180, .near).legs(176, 180, .far).time(0.35),
            Pose().anchor(far: 0.5).lift(0.03).arms(330, 340, .near).arms(30, 20, .far)
                .legs(200, 196, .near).legs(160, 164, .far).time(0.35)
        ]),
        "high_knees": Motion(anchor: .hip, curve: .flow, keys: [
            stand.lift(0.02).legs(90, 180, .near).arms(210, 120, .near).arms(150, 60, .far).time(0.22),
            stand.lift(0.02).legs(90, 180, .far).arms(210, 120, .far).arms(150, 60, .near).time(0.22)
        ]),
        "plank": Motion(keys: [
            Pose().torso(84).legs(264, 264).arms(180, 90).time(1.6),
            Pose().torso(83).legs(265, 265).arms(180, 90).time(1.6)
        ]),
        "side_plank": Motion(keys: [
            Pose().torso(78).legs(258, 258).arms(180, 90, .near).arms(0, 0, .far).time(1.6),
            Pose().torso(76).legs(256, 256).arms(180, 90, .near).arms(0, 0, .far).time(1.6)
        ]),
        "hollow_hold": Motion(keys: [
            Pose().torso(-75).legs(75, 75).arms(-70, -70).time(1.5),
            Pose().torso(-72).legs(72, 72).arms(-68, -68).time(1.5)
        ]),
        "sit_up": Motion(keys: [
            Pose().torso(-80).legs(35, 150).arms(-80, -80).time(0.8),
            Pose().torso(20).legs(35, 150).arms(100, 100).time(0.7)
        ]),
        "v_up": Motion(keys: [
            Pose().torso(-82).legs(85, 85).arms(-85, -85).time(0.8),
            Pose().torso(-40).legs(40, 40).arms(40, 40).time(0.6)
        ]),
        "superman": Motion(keys: [
            // Lift arms, chest and legs together, hold for a beat, then lower slowly.
            Pose().torso(89).legs(270, 270).arms(91, 91).time(0.7),
            Pose().torso(76, head: -4).legs(282, 282).arms(70, 70).time(0.9),
            Pose().torso(76, head: -4).legs(282, 282).arms(70, 70).time(0.8)
        ]),
        // Seen from above: arms hover off the floor and sweep from the hips, out wide, to overhead and back.
        "reverse_snow_angel": Motion(view: .front, anchor: .hip, support: .overhead, curve: .flow, keys: [
            Pose().anchor(far: 0.5).legs(184, 180, .near).legs(176, 180, .far)
                .arms(196, 196, .near).arms(164, 164, .far).time(0.8),
            Pose().anchor(far: 0.5).legs(184, 180, .near).legs(176, 180, .far)
                .arms(268, 268, .near).arms(92, 92, .far).time(0.8),
            Pose().anchor(far: 0.5).legs(184, 180, .near).legs(176, 180, .far)
                .arms(338, 338, .near).arms(22, 22, .far).time(0.8),
            Pose().anchor(far: 0.5).legs(184, 180, .near).legs(176, 180, .far)
                .arms(268, 268, .near).arms(92, 92, .far).time(0.8)
        ]),
        "inchworm": Motion(keys: [
            stand.time(0.6),
            Pose().torso(130).arms(180, 180).time(0.6),
            Pose().torso(105).legs(220, 220).arms(180, 180).time(0.6),
            highPlank.time(0.8),
            Pose().torso(105).legs(220, 220).arms(180, 180).time(0.6),
            Pose().torso(130).arms(180, 180).time(0.6)
        ]),
        "worlds_greatest_stretch": Motion(keys: [
            Pose().torso(70).legs(95, 190, .near).legs(215, 265, .far).arms(175, 175).time(0.9),
            Pose().torso(35).legs(95, 190, .near).legs(215, 265, .far).arms(175, 175, .far).arms(5, 5, .near).time(1.0),
            Pose().torso(70).legs(95, 190, .near).legs(215, 265, .far).arms(175, 175).time(0.8),
            Pose().torso(80).legs(168, 178, .near).legs(205, 250, .far).arms(178, 178).time(1.0)
        ]),
    ]

    // MARK: - Other equipment

    private static let gear: [String: Motion] = [
        "pull_up": Motion(anchor: .hands, support: .hang, props: [.bar], keys: [
            // Dead hang → chin over the bar: upper arms sweep down in front, forearms stay vertical.
            // Knees stay bent with the ankles crossed behind, as on a low doorway bar.
            Pose().torso(-5).arms(8, 8).legs(174, 244, .near).legs(178, 240, .far).time(0.9),
            Pose().torso(-15, head: 5).arms(155, 12).legs(168, 240, .near).legs(172, 236, .far).time(0.7)
        ]),
        "toes_to_bar": Motion(anchor: .hands, support: .hang, props: [.bar], keys: [
            Pose().torso(-5).arms(5, 5).legs(185, 190).time(0.8),
            Pose().torso(-25).arms(15, 15).legs(12, 12).time(0.6)
        ]),
        "hanging_knee_raise": Motion(anchor: .hands, support: .hang, props: [.bar], keys: [
            Pose().torso(-4).arms(4, 4).legs(178, 215).time(0.8),
            Pose().torso(-10).arms(8, 8).legs(85, 180).time(0.6)
        ]),
        "single_under": Motion(curve: .flow, ropeTurns: 1, ropeOffset: 0, keys: [
            stand.arms(170, 125).legs(180, 182).time(0.2),
            stand.lift(0.05).arms(170, 125).legs(180, 188).time(0.2)
        ]),
        "double_under": Motion(curve: .flow, ropeTurns: 2, ropeOffset: -36, keys: [
            stand.arms(172, 130).legs(178, 184).time(0.14),
            stand.lift(0.07).arms(172, 130).legs(180, 190).time(0.16),
            stand.lift(0.1).arms(172, 130).legs(180, 192).time(0.16),
            stand.lift(0.07).arms(172, 130).legs(180, 190).time(0.16)
        ]),
        "box_jump": Motion(props: [.box(x0: 0.38, x1: 0.8, height: 0.3)], keys: [
            stand.time(0.4),
            Pose().torso(30).legs(140, 200).arms(230, 230).time(0.3),
            Pose().torso(10).lift(0.42).dx(0.3).legs(100, 200).arms(40, 40).time(0.25),
            Pose().torso(30).lift(0.3).dx(0.6).legs(130, 205).arms(110, 110).time(0.35),
            stand.lift(0.3).dx(0.6).time(0.5),
            stand.lift(0.32).dx(0.3).legs(170, 190).time(0.45)
        ]),
        "step_up": Motion(props: [.box(x0: 0.12, x1: 0.52, height: 0.145)], keys: [
            stand.anchor(far: 1).time(0.4),
            stand.anchor(far: 1).legs(115, 175, .near).time(0.6),
            stand.lift(0.145).dx(0.25).time(0.5),
            stand.anchor(far: 1).legs(115, 175, .near).time(0.5)
        ]),
        "bulgarian_split_squat": splitSquat { $0.arms(160, 40) },
        "bench_dip": Motion(props: [.benchUnderHands], keys: [
            // Hands stay on the bench edge behind the hips while the hips sink in front of it.
            Pose().arms(200, 200).legs(90, 175).time(0.8),
            Pose().reach(.both, -0.106, 0.129, elbow: CGVector(dx: -1, dy: 0.5)).legs(62, 168).time(0.6)
        ]),
        "band_pull_apart": Motion(view: .front, props: [.bandBetweenHands], keys: [
            Pose().anchor(far: 0.5).reach(.near, -0.12, 0.28, elbow: CGVector(dx: -1, dy: -1))
                .reach(.far, 0.12, 0.28, elbow: CGVector(dx: 1, dy: -1)).time(0.8),
            Pose().anchor(far: 0.5).arms(268, 270, .near).arms(92, 90, .far).time(0.7)
        ]),
        "band_row": Motion(props: [.bandAnchor(CGPoint(x: 0.85, y: 0.75))], keys: [
            stand.torso(-4).legs(170, 190).arms(90, 90).time(0.8),
            stand.torso(-4).legs(170, 190).arms(200, 85).time(0.6)
        ]),
        "run_200": Motion(anchor: .hip, curve: .flow, keys: [
            stand.torso(8).lift(0.03).legs(150, 185, .near).legs(215, 260, .far)
                .arms(210, 140, .near).arms(150, 60, .far).time(0.18),
            stand.torso(8).legs(185, 190, .near).legs(125, 215, .far)
                .arms(180, 100).time(0.18),
            stand.torso(8).lift(0.03).legs(150, 185, .far).legs(215, 260, .near)
                .arms(210, 140, .far).arms(150, 60, .near).time(0.18),
            stand.torso(8).legs(185, 190, .far).legs(125, 215, .near)
                .arms(180, 100).time(0.18)
        ]),
    ]

    // MARK: - Cool-down stretches
    // Holds: each loop eases slowly between a relaxed and a slightly deeper position, like a breath.

    private static let stretches: [String: Motion] = [
        "forearm_stretch": Motion(keys: [
            stand.arms(90, 90, .near).reach(.far, 0.3, 0.31, elbow: CGVector(dx: 0, dy: -1)).time(1.8),
            stand.arms(92, 100, .near).reach(.far, 0.29, 0.28, elbow: CGVector(dx: 0, dy: -1)).time(1.8)
        ]),
        "chest_opener": Motion(keys: [
            stand.arms(200, 200).time(1.8),
            stand.torso(-5, head: -8).arms(228, 228).time(1.8)
        ]),
        "cross_body_shoulder": Motion(view: .front, keys: [
            Pose().anchor(far: 0.5).arms(98, 98, .near)
                .reach(.far, 0.06, 0.25, elbow: CGVector(dx: 1, dy: -1)).time(1.8),
            Pose().anchor(far: 0.5).arms(92, 94, .near)
                .reach(.far, 0.04, 0.27, elbow: CGVector(dx: 1, dy: -1)).time(1.8)
        ]),
        "overhead_triceps": Motion(view: .front, keys: [
            Pose().anchor(far: 0.5).torso(-3).arms(350, 160, .near)
                .reach(.far, -0.12, 0.46, elbow: CGVector(dx: 1, dy: 0.3)).time(1.8),
            Pose().anchor(far: 0.5).torso(-7).arms(355, 168, .near)
                .reach(.far, -0.09, 0.47, elbow: CGVector(dx: 1, dy: 0.3)).time(1.8)
        ]),
        "standing_side_bend": Motion(view: .front, keys: [
            Pose().anchor(far: 0.5).torso(10).arms(20, 35, .near)
                .reach(.far, 0.13, 0.05, elbow: CGVector(dx: 1, dy: 0)).time(1.8),
            Pose().anchor(far: 0.5).torso(22).arms(35, 55, .near)
                .reach(.far, 0.13, 0.05, elbow: CGVector(dx: 1, dy: 0)).time(1.8)
        ]),
        "standing_quad_stretch": Motion(keys: [
            stand.anchor(far: 1).legs(180, -20, .near).arms(100, 100, .far)
                .reach(.near, -0.1, -0.03, elbow: CGVector(dx: -1, dy: 0)).time(1.8),
            stand.anchor(far: 1).legs(192, -25, .near).arms(100, 100, .far)
                .reach(.near, -0.15, -0.02, elbow: CGVector(dx: -1, dy: 0)).time(1.8)
        ]),
        "kneeling_hip_flexor": Motion(keys: [
            Pose().legs(95, 180, .near).legs(185, 280, .far)
                .reach(.both, 0.04, 0.02, elbow: CGVector(dx: -1, dy: 0)).time(2.0),
            Pose().torso(-4).legs(80, 190, .near).legs(205, 285, .far).arms(5, 5).time(2.0)
        ]),
        "down_dog": Motion(keys: [
            Pose().torso(135).legs(215, 215).arms(135, 135).time(1.8),
            Pose().torso(140, head: 8).legs(210, 210).arms(140, 140).time(1.8)
        ]),
        "cobra": Motion(keys: [
            Pose().torso(70, head: -10).legs(272, 272).reach(.both, 0.25, -0.02, elbow: CGVector(dx: -1, dy: 0)).time(1.8),
            Pose().torso(58, head: -18).legs(272, 272).reach(.both, 0.26, -0.02, elbow: CGVector(dx: -1, dy: 0)).time(1.8)
        ]),
        "childs_pose": Motion(keys: [
            Pose().torso(112, head: 12).legs(122, 270).arms(98, 94).time(2.0),
            Pose().torso(117, head: 12).legs(124, 270).arms(96, 92).time(2.0)
        ]),
        "seated_hamstring": Motion(keys: [
            Pose().torso(45, head: 15).legs(90, 90).reach(.both, 0.34, 0.03, elbow: CGVector(dx: 0, dy: 1)).time(1.8),
            Pose().torso(30, head: 20).legs(90, 90).reach(.both, 0.42, 0.01, elbow: CGVector(dx: 0, dy: 1)).time(1.8)
        ]),
        "figure_four": Motion(keys: [
            // Top ankle rests on the bottom knee (knee pointing forward), then the bottom thigh is pulled in.
            Pose().torso(-80).legs(35, 150, .far).legs(97, 337, .near).arms(100, 100).time(2.0),
            Pose().torso(-80).legs(15, 110, .far).legs(76, 316, .near)
                .reach(.both, 0.03, 0.16, elbow: CGVector(dx: 0, dy: 1)).time(2.0)
        ]),
    ]

    // MARK: - Helpers

    /// A walking cycle, used for loaded carries.
    private static func walk(bell: BellHold) -> Motion {
        Motion(anchor: .hip, bellStyle: .below, curve: .flow, bell: bell, keys: [
            stand.legs(160, 178, .near).legs(200, 205, .far).arms(176, 180, .near).arms(184, 180, .far).time(0.35),
            stand.legs(180, 182, .near).legs(170, 215, .far).time(0.35),
            stand.legs(160, 178, .far).legs(200, 205, .near).arms(176, 180, .far).arms(184, 180, .near).time(0.35),
            stand.legs(180, 182, .far).legs(170, 215, .near).time(0.35)
        ])
    }
}
