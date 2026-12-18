import SwiftUI

// MARK: - Pose

/// Which limb(s) a pose modifier applies to. In side view "near" is the limb closest to the camera.
/// In front view "near" is the figure's right side, drawn on the left of the screen.
enum LimbSide {
    case near, far, both
}

/// Who is holding kettlebell(s) during a segment of the animation.
enum BellHold {
    case none
    case near
    case far
    /// One bell held with both hands.
    case both
    /// One bell in each hand.
    case pair
}

/// One keyframe of a stick-figure demonstration.
///
/// Segment angles are absolute and in degrees: 0° points straight up, 90° points the way the figure
/// faces (screen right in side view), 180° points straight down and 270° points backwards.
struct Pose {
    var torso: Double = 0
    var headTilt: Double = 0
    var nUpperArm: Double = 180
    var nForearm: Double = 180
    var fUpperArm: Double = 180
    var fForearm: Double = 180
    var nThigh: Double = 180
    var nShin: Double = 180
    var fThigh: Double = 180
    var fShin: Double = 180
    /// Height of the lowest body point above the floor (jumps, standing on a box).
    var lift: Double = 0
    /// Horizontal shift of the anchor point.
    var dx: Double = 0
    /// Which foot is pinned in place: 0 = near foot, 1 = far foot, 0.5 = midway.
    var footAnchor: Double = 0
    /// 1 = bell drawn in front of the body, 0 = behind it (e.g. passing behind the head).
    var bellFront: Double = 1
    /// Seconds spent moving from this pose to the next one.
    var duration: Double = 0.6
    /// Overrides the motion's default bell holder for the segment that starts at this pose.
    var bell: BellHold?

    fileprivate var targets: [IKTarget] = []

    init() {}

    static let interpolated: [WritableKeyPath<Pose, Double>] = [
        \.torso, \.headTilt,
        \.nUpperArm, \.nForearm, \.fUpperArm, \.fForearm,
        \.nThigh, \.nShin, \.fThigh, \.fShin,
        \.lift, \.dx, \.footAnchor, \.bellFront
    ]
}

/// A hand or foot target (hip-relative) that is converted to joint angles with two-bone IK.
fileprivate struct IKTarget {
    enum Chain { case nArm, fArm, nLeg, fLeg }
    let chain: Chain
    let point: CGPoint
    /// Preferred direction for the elbow / knee to bend toward.
    let hint: CGVector
}

// MARK: - Pose builders

extension Pose {
    func torso(_ angle: Double, head: Double = 0) -> Pose {
        var p = self; p.torso = angle; p.headTilt = head; return p
    }

    func arms(_ upper: Double, _ lower: Double, _ side: LimbSide = .both) -> Pose {
        var p = self
        if side != .far { p.nUpperArm = upper; p.nForearm = lower }
        if side != .near { p.fUpperArm = upper; p.fForearm = lower }
        return p
    }

    func legs(_ thigh: Double, _ shin: Double, _ side: LimbSide = .both) -> Pose {
        var p = self
        if side != .far { p.nThigh = thigh; p.nShin = shin }
        if side != .near { p.fThigh = thigh; p.fShin = shin }
        return p
    }

    /// Place the hand(s) at a hip-relative point, solving the elbow with IK.
    func reach(_ side: LimbSide, _ x: Double, _ y: Double, elbow: CGVector = CGVector(dx: 0, dy: -1)) -> Pose {
        var p = self
        if side != .far { p.targets.append(IKTarget(chain: .nArm, point: CGPoint(x: x, y: y), hint: elbow)) }
        if side != .near { p.targets.append(IKTarget(chain: .fArm, point: CGPoint(x: x, y: y), hint: elbow)) }
        return p
    }

    /// Place the foot (ankle) at a hip-relative point, solving the knee with IK.
    func place(_ side: LimbSide, _ x: Double, _ y: Double, knee: CGVector = CGVector(dx: 1, dy: 0)) -> Pose {
        var p = self
        if side != .far { p.targets.append(IKTarget(chain: .nLeg, point: CGPoint(x: x, y: y), hint: knee)) }
        if side != .near { p.targets.append(IKTarget(chain: .fLeg, point: CGPoint(x: x, y: y), hint: knee)) }
        return p
    }

