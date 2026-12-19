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
        all.merge(balance) { a, _ in a }
        all.merge(stretches.mapValues { $0.holding() }) { a, _ in a }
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
    private static let backswing = Pose().torso(63, head: -12).legs(139, 185).arms(226, 231)
    /// Top of the swing: standing tall, arms floating at chest height.
    private static let float = Pose().arms(91, 91)
    /// One-handed variants keep the free arm relaxed.
    private static let backswingOneArm = backswing.arms(245, 238, .far)
    private static let floatOneArm = float.arms(154, 126, .far)
    /// Front rack and overhead lockout arm angles.
    private static let rack = (upper: 160.0, lower: 10.0)
    private static let lockout = (upper: 2.0, lower: 0.0)
    private static let sumoStart = stand.torso(49).legs(116, 180)
    private static let sumoTop = stand.arms(68, 106)
    private static let windmillBottom = Pose().torso(68, head: -30).arms(0, 0, .near).arms(195, 195, .far)
        .dx(-0.105).lift(-0.055)

    private static func pressCycle(pair: Bool) -> [Pose] {
        let base = stand.arms(198, 174, .far)
        let rackPose = base.arms(143, 4, .near)
        let start = base.arms(127, 6, .near)
        let middle = base.arms(93, 7, .near)
        let finish = base.arms(49, 1, .near)
        let overhead = base.arms(pair ? 0 : 3, 0, .near)
        return [rackPose.time(0.22), start.time(0.2), middle.time(0.23), finish.time(0.24),
                overhead.time(0.14), overhead.time(0.2), overhead.time(0.27),
                finish.time(0.26), middle.time(0.23), start.time(0.22), rackPose.time(0.26)]
    }

    private static func clean(pair: Bool = false, press: Bool = false) -> Motion {
        let hike = backswingOneArm.arms(230, 230, .near)
        let drive = stand.torso(37, head: -10).legs(150, 186).arms(208, 204, .near).arms(222, 220, .far)
        let extensionPose = stand.torso(8).legs(171, 184).arms(187, 149, .near).arms(190, 159, .far)
        let pull = stand.arms(182, 84, .near).arms(158, 136, .far)
        let turn = stand.arms(162, 29, .near).arms(179, 157, .far)
        let rackPose = stand.arms(143, 4, .near).arms(198, 174, .far)
        var keys = [hike.time(0.22), drive.time(0.16), extensionPose.time(0.14), pull.time(0.15), turn.time(0.17)]
        keys += press ? pressCycle(pair: false) : [rackPose.time(0.16), rackPose.time(0.32), rackPose.time(0.19)]
        keys += [turn.time(0.17), pull.time(0.16), extensionPose.time(0.17), drive.time(0.22)]
        return Motion(view: pair ? .front : .side, bellStyle: .rack, curve: .flow, bell: pair ? .pair : .near, contact: pair ? .doubleRack : nil, keys: keys)
    }

    private static let squatBottom = Pose().torso(32, head: -19).legs(85, 208)
    private static let highPlank = Pose().torso(72.4).legs(252.4, 252.4).arms(180, 180)
    private static let pushUpBottom = Pose().torso(85).legs(265, 265).arms(242, 123)
    /// Lying on the back, knees bent, arms along the floor.
    private static let lyingKneesBent = Pose().torso(-82, head: 6).legs(35, 145).arms(98, 98)
    /// Bell pulled from the floor between the feet.
    private static let deadliftBottom = Pose().torso(63, head: -12).legs(106.5, 180)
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
        Motion(bellStyle: bellStyle, bell: bell, contact: .rearFootExtended, props: [bssBench], keys: [
            arms(bssTop).time(0.9),
            arms(bssBottom).time(0.7)
        ])
    }

    // The hip drive leads the bell. The arms follow through, then float while the
    // hips stay extended; on the way down, hinge only when the arms are low.
    private static func swing(_ hold: BellHold, alternating: Bool = false) -> Motion {
        let drive = Pose().torso(12).legs(166, 182).arms(163, 165)
        let drop = stand.arms(147, 147)
        let single = hold == .near
        let up = single ? drive.arms(196, 182, .far) : drive
        let down = single ? drop.arms(172, 149, .far) : drop
        let hike = single ? backswingOneArm : backswing
        let top = single && !alternating ? floatOneArm : float
        var keys = [hike.time(0.24), up.time(0.32), top.time(0.39), down.time(0.29)]
        if alternating {
            keys = [hike.time(0.24), up.time(0.32), top.bell(.far).time(0.39), down.mirrored.bell(.far).time(0.29),
                    hike.mirrored.bell(.far).time(0.24), up.mirrored.bell(.far).time(0.32),
                    top.time(0.39), down.time(0.29)]
        }
        return Motion(bellStyle: .swing, curve: .flow, bell: hold, keys: keys)
    }

    private static let gobletTop = stand.arms(162, 24)
    private static let gobletBottom = squatBottom.arms(176, 42)

    // MARK: - Kettlebell

    private static func getUp() -> Motion {
        func planted(_ torso: Double, _ back: Double, _ height: Double) -> Pose {
            Pose().torso(torso, head: max(0, -torso - 53)).arms(0, 0, .near)
                .place(.near, back, -height, knee: CGVector(dx: 1, dy: 1))
        }
        func supported(_ torso: Double, _ back: Double, _ height: Double) -> Pose {
            var pose = planted(torso, back, height).reach(.far, back - 0.435, -height, elbow: CGVector(dx: -1, dy: 0))
            pose.palmSupport = 1
            return pose
        }
        let supine = planted(-84, 0.27, 0).legs(90, 90, .far).arms(101, 90, .far)
        let bridge = supported(-75, 0.205, 0.215)
        let kneeling = planted(0, 0.25, 0.25).legs(180, 286, .far)
        let ascent = [
            supine.arms(82, 0, .near).time(0.55),
            supine.time(0.32),
            planted(-72, 0.27, 0).legs(90, 90, .far).arms(124, 76, .far).time(0.33),
            planted(-57.7, 0.27, 0).legs(90, 90, .far).arms(180, 90, .far).time(0.21),
            supported(-54, 0.27, 0).legs(90, 90, .far).time(0.52),
            supported(-33, 0.27, 0).legs(90, 90, .far).time(0.45),
            supported(-55, 0.25, 0.112).legs(103, 103, .far).time(0.42),
            bridge.legs(115.5, 115.5, .far).time(0.27),
            bridge.legs(77, 163, .far).time(0.24),
            bridge.legs(75, 219, .far).time(0.33),
            bridge.legs(114, 278, .far).time(0.34),
            supported(-83, 0.25, 0.25).legs(180, 286, .far).time(0.76),
            kneeling.arms(231, 231, .far).time(0.46),
            planted(8, 0.16, 0.368).legs(193, 257, .far).arms(210, 210, .far).time(0.48),
            planted(5, 0.058, 0.465).legs(182, 224, .far).arms(194, 194, .far).time(0.43),
            stand.arms(0, 0, .near)
        ]
        let descent = ascent.indices.dropFirst().reversed().map { ascent[$0].time(ascent[$0 - 1].duration) }
        return Motion(bell: .near, keys: ascent + descent)
    }

    /// One-arm snatch: hike, hip snap, high pull close to the body, punch through to lockout,
    /// then tip the bell over and let it fall in front into the next backswing.
    ///
    /// Joints interpolate along the shortest angle, so every step here moves the arm less than
    /// 180° and in the right direction. Jumping straight from lockout (0°) to the backswing (~240°)
    /// would swing the arm backwards over the head.
    private static func snatch() -> Motion {
        let freeArmDown = (upper: 186.0, lower: 178.0)
        let hike = backswingOneArm
        let drive = Pose().torso(12).legs(166, 182).arms(172, 170, .near).arms(196, 182, .far)
        // Elbow leads and the bell travels close to the body: the elbow lifts while the forearm
        // still hangs, then the forearm flips up as the hand passes the face.
        // The forearm turns back toward the chest (250° → 335°) instead of out in front (176° → 90° → 22°),
        // keeping the bell tight to the body like a real high pull.
        let elbowLift = stand.torso(-1).arms(118, 176, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let highPull = stand.torso(-2).arms(96, 250, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let flip = stand.torso(-2).arms(62, 335, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let punch = stand.torso(-3).arms(42, 8, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let top = stand.torso(-2).arms(lockout.upper, lockout.lower, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        // On the way down, the bell tips over the hand and falls in front, then the hips load.
        let tip = stand.torso(-5).arms(38, 66, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let fall = stand.torso(-3).arms(112, 122, .near).arms(freeArmDown.upper, freeArmDown.lower, .far)
        let catchPose = stand.torso(18).legs(160, 183).arms(168, 168, .near).arms(196, 186, .far)
        // Starts on the punch so the still preview (the second key) shows the overhead lockout.
        return Motion(curve: .flow, bell: .near, keys: [
            punch.time(0.14),
            top.time(0.32),
            top.time(0.26),
            tip.time(0.2),
            fall.time(0.17),
            catchPose.time(0.18),
            hike.time(0.26),
            drive.time(0.15),
            elbowLift.time(0.13),
            highPull.time(0.13),
            flip.time(0.14)
        ])
    }

    private static let kettlebell: [String: Motion] = [
        "two_hand_swing": swing(.both),
        "one_arm_swing": swing(.near),
        "alt_swing": swing(.near, alternating: true),
        "snatch": snatch(),
        "kb_clean": clean(),
        "high_pull": Motion(view: .front, bellStyle: .below, curve: .flow, bell: .both, contact: .sumoPull, keys: [
            sumoStart.time(0.24),
            stand.torso(29).legs(138, 180).arms(180, 180).time(0.18),
            stand.legs(161, 180).arms(165, 158).time(0.16),
            stand.arms(125, 113).time(0.16),
            sumoTop.time(0.24),
            sumoTop.time(0.24),
            stand.arms(125, 113).time(0.22),
            stand.legs(161, 180).arms(165, 158).time(0.26),
            stand.torso(29).legs(138, 180).time(0.28)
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
            gobletTop.time(1.15), gobletBottom.time(0.24),
            gobletBottom.time(0.84), gobletTop.time(0.32)
        ]),
        "goblet_hold": Motion(bellStyle: .below, bell: .both, keys: [
            gobletTop.time(1.65), gobletBottom
        ]).holding(),
        "front_rack_lunge": Motion(bell: .near, keys: [
            stand.arms(rack.upper, rack.lower, .near).time(0.7),
            stand.arms(rack.upper, rack.lower, .near).legs(95, 180, .near).legs(200, 280, .far).time(0.6)
        ]),
        "goblet_bss": splitSquat(bellStyle: .below, bell: .both) { $0.arms(170, 20) },
        // Bell hangs in the far hand, opposite the front (near) leg.
        "suitcase_bss": splitSquat(bellStyle: .below, bell: .far) { $0.arms(178, 178, .far).arms(165, 110, .near) },
        "thruster": Motion(bellStyle: .below, bell: .both, keys: [
            gobletTop.time(0.85), gobletBottom.time(0.52),
            stand.arms(165, 30).time(0.34),
            stand.arms(lockout.upper, lockout.lower).time(0.72)
        ]),
        "clean_press": clean(press: true),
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
            Pose().torso(59.6).legs(239.6, 239.6).arms(180, 180).time(0.8),
            Pose().torso(59.6).legs(239.6, 239.6).arms(180, 180, .far).arms(250, 179, .near).time(0.85)
        ]),
        "tgu": getUp(),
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
        "windmill": Motion(view: .front, bellStyle: .rack, bell: .near, contact: .windmill, keys: [
            stand.arms(0, 0, .near).arms(169, 169, .far).time(1.55),
            windmillBottom.time(0.35),
            windmillBottom.time(1.35),
            stand.arms(0, 0, .near).arms(169, 169, .far).time(0.28)
        ]),
        "russian_twist": Motion(view: .front, curve: .flow, contact: .seatedTwist, keys: [
            twistSeat.time(0.54), twistSeat.torso(-12).time(0.54),
            twistSeat.time(0.54), twistSeat.torso(12).time(0.54)
        ]),
        "farmer_carry": walk(bell: .pair),
        "suitcase_carry": walk(bell: .near),
    ]

    // MARK: - Double kettlebell

    private static let doubles: [String: Motion] = [
        "double_swing": swing(.pair),
        "double_clean": clean(pair: true),
        "double_front_squat": Motion(bell: .pair, keys: [
            stand.arms(rack.upper, rack.lower).time(0.9),
            squatBottom.torso(25, head: -16).arms(168, 18).time(0.78)
        ]),
        "double_bss": splitSquat(bell: .pair) { $0.arms(rack.upper, rack.lower) },
        "double_press": Motion(view: .front, bellStyle: .rack, curve: .flow, bell: .pair, contact: .doubleRack, keys: pressCycle(pair: true)),
    ]

    // MARK: - Balance

    /// Standing on the near leg with a soft knee, the far knee lifted to hip height.
    private static let oneLeg = stand.legs(176, 184, .near).legs(95, 182, .far)

    private static let balance: [String: Motion] = [
        // A small, slow sway: the arms make the tiny corrections a real balance hold needs.
        "single_leg_stand": Motion(curve: .flow, keys: [
            oneLeg.arms(170, 150, .near).arms(190, 160, .far).time(1.4),
            oneLeg.torso(3).arms(160, 135, .near).arms(196, 170, .far).time(1.4),
            oneLeg.arms(176, 158, .near).arms(184, 150, .far).time(1.4),
            oneLeg.torso(-2).arms(165, 140, .near).arms(200, 172, .far).time(1.4)
        ]),
        // Rise quickly, pause, then lower slowly for three counts.
        "sl_calf_raise": Motion(keys: [
            stand.legs(190, 255, .far).arms(150, 110, .near).time(0.6),
            stand.legs(190, 255, .far).arms(150, 110, .near).heels(1, .near).time(0.5),
            stand.legs(190, 255, .far).arms(150, 110, .near).heels(1, .near).time(1.4),
            stand.legs(190, 255, .far).arms(150, 110, .near).time(0.4)
        ]),
        "sl_reach": Motion(keys: [
            stand.legs(185, 195, .far).time(0.9),
            Pose().torso(85).legs(172, 185, .near).legs(265, 265, .far).arms(170, 175).time(0.6)
        ]),
        "skater_stick": skaterStick(),
        // Bell in the far hand, opposite the standing (near) leg.
        "suitcase_balance": Motion(bellStyle: .below, curve: .flow, bell: .far, keys: [
            oneLeg.arms(180, 180, .far).arms(165, 140, .near).time(1.5),
            oneLeg.torso(2).arms(178, 178, .far).arms(158, 130, .near).time(1.5),
            oneLeg.arms(180, 180, .far).arms(170, 148, .near).time(1.5),
            oneLeg.torso(-2).arms(182, 182, .far).arms(162, 136, .near).time(1.5)
        ]),
    ]

    /// Front view, one working leg: push off the far leg, hop sideways onto the near (working) leg,
    /// hold the landing, then step back to the start. Only the near leg ever lands, so the player's
    /// mirrored right-side demo shows the other leg doing the work.
    private static func skaterStick() -> Motion {
        // Feet in the shared wide stance are `2 * shift` apart, so stepping back needs no foot sliding.
        let shift = skaterHalfStance
        // Landed on the near (screen-left) leg, the free leg tucked behind it.
        let stickNear = Pose().anchor(far: 0).dx(-shift).torso(-6)
            .legs(170, 192, .near).legs(188, 225, .far)
            .arms(222, 205, .near).arms(140, 160, .far)
        // Loaded on the far leg, ready to push off toward the working leg.
        let pushOff = Pose().anchor(far: 1).dx(shift).torso(6)
            .legs(190, 168, .far).legs(172, 135, .near)
            .arms(138, 155, .far).arms(220, 200, .near)
        let flight = Pose().anchor(far: 0.5).lift(0.06)
            .legs(212, 196, .near).legs(148, 164, .far)
            .arms(190, 180, .near).arms(170, 180, .far)
        // Both feet down, wide: the far foot steps back out to where the hop started.
        let wide = Pose().legs(204, 200, .near).legs(156, 160, .far)
            .arms(195, 185, .near).arms(165, 175, .far)
        // Mid-step: the far foot travels back out through the air, not along the floor.
        let stepOut = stickNear.torso(-3).legs(172, 190, .near).legs(140, 165, .far)
            .arms(205, 190, .near).arms(160, 172, .far)
        // Weight now on the far leg; the near foot lifts before it tucks in for the next hop.
        let liftNear = wide.anchor(far: 1).dx(shift).torso(3).legs(230, 200, .near)
        let tuckNear = liftNear.torso(5).legs(200, 130, .near)
        return Motion(view: .front, keys: [
            pushOff.time(0.3),
            flight.dx(0).time(0.25),
            stickNear.time(0.9), stickNear.time(0.3),
            stepOut.time(0.22),
            wide.anchor(far: 0).dx(-shift).time(0.001),
            wide.anchor(far: 1).dx(shift).time(0.22),
            liftNear.time(0.15),
            tuckNear.time(0.15)
        ])
    }

    /// Half the distance between the feet in the skater's wide stance.
    private static let skaterHalfStance: Double = {
        let wide = Motion(view: .front, keys: [Pose().legs(204, 200, .near).legs(156, 160, .far)])
        let s = wide.frame(at: 0).skeleton
        return abs(s.fAnkle.x - s.nAnkle.x) / 2
    }()

    private static let twistSeat = Pose().legs(-9, 189, .near).legs(9, 171, .far)
    private static let climberBase = Pose().torso(80.4).legs(247, 247).arms(180, 180)
    private static let climberStep = climberBase.legs(172, 310, .near)
    private static let climberTuck = climberBase.legs(103, 252, .near)
    private static let jackFlight = Pose().anchor(far: 0.5).lift(0.062)
        .arms(267, 255, .near).arms(93, 105, .far)
        .legs(192, 190, .near).legs(168, 170, .far)

    // MARK: - Bodyweight

    private static let bodyweight: [String: Motion] = [
        "easy_march": walkingStride(marching: true),
        "recovery_walk": walkingStride(marching: false),
        "relaxed_breathing": Motion(view: .front, keys: [
            stand.anchor(far: 0.5).arms(188, 178, .near).arms(172, 182, .far).time(3.2),
            stand.anchor(far: 0.5).arms(207, 193, .near).arms(153, 167, .far).time(4.3)
        ]),
        "burpee": Motion(keys: [
            stand.time(0.3),
            Pose().torso(70).legs(95, 205).arms(172, 175).time(0.3),
            highPlank.dx(-0.57).time(0.35),
            pushUpBottom.dx(-0.57).time(0.3),
            highPlank.dx(-0.57).time(0.3),
            Pose().torso(70).legs(95, 205).arms(172, 175).time(0.3),
            stand.lift(0.15).legs(180, 190).arms(5, 5).time(0.35)
        ]),
        "push_up": Motion(contact: .palms(x: 0.74), keys: [
            highPlank.time(0.8),
            pushUpBottom.time(0.6)
        ]),
        "pike_push_up": Motion(keys: [
            Pose().torso(135).legs(215, 215).arms(135, 135).time(0.8),
            Pose().torso(140, head: 20).legs(225, 225).arms(172, 85).time(0.6)
        ]),
        "air_squat": Motion(keys: [
            stand.time(1.05), squatBottom.arms(90, 90).time(0.2),
            squatBottom.arms(90, 90).time(0.78), stand.time(0.28)
        ]),
        "jump_squat": Motion(keys: [
            stand.time(0.65), squatBottom.arms(215, 215).time(0.37),
            stand.arms(85, 85).time(0.23), stand.lift(0.14).arms(10, 10).time(0.23),
            stand.arms(72, 72).time(0.24), stand.legs(148, 199).arms(125, 125).time(0.38)
        ]),
        "lunge": Motion(keys: [
            stand.time(0.5),
            stand.legs(95, 180, .near).legs(200, 280, .far).time(0.5),
            stand.time(0.001),
            stand.anchor(far: 1).time(0.5),
            stand.anchor(far: 1).legs(95, 180, .far).legs(200, 280, .near).time(0.5),
            stand.anchor(far: 1).time(0.001)
        ]),
        "glute_bridge": Motion(contact: .bridge, keys: [
            lyingKneesBent.time(0.91),
            Pose().torso(-113, head: 37).arms(98, 98).time(0.81),
            Pose().torso(-113, head: 37).arms(98, 98).time(1.08),
            lyingKneesBent.time(0.26)
        ]),
        "mountain_climber": Motion(anchor: .hands, curve: .flow, keys: [
            climberBase.time(0.12), climberStep.time(0.13), climberTuck.time(0.13), climberStep.time(0.12),
            climberBase.time(0.12), climberStep.mirrored.time(0.13), climberTuck.mirrored.time(0.13),
            climberStep.mirrored.time(0.12)
        ]),
        "jumping_jack": Motion(view: .front, curve: .flow, keys: [
            Pose().anchor(far: 0.5).arms(186, 180, .near).arms(174, 180, .far).time(0.24),
            jackFlight.time(0.24),
            Pose().anchor(far: 0.5).arms(339, 356, .near).arms(21, 4, .far)
                .legs(204, 201, .near).legs(156, 159, .far).time(0.24),
            jackFlight.time(0.24)
        ]),
        "high_knees": Motion(anchor: .hip, curve: .flow, keys: [
            stand.lift(0.035).legs(155, 213).arms(180, 99).time(0.16),
            stand.legs(90, 180, .near).arms(210, 120, .near).arms(150, 60, .far).time(0.16),
            stand.lift(0.035).legs(155, 213).arms(180, 99).time(0.16),
            stand.legs(90, 180, .far).arms(210, 120, .far).arms(150, 60, .near).time(0.16)
        ]),
        "plank": Motion(keys: [
            Pose().torso(83.5).legs(263.5, 263.5).arms(180, 90)
        ]).holding(),
        "side_plank": Motion(keys: [
            Pose().torso(83.5).legs(263.5, 263.5).arms(180, 90, .near).arms(0, 0, .far)
        ]).holding(),
        "hollow_hold": Motion(keys: [
            Pose().torso(-75).legs(75, 75).arms(-70, -70).time(1.5),
            Pose().torso(-72).legs(72, 72).arms(-68, -68).time(1.5)
        ]),
        "sit_up": Motion(keys: [
            Pose().torso(-80).legs(35, 150).arms(-80, -80).time(0.8),
            Pose().torso(20).legs(35, 150).arms(100, 100).time(0.7)
        ]),
        "v_up": Motion(anchor: .hip, curve: .flow, keys: [
            Pose().torso(-84, head: 16).legs(90, 90).arms(-95, -95).time(0.36),
            Pose().torso(-55, head: 20).legs(55, 55).arms(-5, -5).time(0.45),
            Pose().torso(-18, head: 20).legs(16, 16).arms(51, 51).time(0.56),
            Pose().torso(-55, head: 20).legs(55, 55).arms(-5, -5).time(0.48)
        ]),
        "superman": Motion(contact: .prone, keys: [
            // Lift arms, chest and legs together, hold for a beat, then lower slowly.
            Pose().torso(81, head: -2).legs(270, 270).arms(98, 98).time(0.88),
            Pose().torso(73).legs(280, 280).arms(78, 78).time(2),
            Pose().torso(73).legs(280, 280).arms(78, 78).time(1.05)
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
            stand.time(1.05), fold.time(0.48), walkOut.time(0.5),
            stride.time(0.52), highPlank.time(0.76), highPlank.time(0.52),
            stride.time(0.5), walkOut.time(0.48), fold.time(1.12)
        ]),
        "worlds_greatest_stretch": Motion(keys: [
            deepLunge.time(1.1), rotate.time(0.78), rotate.time(0.94),
            deepLunge.time(1.22), straighten.time(0.76), straighten.time(1.15)
        ]),
    ]

    private static let fold = Pose().torso(128, head: -10).arms(180, 180).legs(174, 186)
    private static let walkOut = Pose().torso(124, head: -12).legs(194, 194)
        .arms(166, 166, .near).arms(194, 194, .far)
    private static let stride = Pose().torso(108).legs(217, 217)
        .arms(193, 193, .near).arms(169, 169, .far)
    private static let deepLunge = Pose().torso(70.7, head: -10)
        .legs(82, 191, .near).legs(245, 261, .far).arms(180, 180)
    private static let rotate = deepLunge.torso(70.7, head: -25).arms(350, 357, .near)
    private static let straighten = Pose().torso(97, head: -14)
        .legs(134, 134, .near).legs(224, 238, .far).arms(174, 174)

    // MARK: - Other equipment    // MARK: - Other equipment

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
        "box_jump": boxJump(),
        "step_up": stepUp(),
        "bulgarian_split_squat": splitSquat { $0.arms(160, 40) },
        "bench_dip": Motion(props: [.benchUnderHands], keys: [
            // Hands stay on the bench edge behind the hips while the hips sink in front of it.
            Pose().arms(200, 200).legs(90, 175).time(0.8),
            Pose().reach(.both, -0.106, 0.129, elbow: CGVector(dx: -1, dy: 0.5)).legs(62, 168).time(0.6)
        ]),
        "band_pull_apart": Motion(view: .front, contact: .bandPull, keys: [
            Pose().arms(188, 188, .near).arms(172, 172, .far).time(1.05),
            Pose().arms(270, 270, .near).arms(90, 90, .far).time(1.25)
        ]),
        "band_row": Motion(props: [.bandAnchor(CGPoint(x: 0.85, y: 0.75))], keys: [
            stand.torso(-4).legs(170, 190).arms(90, 90).time(0.8),
            stand.torso(-4).legs(170, 190).arms(200, 85).time(0.6)
        ]),
        "run_200": runningStride(),
    ]

    // MARK: - Cool-down stretches
    // Setup → steady hold. The cache marks these as one-shot demonstrations.

    private static let stretches: [String: Motion] = [
        "forearm_stretch": Motion(keys: [
            stand.arms(90, 90, .near).reach(.far, 0.283, 0.276, elbow: CGVector(dx: 0, dy: -1)).time(1.8),
            stand.arms(90, 104, .near).reach(.far, 0.267, 0.222, elbow: CGVector(dx: 0, dy: -1)).time(1.8)
        ]),
        "chest_opener": Motion(keys: [
            stand.arms(174, 165).time(0.9),
            stand.arms(220, 165).time(1.4),
            stand.torso(-4, head: 4).arms(219, 219)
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
            stand.anchor(far: 1).arms(115, 102, .far).time(1.2),
            stand.anchor(far: 1).legs(173, 282, .near).arms(95, 90, .far).arms(213, 206, .near).time(1),
            stand.anchor(far: 1).torso(-5, head: 5).legs(183, 183, .far).legs(178, 335, .near)
                .arms(95, 90, .far).arms(196, 190, .near)
        ]),
        "kneeling_hip_flexor": Motion(contact: .rearFootExtended, keys: [
            Pose().legs(90, 180, .near).legs(180, 270, .far).arms(155, 90).time(2),
            Pose().torso(-4).legs(90, 198, .near).legs(198, 270, .far).arms(8, 2)
        ]),
        "down_dog": Motion(keys: [
            Pose().torso(98).legs(177, 265).arms(161, 167).time(1.75),
            Pose().torso(134, head: 26).legs(217, 217).arms(128, 128)
        ]),
        "cobra": Motion(contact: .prone, keys: [
            Pose().torso(81, head: -8).legs(270, 270)
                .reach(.both, 0.25, 0, elbow: CGVector(dx: -1, dy: 0)).time(1.95),
            Pose().torso(46, head: -19).legs(270, 270)
                .reach(.both, 0.25, 0, elbow: CGVector(dx: -1, dy: 0))
        ]),
        "childs_pose": Motion(contact: .kneeling, keys: [
            Pose().torso(66, head: -9).legs(136, 270).arms(167, 161).time(2.2),
            Pose().torso(104, head: -11).legs(125, 270).arms(103, 103)
        ]),
        "seated_hamstring": Motion(anchor: .hip, keys: [
            Pose().legs(90, 90).arms(137, 137).time(2.2),
            Pose().torso(52).legs(90, 90).arms(126, 126)
        ]),
        "figure_four": Motion(anchor: .hip, contact: .figureFour, keys: [
            lyingKneesBent.time(1.35),
            lyingKneesBent.legs(95, -25, .near).time(1.15),
            lyingKneesBent.legs(60, -60, .near).legs(0, 116, .far).arms(74, 65).time(1),
            lyingKneesBent.legs(43, -77, .near).legs(-17, 99, .far)
                .reach(.both, -0.05, 0.165, elbow: CGVector(dx: 0, dy: 1))
        ]),
    ]

    // MARK: - Helpers

    private static func walkingStride(marching: Bool) -> Motion {
        let beat = marching ? 0.15 : 0.21
        let contact = stand.legs(164, 174, .near).legs(188, 200, .far)
            .arms(197, 177, .near).arms(167, marching ? 136 : 154, .far)
        let release = stand.legs(167, 183, .near).legs(187, 215, .far)
            .arms(189, 173, .near).arms(174, marching ? 148 : 161, .far)
        let passing = stand.legs(174, 186, .near).legs(marching ? 142 : 158, marching ? 219 : 207, .far)
            .arms(175, marching ? 148 : 164, .near).arms(191, 175, .far)
        let drive = stand.legs(182, 191, .near).legs(marching ? 130 : 151, marching ? 201 : 191, .far)
            .arms(162, marching ? 124 : 149, .near).arms(202, 182, .far)
        let half = [contact, release, passing, drive].map { $0.time(beat) }
        return Motion(anchor: .hip, curve: .flow, keys: half + half.map(\.mirrored))
    }

    private static func runningStride() -> Motion {
        let lean = stand.torso(9, head: -5)
        let half = [
            lean.legs(155, 185, .near).legs(185, 258, .far)
                .arms(216, 135, .near).arms(165, 74, .far),
            lean.legs(159, 205, .near).legs(150, 255, .far)
                .arms(192, 105, .near).arms(193, 106, .far),
            lean.legs(181, 215, .near).legs(119, 230, .far)
                .arms(164, 70, .near).arms(219, 137, .far),
            lean.legs(199, 235, .near).legs(121, 193, .far).lift(0.054)
                .arms(150, 57, .near).arms(233, 149, .far)
        ].map { $0.time(0.09) }
        return Motion(anchor: .hip, curve: .flow, keys: half + half.map(\.mirrored))
    }

    /// Jump onto the box, land softly, stand tall, then step back down one foot at a time
    /// (as the exercise instructions say) so the loop ends exactly where it started.
    ///
    /// `dx` is the near ankle's x (or the far ankle's with `anchor(far: 1)`) and `lift` is the
    /// height of the lowest point, so feet on the box sit at `height`.
    private static func boxJump() -> Motion {
        let height = 0.3
        // The back foot lands where it started, so nothing slides when the loop restarts.
        let start = 0.24, onBox = 0.55, floorBehind = start - 0.05
        let load = Pose().torso(38, head: -10).legs(132, 206).arms(236, 232).dx(start)
        let takeoff = Pose().torso(6).legs(176, 184).arms(25, 20).lift(0.04).dx(start + 0.02)
        // Rise mostly straight up, so the toes clear the box edge before travelling over it.
        let peak = Pose().torso(22).legs(92, 198).arms(70, 60).lift(height + 0.12).dx(0.34)
        let land = Pose().torso(30).legs(128, 206).arms(115, 100).lift(height).dx(onBox)
        let absorb = Pose().torso(36).legs(120, 208).arms(120, 105).lift(height).dx(onBox)
        let top = stand.lift(height).dx(onBox)
        // Step down: the back foot reaches behind the box and lowers to the floor, then the front foot
        // lifts, comes back over the edge and lowers in front of the box. With `anchor(far: 1)` the
        // planted back foot stays put. Positions are hip-relative; the hips settle back over the floor
        // foot (a long step off the box) so the bent front knee stays clear of the box face.
        let arms = (upper: 172.0, lower: 158.0)
        let hipOverBackFoot = 0.10, hipHeight = 0.47
        let reachBack = stand.torso(6).arms(175, 160)
            .place(.near, 0.04, -0.42).place(.far, -0.16, -0.36).lift(height).dx(onBox)
        func stepping(_ nearX: Double, _ nearY: Double) -> Pose {
            stand.torso(10).arms(arms.upper, arms.lower)
                .place(.near, nearX, nearY).place(.far, -hipOverBackFoot, -hipHeight).anchor(far: 1).dx(floorBehind)
        }
        // Halfway through lowering: hips sink and move back while the front foot stays on the box.
        let lowering = stand.torso(9).arms(arms.upper, arms.lower)
            .place(.near, 0.15, -0.29).place(.far, -0.14, -0.21).lift(height).dx(onBox)
        let stepDown = stepping(onBox - floorBehind - hipOverBackFoot, height - hipHeight)  // front foot still on the box
        let frontLift = stepping(0.20, -0.12)   // lift it off the box
        let frontBack = stepping(0.04, -0.13)   // back over the edge
        let frontLower = stepping(0.02, -0.36)  // lower in front of the box
        return Motion(props: [.box(x0: 0.42, x1: 0.82, height: height)], keys: [
            stand.dx(start).time(0.35),
            load.time(0.28),
            takeoff.time(0.12),
            peak.time(0.2),
            land.time(0.16),
            absorb.time(0.14),
            top.time(0.3),
            top.time(0.3),
            reachBack.time(0.2),
            lowering.time(0.16),
            stepDown.time(0.24),
            frontLift.time(0.14),
            frontBack.time(0.14),
            frontLower.time(0.18)
        ])
    }

    private static func stepUp() -> Motion {
        let height = 0.145
        func repetition(lead: LimbSide, trail: LimbSide) -> [Pose] {
            let balance = stand.arms(196, 164, lead).arms(156, 102, trail)
            let clear = balance.place(lead, 0.02, -0.28)
            let over = balance.torso(5).place(lead, 0.17, -0.29).place(trail, 0, -0.49)
            let plant = balance.torso(8).place(lead, 0.24, height - 0.49).place(trail, 0, -0.49)
            let shift = balance.torso(15).dx(0.09).place(lead, 0.15, height - 0.48).place(trail, -0.09, -0.48)
            let rise = balance.torso(9).dx(0.16).lift(0.07).place(lead, 0.08, -0.405).place(trail, -0.14, -0.48)
            let level = balance.torso(6).dx(0.19).lift(height).place(lead, 0.05, -0.45).place(trail, -0.18, -0.45)
            let join = stand.arms(174, 144).dx(0.24).lift(height).place(trail, -0.09, -0.43)
            let top = stand.dx(0.24).lift(height)
            return [stand.time(0.28), clear.time(0.2), over.time(0.15), plant.time(0.18), shift.time(0.16),
                    rise.time(0.13), level.time(0.19), join.time(0.2), top.time(0.25), top.time(0.22),
                    join.time(0.2), level.time(0.15), rise.time(0.2), shift.time(0.2), plant.time(0.15),
                    over.time(0.2), clear.time(0.3)]
        }
        return Motion(anchor: .hip, props: [.box(x0: 0.12, x1: 0.46, height: height)],
                      keys: repetition(lead: .near, trail: .far) + repetition(lead: .far, trail: .near))
    }

    private static func walk(bell: BellHold) -> Motion {
        return Motion(anchor: .hip, bellStyle: .below, curve: .flow, bell: bell, keys: [
            stand.legs(160, 178, .near).legs(200, 205, .far).arms(176, 180, .near).arms(184, 180, .far).time(0.35),
            stand.legs(180, 182, .near).legs(170, 215, .far).time(0.35),
            stand.legs(160, 178, .far).legs(200, 205, .near).arms(176, 180, .far).arms(184, 180, .near).time(0.35),
            stand.legs(180, 182, .far).legs(170, 215, .near).time(0.35)
        ])
    }
}