    func lift(_ v: Double) -> Pose { var p = self; p.lift = v; return p }
    func dx(_ v: Double) -> Pose { var p = self; p.dx = v; return p }
    func anchor(far v: Double) -> Pose { var p = self; p.footAnchor = v; return p }
    func bell(_ hold: BellHold) -> Pose { var p = self; p.bell = hold; return p }
    func bellBehind() -> Pose { var p = self; p.bellFront = 0; return p }
    func time(_ seconds: Double) -> Pose { var p = self; p.duration = seconds; return p }

    /// Swap near and far limbs (handy for alternating movements in side view).
    var mirrored: Pose {
        var p = self
        swap(&p.nUpperArm, &p.fUpperArm)
        swap(&p.nForearm, &p.fForearm)
        swap(&p.nThigh, &p.fThigh)
        swap(&p.nShin, &p.fShin)
        p.footAnchor = 1 - p.footAnchor
        return p
    }
}

// MARK: - Body geometry

private enum Body {
    static let torso = 0.30
    static let neck = 0.04
    static let headRadius = 0.065
    static let upperArm = 0.16
    static let forearm = 0.15
    static let thigh = 0.25
    static let shin = 0.25
    static let foot = 0.07
    static let shoulderHalfWidth = 0.10
    static let hipHalfWidth = 0.06
    static let bellRadius = 0.055
    static let barHeight = 1.3
}

private func dir(_ degrees: Double) -> CGPoint {
    let r = degrees * .pi / 180
    return CGPoint(x: sin(r), y: cos(r))
}

private func angle(of v: CGPoint) -> Double {
    atan2(v.x, v.y) * 180 / .pi
}

/// Returns `value` shifted by whole turns so it lies within ±180° of `reference`.
private func normalize(_ value: Double, near reference: Double) -> Double {
    var v = value
    while v - reference > 180 { v -= 360 }
    while v - reference < -180 { v += 360 }
    return v
}

private extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: Double) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
    var length: Double { hypot(x, y) }
    func mix(_ other: CGPoint, _ t: Double) -> CGPoint { self + (other - self) * t }
}

// MARK: - Skeleton (forward kinematics)

struct Skeleton {
    var hip = CGPoint.zero
    var nHip = CGPoint.zero, fHip = CGPoint.zero
    var neck = CGPoint.zero
    var nShoulder = CGPoint.zero, fShoulder = CGPoint.zero
    var head = CGPoint.zero
    var nElbow = CGPoint.zero, nHand = CGPoint.zero
    var fElbow = CGPoint.zero, fHand = CGPoint.zero
    var nKnee = CGPoint.zero, nAnkle = CGPoint.zero, nToe = CGPoint.zero
    var fKnee = CGPoint.zero, fAnkle = CGPoint.zero, fToe = CGPoint.zero
    var nForearmAngle = 180.0
    var fForearmAngle = 180.0

    init(_ p: Pose, front: Bool) {
        neck = hip + dir(p.torso) * Body.torso
        if front {
            let left = CGPoint(x: -cos(p.torso * .pi / 180), y: sin(p.torso * .pi / 180))
            nShoulder = neck + left * Body.shoulderHalfWidth
            fShoulder = neck - left * Body.shoulderHalfWidth
            nHip = CGPoint(x: -Body.hipHalfWidth, y: 0)
            fHip = CGPoint(x: Body.hipHalfWidth, y: 0)
        } else {
            nShoulder = neck; fShoulder = neck
            nHip = hip; fHip = hip
        }
        head = neck + dir(p.torso + p.headTilt) * (Body.neck + Body.headRadius)

        nElbow = nShoulder + dir(p.nUpperArm) * Body.upperArm
        nHand = nElbow + dir(p.nForearm) * Body.forearm
        fElbow = fShoulder + dir(p.fUpperArm) * Body.upperArm
        fHand = fElbow + dir(p.fForearm) * Body.forearm
        nForearmAngle = p.nForearm
        fForearmAngle = p.fForearm

        nKnee = nHip + dir(p.nThigh) * Body.thigh
        nAnkle = nKnee + dir(p.nShin) * Body.shin
        fKnee = fHip + dir(p.fThigh) * Body.thigh
        fAnkle = fKnee + dir(p.fShin) * Body.shin
        if front {
            nToe = nAnkle + CGPoint(x: -0.045, y: 0)
            fToe = fAnkle + CGPoint(x: 0.045, y: 0)
        } else {
            nToe = nAnkle + dir(p.nShin - 90) * Body.foot
            fToe = fAnkle + dir(p.fShin - 90) * Body.foot
        }
    }

    /// Points used for grounding and framing.
    var points: [CGPoint] {
        [hip, nHip, fHip, neck, nShoulder, fShoulder, nElbow, nHand, fElbow, fHand,
         nKnee, nAnkle, nToe, fKnee, fAnkle, fToe,
         head + CGPoint(x: 0, y: -Body.headRadius)]
    }

    var hands: CGPoint { nHand.mix(fHand, 0.5) }

    mutating func translate(by d: CGPoint) {
        for path in Skeleton.pointPaths { self[keyPath: path] = self[keyPath: path] + d }
    }

    private static let pointPaths: [WritableKeyPath<Skeleton, CGPoint>] = [
        \.hip, \.nHip, \.fHip, \.neck, \.nShoulder, \.fShoulder, \.head,
        \.nElbow, \.nHand, \.fElbow, \.fHand,
        \.nKnee, \.nAnkle, \.nToe, \.fKnee, \.fAnkle, \.fToe
    ]
}

// MARK: - Motion

/// A looping, keyframed demonstration of one exercise.
struct Motion {
    enum ViewAngle { case side, front }
    enum Anchor { case feet, hands, hip }
    /// `.overhead` is a bird's-eye view of a body lying on the floor (use with `view: .front`):
    /// no floor line is drawn and the hips stay fixed, so movements parallel to the floor read clearly.
    enum Support { case ground, hang, overhead }
    enum BellStyle { case auto, below, above }
    enum Curve {
        /// Eases in and out of every keyframe: good for strength moves with clear end positions.
        case ease
        /// Smooth continuous spline through the keyframes: good for cyclic moves like running.
        case flow
    }
    enum Prop {
        case bar
        case box(x0: Double, x1: Double, height: Double)
        case benchUnderHands
        case bandAnchor(CGPoint)
        case bandBetweenHands
    }

    struct Frame {
        var skeleton: Skeleton
        var bell: BellHold
        var bellFront: Double
        var ropePhase: Double
    }

    var view: ViewAngle = .side
    var anchor: Anchor = .feet
    var support: Support = .ground
    var bellStyle: BellStyle = .auto
    var curve: Curve = .ease
    var bell: BellHold = .none
    var props: [Prop] = []
    /// Number of rope turns per loop (0 = no jump rope).
    var ropeTurns: Int = 0
    var ropeOffset: Double = 0

    private(set) var keys: [Pose] = []
    private(set) var cycle: Double = 1
    private(set) var bounds = CGRect(x: -0.6, y: -0.1, width: 1.2, height: 1.2)

    init(view: ViewAngle = .side, anchor: Anchor = .feet, support: Support = .ground,
         bellStyle: BellStyle = .auto, curve: Curve = .ease, bell: BellHold = .none,
         props: [Prop] = [], ropeTurns: Int = 0, ropeOffset: Double = 0, keys: [Pose]) {
        self.view = view
        self.anchor = anchor
        self.support = support
        self.bellStyle = bellStyle
        self.curve = curve
        self.bell = bell
        self.props = props
        self.ropeTurns = ropeTurns
        self.ropeOffset = ropeOffset
        self.keys = keys.map { Motion.resolveIK($0, front: view == .front) }
        if self.keys.isEmpty { self.keys = [Pose()] }
        self.cycle = max(self.keys.reduce(0) { $0 + $1.duration }, 0.1)
        self.bounds = computeBounds()
    }

    // MARK: IK

    private static func resolveIK(_ pose: Pose, front: Bool) -> Pose {
        var p = pose
        for target in pose.targets {
            let skeleton = Skeleton(p, front: front)
            switch target.chain {
            case .nArm:
                let (u, l) = solve(root: skeleton.nShoulder, target: target.point,
                                   a: Body.upperArm, b: Body.forearm, hint: target.hint)
                p.nUpperArm = normalize(u, near: p.nUpperArm)
                p.nForearm = normalize(l, near: p.nForearm)
            case .fArm:
                let (u, l) = solve(root: skeleton.fShoulder, target: target.point,
                                   a: Body.upperArm, b: Body.forearm, hint: target.hint)
                p.fUpperArm = normalize(u, near: p.fUpperArm)
                p.fForearm = normalize(l, near: p.fForearm)
            case .nLeg:
                let (u, l) = solve(root: skeleton.nHip, target: target.point,
                                   a: Body.thigh, b: Body.shin, hint: target.hint)
                p.nThigh = normalize(u, near: p.nThigh)
                p.nShin = normalize(l, near: p.nShin)
            case .fLeg:
                let (u, l) = solve(root: skeleton.fHip, target: target.point,
                                   a: Body.thigh, b: Body.shin, hint: target.hint)
                p.fThigh = normalize(u, near: p.fThigh)
                p.fShin = normalize(l, near: p.fShin)
            }
        }
        p.targets = []
        return p
    }

    /// Two-bone IK. Returns absolute angles for the upper and lower segment.
    private static func solve(root: CGPoint, target: CGPoint, a: Double, b: Double, hint: CGVector) -> (Double, Double) {
        let v = target - root
        let rawDistance = max(v.length, 0.0001)
        let d = min(max(rawDistance, abs(a - b) + 0.001), a + b - 0.0001)
        let reach = root + v * (d / rawDistance)
        let base = angle(of: v)
        let cosBeta = (a * a + d * d - b * b) / (2 * a * d)
        let beta = acos(min(max(cosBeta, -1), 1)) * 180 / .pi

        var best: (Double, Double, Double)?
        for sign in [1.0, -1.0] {
            let upper = base + sign * beta
            let joint = root + dir(upper) * a
            let mid = root.mix(reach, 0.5)
            let score = (joint.x - mid.x) * hint.dx + (joint.y - mid.y) * hint.dy
            let lower = angle(of: reach - joint)
            if best == nil || score > best!.2 { best = (upper, lower, score) }
        }
        return (best?.0 ?? 180, best?.1 ?? 180)
    }

    // MARK: Sampling

    /// Interpolated pose at a time (seconds), looping.
    func pose(at time: Double) -> (pose: Pose, index: Int) {
        var t = time.truncatingRemainder(dividingBy: cycle)
        if t < 0 { t += cycle }
        let n = keys.count
        var index = 0
        while index < n - 1 && t >= keys[index].duration {
            t -= keys[index].duration
            index += 1
        }
        let u = keys[index].duration > 0 ? min(max(t / keys[index].duration, 0), 1) : 1
        let p1 = keys[index]
        let p2 = keys[(index + 1) % n]

        var result = p1
        switch curve {
        case .ease:
            let e = u * u * (3 - 2 * u)
            for path in Pose.interpolated {
                result[keyPath: path] = p1[keyPath: path] + (p2[keyPath: path] - p1[keyPath: path]) * e
            }
        case .flow:
            let p0 = keys[(index - 1 + n) % n]
            let p3 = keys[(index + 2) % n]
            let u2 = u * u, u3 = u2 * u
            for path in Pose.interpolated {
                let a = p0[keyPath: path], b = p1[keyPath: path], c = p2[keyPath: path], d = p3[keyPath: path]
                result[keyPath: path] = 0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u2 + (-a + 3 * b - 3 * c + d) * u3)
            }
        }
        return (result, index)
    }

    func frame(at time: Double) -> Frame {
        let (p, index) = pose(at: time)
        let skeleton = place(p)
        var phase = 0.0
        if ropeTurns > 0 {
            var fraction = time.truncatingRemainder(dividingBy: cycle) / cycle
            if fraction < 0 { fraction += 1 }
            phase = fraction * Double(ropeTurns) * 360 + ropeOffset
        }
        return Frame(skeleton: skeleton, bell: keys[index].bell ?? bell,
                     bellFront: p.bellFront, ropePhase: phase)
    }

    /// Runs FK and moves the skeleton into world space (floor at y = 0).
    private func place(_ p: Pose) -> Skeleton {
        var s = Skeleton(p, front: view == .front)
        let ax: Double
        switch anchor {
        case .feet: ax = s.nAnkle.x + (s.fAnkle.x - s.nAnkle.x) * p.footAnchor
        case .hands: ax = s.hands.x
        case .hip: ax = s.hip.x
        }
        let dy: Double
        switch support {
        case .ground: dy = p.lift - (s.points.map(\.y).min() ?? 0)
        case .hang: dy = Body.barHeight - s.hands.y + p.lift
        case .overhead: dy = 0.6 - s.hip.y + p.lift
        }
        s.translate(by: CGPoint(x: p.dx - ax, y: dy))
        return s
    }

    // MARK: Bells

    func bellCenters(for frame: Frame) -> [(center: CGPoint, hand: CGPoint)] {
        let s = frame.skeleton
        switch frame.bell {
        case .none: return []
        case .near: return [bellCenter(hand: s.nHand, forearm: s.nForearmAngle)]
        case .far: return [bellCenter(hand: s.fHand, forearm: s.fForearmAngle)]
        case .both: return [bellCenter(hand: s.hands, forearm: s.nForearmAngle)]
        case .pair:
            return [bellCenter(hand: s.fHand, forearm: s.fForearmAngle),
                    bellCenter(hand: s.nHand, forearm: s.nForearmAngle)]
        }
    }

    private func bellCenter(hand: CGPoint, forearm: Double) -> (center: CGPoint, hand: CGPoint) {
        let r = Body.bellRadius * 1.15
        let down = hand + CGPoint(x: 0, y: -r)
        switch bellStyle {
        case .below: return (down, hand)
        case .above: return (hand + CGPoint(x: 0, y: r), hand)
        case .auto:
            // Hanging arm: bell hangs below the fist. Horizontal arm: bell continues the arm line.
            // Raised arm (rack / overhead): bell rests on the back of the forearm.
            let d = dir(forearm)
            let c = cos(forearm * .pi / 180)
            let wUp = min(max((c - 0.2) / 0.6, 0), 1)
            let wDown = min(max((-c - 0.2) / 0.6, 0), 1)
            let wAlong = max(1 - wUp - wDown, 0)
            let along = hand + d * r
            let back = CGPoint(x: -c, y: sin(forearm * .pi / 180))
            let up = hand + back * (r * 0.85) - d * (r * 0.3)
            let center = down * wDown + along * wAlong + up * wUp
            return (center, hand)
        }
    }

    // MARK: Framing

    private func computeBounds() -> CGRect {
        var minX = Double.infinity, maxX = -Double.infinity
        // Grounded moves always keep the floor in frame; hanging moves frame only the body and bar.
        var minY = support == .ground ? 0.0 : Double.infinity
        var maxY = -Double.infinity
        func add(_ p: CGPoint, pad: Double = 0) {
            minX = min(minX, p.x - pad); maxX = max(maxX, p.x + pad)
            minY = min(minY, p.y - pad); maxY = max(maxY, p.y + pad)
        }
        // Sample the whole loop so spline overshoot and IK paths are captured too.
        let samples = max(keys.count * 6, 24)
        for i in 0..<samples {
            let f = frame(at: cycle * Double(i) / Double(samples))
            f.skeleton.points.forEach { add($0) }
            add(f.skeleton.head, pad: Body.headRadius)
            for bell in bellCenters(for: f) { add(bell.center, pad: Body.bellRadius) }
            if ropeTurns > 0 {
                let c = ropeCenter(f.skeleton)
                add(c + CGPoint(x: Self.ropeRadii.width, y: Self.ropeRadii.height))
                add(c - CGPoint(x: Self.ropeRadii.width, y: Self.ropeRadii.height))
            }
        }
        for prop in props {
            switch prop {
            case .bar:
                add(CGPoint(x: -0.35, y: Body.barHeight + 0.04)); add(CGPoint(x: 0.35, y: Body.barHeight))
            case let .box(x0, x1, h):
                add(CGPoint(x: x0, y: h)); add(CGPoint(x: x1, y: 0))
            case .benchUnderHands:
                let hands = frame(at: 0).skeleton.hands
                add(CGPoint(x: hands.x - 0.32, y: hands.y))
            case let .bandAnchor(p):
                add(p, pad: 0.03)
            case .bandBetweenHands:
                break
            }
        }
        let pad = 0.1
        return CGRect(x: minX - pad, y: minY - 0.07, width: (maxX - minX) + pad * 2, height: (maxY - minY) + pad + 0.07)
    }

    static let ropeRadii = CGSize(width: 0.34, height: 0.62)

    func ropeCenter(_ s: Skeleton) -> CGPoint {
        CGPoint(x: s.hands.x, y: s.hip.y + 0.06)
    }
}

// MARK: - View

/// Looping stick-figure animation that demonstrates an exercise.
struct ExerciseAnimationView: View {
    let exercise: Exercise
    var isAnimating = true
    var tint: Color = .ember
    /// Freeze the animation at a fraction (0...1) of its loop. Used by previews.
    var frozenAt: Double? = nil

    var body: some View {
        let motion = exercise.motion
        Group {
            if let frozenAt {
                Canvas { ctx, size in
                    ExerciseRenderer(motion: motion, tint: tint)
                        .draw(in: &ctx, size: size, time: frozenAt * motion.cycle)
                }
            } else {
                TimelineView(.animation(minimumInterval: nil, paused: !isAnimating)) { context in
                    Canvas { ctx, size in
                        ExerciseRenderer(motion: motion, tint: tint)
                            .draw(in: &ctx, size: size, time: context.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Animated demonstration of \(exercise.name)")
        .accessibilityAddTraits(.isImage)
    }
}

private struct ExerciseRenderer {
    let motion: Motion
    let tint: Color

    func draw(in ctx: inout GraphicsContext, size: CGSize, time: Double) {
        let b = motion.bounds
        let scale = min(size.width / b.width, size.height / b.height)
        let offset = CGPoint(x: (size.width - b.width * scale) / 2, y: (size.height - b.height * scale) / 2)
        func pt(_ p: CGPoint) -> CGPoint {
            CGPoint(x: offset.x + (p.x - b.minX) * scale, y: offset.y + (b.maxY - p.y) * scale)
        }

        let frame = motion.frame(at: time)
        let s = frame.skeleton
        let front = motion.view == .front
        let lineWidth = 0.05 * scale
        let limbStyle = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        let figure = Color.white
        let farFigure = front ? Color.white : Color.white.opacity(0.42)

        // Floor (hanging moves are framed without it).
        let grounded = motion.support == .ground
        if grounded {
            let floorY = pt(.zero).y
            var floor = Path()
            floor.move(to: CGPoint(x: 0, y: floorY))
            floor.addLine(to: CGPoint(x: size.width, y: floorY))
            ctx.stroke(floor, with: .color(.white.opacity(0.14)), lineWidth: max(1, scale * 0.012))
        }

        // Bird's-eye moves lie on a mat seen from above.
        if motion.support == .overhead {
            let topLeft = pt(CGPoint(x: b.minX, y: b.maxY))
            let mat = CGRect(x: topLeft.x, y: topLeft.y, width: b.width * scale, height: b.height * scale)
                .insetBy(dx: 0.02 * scale, dy: 0.02 * scale)
            let shape = Path(roundedRect: mat, cornerRadius: 0.05 * scale)
            ctx.fill(shape, with: .color(.white.opacity(0.05)))
            ctx.stroke(shape, with: .color(.white.opacity(0.14)), lineWidth: max(1, scale * 0.01))
        }

        // Soft shadow under the figure, fading as it leaves the floor.
        let lowest = s.points.map(\.y).min() ?? 0
        let shadowAlpha = max(0, 0.28 - lowest * 0.6)
        if grounded && shadowAlpha > 0 {
            let c = pt(CGPoint(x: s.hip.x, y: 0))
            let w = 0.42 * scale
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - w * 0.06, width: w, height: w * 0.12)),
                     with: .color(.black.opacity(shadowAlpha)))
        }

        drawProps(&ctx, frame: frame, scale: scale, pt: pt)

        func polyline(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points.map(pt))
            return path
        }

        let bells = motion.bellCenters(for: frame)
        let bellsBehind = frame.bellFront < 0.5
        let farBellOnly = !front && frame.bell == .far

        if bellsBehind { drawBells(&ctx, bells: bells, scale: scale, pt: pt, dim: true) }

        // Far limbs
        ctx.stroke(polyline([s.fHip, s.fKnee, s.fAnkle, s.fToe]), with: .color(farFigure), style: limbStyle)
        ctx.stroke(polyline([s.fShoulder, s.fElbow, s.fHand]), with: .color(farFigure), style: limbStyle)
        if farBellOnly && !bellsBehind { drawBells(&ctx, bells: bells, scale: scale, pt: pt, dim: false) }

        // Torso and head
        if front {
            ctx.stroke(polyline([s.nHip, s.fHip]), with: .color(figure), style: limbStyle)
            ctx.stroke(polyline([s.nShoulder, s.fShoulder]), with: .color(figure), style: limbStyle)
        }
        ctx.stroke(polyline([s.hip, s.neck]),
                   with: .color(figure),
                   style: StrokeStyle(lineWidth: lineWidth * 1.35, lineCap: .round))
        let head = pt(s.head)
        let r = Body.headRadius * scale
        ctx.fill(Path(ellipseIn: CGRect(x: head.x - r, y: head.y - r, width: r * 2, height: r * 2)),
                 with: .color(figure))

        // Near limbs
        ctx.stroke(polyline([s.nHip, s.nKnee, s.nAnkle, s.nToe]), with: .color(figure), style: limbStyle)
        ctx.stroke(polyline([s.nShoulder, s.nElbow, s.nHand]), with: .color(figure), style: limbStyle)

        if !bellsBehind && !farBellOnly { drawBells(&ctx, bells: bells, scale: scale, pt: pt, dim: false) }

        if motion.ropeTurns > 0 { drawRope(&ctx, frame: frame, scale: scale, pt: pt) }
    }

    private func drawBells(_ ctx: inout GraphicsContext, bells: [(center: CGPoint, hand: CGPoint)],
                           scale: Double, pt: (CGPoint) -> CGPoint, dim: Bool) {
        let r = Body.bellRadius * scale
        let color = dim ? tint.opacity(0.45) : tint
        for bell in bells {
            let c = pt(bell.center)
            let h = pt(bell.hand)
            let v = CGPoint(x: h.x - c.x, y: h.y - c.y)
            let len = max(v.length, 0.001)
            let handle = CGPoint(x: c.x + v.x / len * r * 0.9, y: c.y + v.y / len * r * 0.9)
            let hr = r * 0.58
            ctx.stroke(Path(ellipseIn: CGRect(x: handle.x - hr, y: handle.y - hr, width: hr * 2, height: hr * 2)),
                       with: .color(color), lineWidth: r * 0.32)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                     with: .color(color))
        }
    }

    private func drawProps(_ ctx: inout GraphicsContext, frame: Motion.Frame, scale: Double, pt: (CGPoint) -> CGPoint) {
        let propFill = Color.white.opacity(0.10)
        let propStroke = Color.white.opacity(0.3)
        let s = frame.skeleton
        for prop in motion.props {
            switch prop {
            case .bar:
                var bar = Path()
                bar.move(to: pt(CGPoint(x: -0.35, y: Body.barHeight)))
                bar.addLine(to: pt(CGPoint(x: 0.35, y: Body.barHeight)))
                ctx.stroke(bar, with: .color(.white.opacity(0.55)),
                           style: StrokeStyle(lineWidth: 0.03 * scale, lineCap: .round))
            case let .box(x0, x1, h):
                let a = pt(CGPoint(x: x0, y: h)), c = pt(CGPoint(x: x1, y: 0))
                let rect = Path(roundedRect: CGRect(x: a.x, y: a.y, width: c.x - a.x, height: c.y - a.y),
                                cornerRadius: 0.015 * scale)
                ctx.fill(rect, with: .color(propFill))
                ctx.stroke(rect, with: .color(propStroke), lineWidth: max(1, 0.01 * scale))
            case .benchUnderHands:
                let hands = motion.frame(at: 0).skeleton.hands
                let a = pt(CGPoint(x: hands.x - 0.32, y: hands.y - 0.012))
                let c = pt(CGPoint(x: hands.x + 0.01, y: 0))
                let rect = Path(roundedRect: CGRect(x: a.x, y: a.y, width: c.x - a.x, height: c.y - a.y),
                                cornerRadius: 0.015 * scale)
                ctx.fill(rect, with: .color(propFill))
                ctx.stroke(rect, with: .color(propStroke), lineWidth: max(1, 0.01 * scale))
            case let .bandAnchor(anchor):
                var post = Path()
                post.move(to: pt(CGPoint(x: anchor.x + 0.03, y: 0)))
                post.addLine(to: pt(CGPoint(x: anchor.x + 0.03, y: anchor.y + 0.15)))
                ctx.stroke(post, with: .color(propStroke), style: StrokeStyle(lineWidth: 0.03 * scale, lineCap: .round))
                var band = Path()
                band.move(to: pt(anchor))
                band.addLine(to: pt(s.hands))
                ctx.stroke(band, with: .color(tint.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 0.018 * scale, lineCap: .round))
            case .bandBetweenHands:
                break
            }
        }
        if motion.props.contains(where: { if case .bandBetweenHands = $0 { return true }; return false }) {
            var band = Path()
            band.move(to: pt(s.nHand))
            band.addLine(to: pt(s.fHand))
            ctx.stroke(band, with: .color(tint.opacity(0.9)),
                       style: StrokeStyle(lineWidth: 0.02 * scale, lineCap: .round))
        }
    }

    private func drawRope(_ ctx: inout GraphicsContext, frame: Motion.Frame, scale: Double, pt: (CGPoint) -> CGPoint) {
        let s = frame.skeleton
        let center = motion.ropeCenter(s)
        let radii = Motion.ropeRadii
        let phase = frame.ropePhase * .pi / 180
        let tip = CGPoint(x: center.x + radii.width * sin(phase), y: center.y + radii.height * cos(phase))
        // The rope leaves each hand, bulges around the tip and returns: draw it as two soft curves.
        let bulge = CGPoint(x: -cos(phase) * 0.14, y: sin(phase) * 0.14)
        var rope = Path()
        rope.move(to: pt(s.nHand))
        rope.addQuadCurve(to: pt(tip), control: pt(s.nHand.mix(tip, 0.6) + bulge))
        rope.addQuadCurve(to: pt(s.fHand), control: pt(s.fHand.mix(tip, 0.6) - bulge))
        ctx.stroke(rope, with: .color(tint.opacity(0.9)),
                   style: StrokeStyle(lineWidth: 0.014 * scale, lineCap: .round, lineJoin: .round))
    }
}

extension Exercise {
    /// The keyframed demonstration for this exercise.
    var motion: Motion { ExerciseMotions.motion(for: id) }
}

#Preview("Animated") {
    ExerciseAnimationView(exercise: ExerciseLibrary.all[0])
        .frame(height: 260)
        .background(Color.card)
}

/// Contact sheet of every exercise at several points in its loop, for checking poses.
private struct MotionContactSheet: View {
    let exercises: ArraySlice<Exercise>

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 330))], spacing: 6) {
            ForEach(Array(exercises)) { exercise in
                VStack(spacing: 0) {
                    Text(exercise.id).font(.caption2).foregroundStyle(.secondary)
                    HStack(spacing: 2) {
                        ForEach([0.0, 0.2, 0.4, 0.6, 0.8], id: \.self) { f in
                            ExerciseAnimationView(exercise: exercise, frozenAt: f)
                                .frame(width: 64, height: 64)
                                .background(Color.card)
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.black)
    }
}

#Preview("Contact sheet 1") { MotionContactSheet(exercises: ExerciseLibrary.all[0..<10]) }
#Preview("Contact sheet 2") { MotionContactSheet(exercises: ExerciseLibrary.all[10..<20]) }
#Preview("Contact sheet 3") { MotionContactSheet(exercises: ExerciseLibrary.all[20..<30]) }
#Preview("Contact sheet 4") { MotionContactSheet(exercises: ExerciseLibrary.all[30..<40]) }
#Preview("Contact sheet 5") { MotionContactSheet(exercises: ExerciseLibrary.all[40..<50]) }
#Preview("Contact sheet 6") { MotionContactSheet(exercises: ExerciseLibrary.all[50..<63]) }
#Preview("Back work") {
    MotionContactSheet(exercises: ArraySlice(
        ["superman", "reverse_snow_angel"].compactMap(ExerciseLibrary.exercise)
    ))
}
#Preview("Bar work") {
    MotionContactSheet(exercises: ArraySlice(
        ["pull_up", "hanging_knee_raise", "toes_to_bar"].compactMap(ExerciseLibrary.exercise)
    ))
}
#Preview("Split squats") {
    MotionContactSheet(exercises: ArraySlice(
        ["bulgarian_split_squat", "goblet_bss", "suitcase_bss", "double_bss"].compactMap(ExerciseLibrary.exercise)
    ))
}
#Preview("Contact sheet 7 – stretches") { MotionContactSheet(exercises: ExerciseLibrary.stretches[0..<6]) }
#Preview("Contact sheet 8 – stretches") { MotionContactSheet(exercises: ExerciseLibrary.stretches[6...]) }
