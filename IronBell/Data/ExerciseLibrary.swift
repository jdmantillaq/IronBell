import Foundation

enum ExerciseLibrary {
    static func exercise(_ id: String) -> Exercise? { byID[id] }

    static let byID: [String: Exercise] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// Ordered fallbacks when the athlete lacks the equipment for an exercise.
    static let substitutes: [String: [String]] = [
        // Kettlebell → other kettlebell → bodyweight
        "two_hand_swing": ["jump_squat", "glute_bridge"],
        "one_arm_swing": ["two_hand_swing", "jump_squat"],
        "alt_swing": ["one_arm_swing", "two_hand_swing", "jump_squat"],
        "snatch": ["one_arm_swing", "burpee"],
        "kb_clean": ["high_pull", "burpee"],
        "high_pull": ["two_hand_swing", "jump_squat"],
        "kb_deadlift": ["glute_bridge"],
        "sl_rdl": ["kb_deadlift", "glute_bridge"],
        "goblet_squat": ["air_squat"],
        "front_rack_lunge": ["lunge"],
        "goblet_bss": ["bulgarian_split_squat", "front_rack_lunge"],
        "suitcase_bss": ["goblet_bss", "front_rack_lunge"],
        "thruster": ["goblet_squat", "jump_squat"],
        "clean_press": ["push_press", "pike_push_up"],
        "strict_press": ["pike_push_up"],
        "push_press": ["strict_press", "pike_push_up"],
        "floor_press": ["push_up"],
        "bent_row": ["band_row", "superman"],
        "renegade_row": ["bent_row", "plank"],
        "tgu": ["sit_up"],
        "halo": ["worlds_greatest_stretch"],
        "around_world": ["russian_twist"],
        "windmill": ["russian_twist"],
        "farmer_carry": ["plank"],
        "suitcase_carry": ["side_plank"],
        "goblet_hold": ["air_squat"],
        // Doubles → singles
        "double_front_squat": ["goblet_squat", "air_squat"],
        "double_clean": ["kb_clean", "burpee"],
        "double_press": ["strict_press", "pike_push_up"],
        "double_swing": ["two_hand_swing", "jump_squat"],
        "double_bss": ["goblet_bss", "double_front_squat", "front_rack_lunge"],
        // Other gear
        "pull_up": ["bent_row", "band_row", "superman"],
        "toes_to_bar": ["hanging_knee_raise", "v_up"],
        "hanging_knee_raise": ["v_up"],
        "double_under": ["single_under", "jumping_jack"],
        "single_under": ["jumping_jack"],
        "box_jump": ["jump_squat"],
        "step_up": ["front_rack_lunge", "lunge"],
        "bulgarian_split_squat": ["lunge"],
        "bench_dip": ["push_up"],
        "run_200": ["single_under", "high_knees"],
        "band_pull_apart": ["reverse_snow_angel", "superman"],
        "band_row": ["bent_row", "superman"],
        // Balance
        "suitcase_balance": ["single_leg_stand"],
        "skater_stick": ["sl_reach", "single_leg_stand"],
        "sl_reach": ["single_leg_stand"],
    ]

    static let all: [Exercise] = kettlebell + doubles + bodyweight + gear + balance + stretches

    // MARK: - Kettlebell

    static let kettlebell: [Exercise] = [
        Exercise(
            id: "two_hand_swing", name: "Kettlebell Swing", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .core, .forearms, .heart],
            difficulty: 1, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "The foundation of kettlebell training. An explosive hip hinge that builds a powerful posterior chain and a big engine.",
            steps: [
                "Stand with feet a little wider than hips, bell about a foot in front of you.",
                "Hinge, grip the handle with both hands and hike the bell back between your thighs.",
                "Snap your hips forward hard so the bell floats to chest height.",
                "Let it fall back, hinge as your forearms meet your thighs, and repeat."
            ],
            cues: ["Hips drive the bell, arms are just ropes", "Stand tall at the top: squeeze glutes and brace", "Hike it like a football"],
            mistakes: ["Squatting the swing instead of hinging", "Lifting the bell with your shoulders", "Leaning back at the top"]
        ),
        Exercise(
            id: "one_arm_swing", name: "One-Arm Swing", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .obliques, .forearms, .heart],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "A swing with one hand that adds rotational demand, so your core has to resist twisting.",
            steps: [
                "Set up like a two-hand swing and grip the handle with one hand.",
                "Hike the bell back, keeping your shoulder packed down.",
                "Drive the hips to float the bell to chest height. The free arm can mirror it.",
                "Finish all reps, then switch hands."
            ],
            cues: ["Square shoulders: don't let the bell twist you", "Keep your lat engaged"],
            mistakes: ["Rotating the torso", "Shrugging the working shoulder"]
        ),
        Exercise(
            id: "alt_swing", name: "Alternating Swing", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .obliques, .forearms, .heart],
            difficulty: 2, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "A one-arm swing where you pass the bell from hand to hand at the top of each rep.",
            steps: [
                "Start a one-arm swing.",
                "At the float, when the bell is weightless, let go and catch it with the other hand.",
                "Hike back and repeat, switching every rep."
            ],
            cues: ["Switch at the weightless moment", "Eyes on the handle at the switch"],
            mistakes: ["Switching on the way down", "Letting the bell drift too high"]
        ),
        Exercise(
            id: "snatch", name: "Kettlebell Snatch", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .shoulders, .upperBack, .heart],
            difficulty: 3, perSide: true, load: .light, icon: "figure.strengthtraining.functional",
            summary: "The king of kettlebell lifts: from a swing straight to overhead in one fluid motion.",
            steps: [
                "Swing the bell back with one hand.",
                "Drive the hips and pull the elbow high and close, like starting a lawnmower.",
                "Punch your hand through the handle as the bell reaches eye level so it lands softly on your forearm.",
                "Lock out overhead, then let it drop back into the next swing."
            ],
            cues: ["Tame the arc: keep the bell close", "Punch through, don't flip it over"],
            mistakes: ["Bell crashing onto the wrist", "Pressing the bell out instead of punching through", "Big looping arc"]
        ),
        Exercise(
            id: "kb_clean", name: "Kettlebell Clean", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .biceps, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "Brings the bell from the swing into the front-rack position, ready for squats and presses.",
            steps: [
                "Hike the bell back with one hand.",
                "Drive your hips and keep the elbow close to your body.",
                "Rotate your hand around the handle so the bell lands softly in the rack: on your forearm, fist near your chin.",
                "Drop back into the hike and repeat."
            ],
            cues: ["Zip up the jacket: elbow stays close", "Meet the bell, don't let it bang you"],
            mistakes: ["Swinging wide so the bell flips onto the forearm", "Elbow flaring out in the rack"]
        ),
        Exercise(
            id: "high_pull", name: "Sumo High Pull", category: .ballistic,
            requires: [.kettlebell], muscles: [.glutes, .upperBack, .shoulders, .quads],
            difficulty: 1, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "A wide-stance deadlift that finishes with an explosive upright pull to the chin.",
            steps: [
                "Stand wide with the bell between your feet, toes slightly out.",
                "Grab the handle with both hands, chest up.",
                "Drive through your legs and pull the bell to your chin with your elbows high.",
                "Lower under control."
            ],
            cues: ["Legs first, then arms", "Elbows above the hands"],
            mistakes: ["Rounding the back off the floor", "Pulling with the arms only"]
        ),
        Exercise(
            id: "kb_deadlift", name: "Kettlebell Deadlift", category: .hinge,
            requires: [.kettlebell], muscles: [.glutes, .hamstrings, .lowerBack, .forearms],
            difficulty: 1, load: .heavy, icon: "figure.cross.training",
            summary: "The slow-strength foundation of the swing. Teaches a strong, safe hip hinge.",
            steps: [
                "Stand with the bell between your feet.",
                "Push your hips back, soft knees, flat back, and grip the handle.",
                "Pull your shoulders down, brace, and stand up by driving the hips forward.",
                "Hinge back down with control."
            ],
            cues: ["Push the floor away", "Hips back, chest proud"],
            mistakes: ["Rounding the spine", "Turning it into a squat"]
        ),
        Exercise(
            id: "sl_rdl", name: "Single-Leg Deadlift", category: .hinge,
            requires: [.kettlebell], muscles: [.hamstrings, .glutes, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.cross.training",
            summary: "Builds hamstrings, balance and hip stability one leg at a time.",
            steps: [
                "Hold the bell in the hand opposite your standing leg.",
                "Hinge forward as your free leg reaches back, keeping your hips square.",
                "Lower until your torso is near parallel, then drive back up through the heel.",
                "Finish all reps, then switch legs."
            ],
            cues: ["Long line from head to back heel", "Hips stay square to the floor"],
            mistakes: ["Opening the hip", "Locking the standing knee"]
        ),
        Exercise(
            id: "goblet_squat", name: "Goblet Squat", category: .squat,
            requires: [.kettlebell], muscles: [.quads, .glutes, .core],
            difficulty: 1, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "The best way to learn to squat: holding the bell at your chest keeps you upright.",
            steps: [
                "Hold the bell by the horns at chest height, elbows down.",
                "Feet shoulder-width, toes slightly out.",
                "Sit down between your heels with your chest tall, elbows inside your knees.",
                "Drive up through your whole foot."
            ],
            cues: ["Spread the floor with your feet", "Elbows brush the inside of your knees"],
            mistakes: ["Heels lifting", "Knees caving in", "Chest dropping forward"]
        ),
        Exercise(
            id: "goblet_hold", name: "Goblet Squat Hold", category: .mobility,
            requires: [.kettlebell], muscles: [.quads, .glutes, .core],
            difficulty: 1, measure: .seconds, load: .light, icon: "figure.flexibility",
            summary: "Sit in the bottom of a goblet squat and use your elbows to gently pry your hips open.",
            steps: [
                "Squat down holding the bell at your chest.",
                "Stay at the bottom and push your knees out with your elbows.",
                "Shift gently side to side and breathe."
            ],
            cues: ["Relax into the bottom", "Tall spine"],
            mistakes: ["Rounding forward", "Holding your breath"]
        ),
        Exercise(
            id: "front_rack_lunge", name: "Front-Rack Reverse Lunge", category: .squat,
            requires: [.kettlebell], muscles: [.quads, .glutes, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "A single-leg builder with the bell racked, which also challenges your core.",
            steps: [
                "Clean the bell to the rack position.",
                "Step back and lower until your back knee lightly touches the floor.",
                "Drive through your front heel to stand.",
                "Finish all reps, then switch the rack side and leg."
            ],
            cues: ["Torso tall", "Front shin near vertical"],
            mistakes: ["Slamming the knee down", "Leaning toward the bell"]
        ),
        Exercise(
            id: "goblet_bss", name: "Goblet Bulgarian Split Squat", category: .squat,
            requires: [.kettlebell, .bench], muscles: [.quads, .glutes, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "A split squat with the back foot up on a bench and the bell at your chest. It builds a lot of single-leg strength and stretches the hip flexor of the back leg.",
            steps: [
                "Stand about a long stride in front of a bench and rest the top of your back foot on it.",
                "Hold the bell by the horns at your chest, elbows down.",
                "Lower straight down until your back knee nearly touches the floor.",
                "Drive through the whole front foot to stand. Finish all reps, then switch legs when the app tells you."
            ],
            cues: ["Most of your weight stays on the front foot", "Go straight down, like an elevator", "Front knee tracks over your toes"],
            mistakes: ["Standing too close to the bench", "Pushing off the back foot", "Front heel lifting"]
        ),
        Exercise(
            id: "suitcase_bss", name: "Suitcase Bulgarian Split Squat", category: .squat,
            requires: [.kettlebell, .bench], muscles: [.quads, .glutes, .obliques, .forearms],
            difficulty: 2, perSide: true, load: .heavy, icon: "figure.strengthtraining.functional",
            summary: "A Bulgarian split squat holding the bell at your side, in the hand opposite the front leg. This lets you go heavier and makes your hips work to stay level.",
            steps: [
                "Rest the top of your back foot on a bench, about a long stride behind you.",
                "Hold the bell at arm's length in the hand opposite your front leg.",
                "Lower until your back knee nearly touches the floor, letting the bell hang straight down.",
                "Drive up through the front foot. Finish all reps, then swap the bell to the other hand and switch legs when the app tells you."
            ],
            cues: ["Bell in the hand opposite the working leg", "Shoulders level, don't lean toward the bell", "Slight forward lean works the glutes more"],
            mistakes: ["Letting the bell pull you sideways", "Front knee caving in", "Bouncing out of the bottom"]
        ),
        Exercise(
            id: "thruster", name: "Kettlebell Thruster", category: .squat,
            requires: [.kettlebell], muscles: [.quads, .glutes, .shoulders, .triceps, .heart],
            difficulty: 2, load: .light, icon: "figure.strengthtraining.functional",
            summary: "A squat flowing into an overhead press. A full-body conditioning staple.",
            steps: [
                "Hold the bell by the horns at your chest.",
                "Squat to depth.",
                "Drive up explosively and use that momentum to press the bell overhead.",
                "Bring it back to your chest as you descend into the next rep."
            ],
            cues: ["One fluid motion", "Lock out with biceps by your ears"],
            mistakes: ["Pausing between squat and press", "Pressing too early"]
        ),
        Exercise(
            id: "clean_press", name: "Clean & Press", category: .press,
            requires: [.kettlebell], muscles: [.shoulders, .glutes, .triceps, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.traditional",
            summary: "Clean the bell to the rack, then press it overhead. A classic total-body move.",
            steps: [
                "Clean the bell to the rack.",
                "Brace your glutes and core.",
                "Press straight up until your arm locks out by your ear.",
                "Lower it to the rack, drop it into a hike, and repeat."
            ],
            cues: ["Squeeze glutes before you press", "Forearm vertical under the bell"],
            mistakes: ["Arching the lower back", "Bell drifting forward"]
        ),
        Exercise(
            id: "strict_press", name: "Strict Press", category: .press,
            requires: [.kettlebell], muscles: [.shoulders, .triceps, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.traditional",
            summary: "Pure overhead strength from the rack position, with no leg drive.",
            steps: [
                "Start with the bell in the rack.",
                "Squeeze your fist, glutes and abs.",
                "Press up in a slight arc until you reach full lockout.",
                "Pull it back down to the rack under control."
            ],
            cues: ["Pull the bell down as if doing a pull-up", "Full-body tension"],
            mistakes: ["Leaning back", "Soft lockout"]
        ),
        Exercise(
            id: "push_press", name: "Push Press", category: .press,
            requires: [.kettlebell], muscles: [.shoulders, .triceps, .quads, .core],
            difficulty: 2, perSide: true, load: .medium, icon: "figure.strengthtraining.traditional",
            summary: "Use a quick dip and drive of the legs to press heavier and faster.",
            steps: [
                "Bell in the rack, feet hip-width.",
                "Dip a few inches by bending your knees, torso upright.",
                "Explode up and use the momentum to drive the bell to lockout.",
                "Return to the rack."
            ],
            cues: ["Short, sharp dip", "Legs start it, arm finishes it"],
            mistakes: ["Dipping too deep", "Pressing before the legs extend"]
        ),
        Exercise(
            id: "floor_press", name: "Floor Press", category: .press,
            requires: [.kettlebell], muscles: [.chest, .triceps, .shoulders],
            difficulty: 1, perSide: true, load: .heavy, icon: "figure.strengthtraining.traditional",
            summary: "A shoulder-friendly chest press lying on the floor.",
            steps: [
                "Lie on your back, knees bent, holding the bell in one hand by your chest.",
                "Elbow on the floor at about 45 degrees.",
                "Press up to lockout, keeping the wrist straight.",
                "Lower until your upper arm lightly touches the floor."
            ],
            cues: ["Knuckles to the ceiling", "Pause the elbow on the floor"],
            mistakes: ["Bent wrist", "Bouncing the elbow"]
        ),
        Exercise(
            id: "bent_row", name: "Bent-Over Row", category: .pull,
            requires: [.kettlebell], muscles: [.lats, .upperBack, .biceps, .forearms],
            difficulty: 1, perSide: true, load: .heavy, icon: "figure.strengthtraining.traditional",
            summary: "Builds a strong back and grip, and balances out all that pressing.",
            steps: [
                "Stagger your stance and hinge forward with a flat back. You can rest your free hand on your knee.",
                "Let the bell hang under your shoulder.",
                "Row it to your hip, driving the elbow back.",
                "Lower with control."
            ],
            cues: ["Elbow to the back pocket", "Don't twist"],
            mistakes: ["Rounding the back", "Yanking with the arm"]
        ),
        Exercise(
            id: "renegade_row", name: "Renegade Row", category: .pull,
            requires: [.kettlebell], muscles: [.lats, .core, .chest, .obliques],
            difficulty: 2, perSide: true, load: .light, icon: "figure.strengthtraining.traditional",
            summary: "A plank with a row. Anti-rotation core work and back strength in one.",
            steps: [
                "Start in a high plank with one hand on the bell handle, feet wide.",
                "Row the bell to your hip without rotating your hips.",
                "Place it down with control.",
                "Finish all reps, then switch sides."
            ],
            cues: ["Hips square to the floor", "Wide feet for stability"],
            mistakes: ["Hips twisting", "Sagging plank"]
        ),
        Exercise(
            id: "tgu", name: "Turkish Get-Up", category: .core,
            requires: [.kettlebell], muscles: [.shoulders, .core, .glutes, .obliques],
            // Intermediate with a light bell or dumbbell, so the coach can program it beyond advanced athletes.
            difficulty: 2, perSide: true, load: .light, icon: "figure.core.training",
            summary: "A slow, deliberate move from lying to standing with the bell locked out overhead. The ultimate stability builder.",
            steps: [
                "Lie down, press the bell up with one arm, and bend that knee with the foot flat.",
                "Roll to your elbow, then your hand.",
                "Bridge your hips up and sweep the straight leg under you into a kneeling lunge.",
                "Stand up. Then reverse every step to return to the floor."
            ],
            cues: ["Eyes on the bell", "Slow is smooth: own each position"],
            mistakes: ["Rushing", "Bent elbow under load"]
        ),
        Exercise(
            id: "halo", name: "Kettlebell Halo", category: .mobility,
            requires: [.kettlebell], muscles: [.shoulders, .upperBack, .core],
            difficulty: 1, load: .light, icon: "figure.flexibility",
            summary: "Circle the bell around your head to warm up and mobilise your shoulders.",
            steps: [
                "Hold the bell upside-down by the horns at chest height.",
                "Circle it around your head, keeping it close.",
                "Alternate directions each rep."
            ],
            cues: ["Ribs down", "Keep the bell close to your head"],
            mistakes: ["Arching the back", "Going too heavy"]
        ),
        Exercise(
            id: "around_world", name: "Around the World", category: .core,
            requires: [.kettlebell], muscles: [.core, .obliques, .forearms],
            difficulty: 1, load: .light, icon: "figure.core.training",
            summary: "Pass the bell around your waist from hand to hand. Simple and great for grip and core.",
            steps: [
                "Stand tall holding the bell in front of you.",
                "Pass it around your waist, switching hands behind and in front.",
                "Change direction halfway."
            ],
            cues: ["Hips still", "Brace like you're about to be poked"],
            mistakes: ["Swaying hips", "Dropping the bell during the pass"]
        ),
        Exercise(
            id: "windmill", name: "Kettlebell Windmill", category: .core,
            requires: [.kettlebell], muscles: [.obliques, .hamstrings, .shoulders],
            difficulty: 3, perSide: true, load: .light, icon: "figure.core.training",
            summary: "A hip hinge with the bell locked out overhead. Builds mobility, obliques and shoulder stability.",
            steps: [
                "Press the bell overhead and turn your feet about 45 degrees away from it.",
                "Push your hip toward the bell side and slide your free hand down your leg.",
                "Keep your eyes on the bell and go as low as you can control.",
                "Return to standing by driving the hip back."
            ],
            cues: ["Locked arm, vertical line", "Hinge, don't side-bend"],
            mistakes: ["Bending the elbow", "Looking away from the bell"]
        ),
        Exercise(
            id: "russian_twist", name: "Russian Twist", category: .core,
            muscles: [.obliques, .core],
            difficulty: 1, icon: "figure.core.training",
            summary: "A seated rotation for the obliques. Hold a light bell to make it harder.",
            steps: [
                "Sit and lean back slightly, heels down or lifted.",
                "Rotate your torso side to side, touching your hands or the bell to the floor.",
                "One touch on each side counts as one rep."
            ],
            cues: ["Rotate through the ribs, not the arms", "Long spine"],
            mistakes: ["Rounding the back", "Just moving the arms"]
        ),
        Exercise(
            id: "farmer_carry", name: "Farmer Carry", category: .carry,
            requires: [.kettlebell], muscles: [.forearms, .upperBack, .core],
            difficulty: 1, measure: .seconds, load: .heavy, icon: "figure.walk",
            summary: "Pick up something heavy and walk. Builds grip, posture and grit.",
            steps: [
                "Deadlift the bell, or one in each hand.",
                "Stand tall with your shoulders down.",
                "Walk with short, controlled steps for the time.",
                "If you only have one bell, switch hands halfway."
            ],
            cues: ["Crush the handle", "Tall like a soldier"],
            mistakes: ["Leaning", "Shrugging"]
        ),
        Exercise(
            id: "suitcase_carry", name: "Suitcase Carry", category: .carry,
            requires: [.kettlebell], muscles: [.obliques, .forearms, .core],
            difficulty: 1, measure: .seconds, perSide: true, load: .heavy, icon: "figure.walk",
            summary: "Carry one heavy bell at your side. Your core has to keep you from tipping over.",
            steps: [
                "Deadlift one bell to your side.",
                "Walk tall without leaning toward or away from the bell.",
                "Then carry it on the other side."
            ],
            cues: ["Level shoulders", "Ribs stacked over hips"],
            mistakes: ["Leaning away from the bell"]
        ),
    ]

    // MARK: - Double kettlebell

    static let doubles: [Exercise] = [
        Exercise(
            id: "double_swing", name: "Double Swing", category: .ballistic,
            requires: [.kettlebellPair], muscles: [.glutes, .hamstrings, .forearms, .heart],
            difficulty: 2, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "Two bells, one in each hand. Big power output and big conditioning.",
            steps: [
                "Take a wider stance with a bell in each hand.",
                "Hike both bells back between your legs.",
                "Drive the hips to float both bells to chest height.",
                "Hinge and repeat."
            ],
            cues: ["Wide stance, knuckles down", "Snap the hips"],
            mistakes: ["Narrow stance banging your knees"]
        ),
        Exercise(
            id: "double_clean", name: "Double Clean", category: .ballistic,
            requires: [.kettlebellPair], muscles: [.glutes, .hamstrings, .biceps, .core],
            difficulty: 3, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "Clean both bells into the double rack position.",
            steps: [
                "Hike both bells back.",
                "Drive the hips and keep the elbows close.",
                "Land both bells in the rack, forearms together.",
                "Drop back into the hike."
            ],
            cues: ["Elbows tight to the ribs", "Exhale as they land"],
            mistakes: ["Bells crashing", "Losing the hinge"]
        ),
        Exercise(
            id: "double_front_squat", name: "Double Front Squat", category: .squat,
            requires: [.kettlebellPair], muscles: [.quads, .glutes, .core, .upperBack],
            difficulty: 2, load: .heavy, icon: "figure.strengthtraining.functional",
            summary: "A squat with two bells in the rack. A serious leg and core builder.",
            steps: [
                "Clean both bells to the rack.",
                "Brace hard and squat to depth.",
                "Drive up, keeping your elbows tucked."
            ],
            cues: ["Big breath and brace before each rep", "Elbows in"],
            mistakes: ["Elbows flaring", "Collapsing chest"]
        ),
        Exercise(
            id: "double_bss", name: "Double Front-Rack Bulgarian Split Squat", category: .squat,
            requires: [.kettlebellPair, .bench], muscles: [.quads, .glutes, .core, .upperBack],
            difficulty: 3, perSide: true, load: .medium, icon: "figure.strengthtraining.functional",
            summary: "The hardest version: two bells in the rack and the back foot on a bench. It demands strong legs, balance and a braced trunk.",
            steps: [
                "Clean both bells to the rack.",
                "Carefully set the top of your back foot on the bench behind you.",
                "Brace, and lower until your back knee nearly touches the floor.",
                "Drive up through the front foot. Finish all reps, then switch legs when the app tells you."
            ],
            cues: ["Elbows tucked, chest tall", "Weight over the front foot", "Control the way down"],
            mistakes: ["Leaning back under the bells", "Rushing the setup onto the bench", "Short range of motion"]
        ),
        Exercise(
            id: "double_press", name: "Double Press", category: .press,
            requires: [.kettlebellPair], muscles: [.shoulders, .triceps, .core],
            difficulty: 3, load: .medium, icon: "figure.strengthtraining.traditional",
            summary: "Press two bells overhead at once. It demands total-body tension.",
            steps: [
                "Start with both bells in the rack.",
                "Squeeze your glutes and brace your abs.",
                "Press both overhead to lockout.",
                "Pull them back down to the rack."
            ],
            cues: ["Ribs down: don't arch", "Biceps by your ears"],
            mistakes: ["Overarching the lower back"]
        ),
    ]

    // MARK: - Bodyweight

    static let bodyweight: [Exercise] = [
        Exercise(
            id: "easy_march", name: "Easy March", category: .cardio,
            muscles: [.quads, .calves, .heart], measure: .seconds, icon: "figure.walk",
            summary: "Warm up gradually with comfortable steps in place.",
            steps: ["Stand tall with your knees soft.", "Alternate small steps, letting your arms swing naturally.", "Gradually pick up the pace while you can still talk easily."],
            cues: ["Quiet steps", "Relax your shoulders"], mistakes: ["Starting at a sprint"]
        ),
        Exercise(
            id: "recovery_walk", name: "Slow Walk in Place", category: .cardio,
            muscles: [.calves, .heart], measure: .seconds, icon: "figure.walk",
            summary: "Keep moving as you catch your breath.",
            steps: ["Put your equipment down safely.", "Take small steps in place, slowing gradually.", "Let your arms hang loose and breathe comfortably."],
            cues: ["Ease the pace", "Soft knees"], mistakes: ["Stopping abruptly"]
        ),
        Exercise(
            id: "relaxed_breathing", name: "Relaxed Breathing", category: .mobility,
            muscles: [.core], measure: .seconds, icon: "wind",
            summary: "Settle into an easy breathing rhythm before stretching.",
            steps: ["Stand with soft knees, arms resting at your sides.", "Let your ribs expand as you breathe in.", "Exhale slowly, releasing tension from your shoulders."],
            cues: ["Relax your jaw", "Unhurried exhale"], mistakes: ["Holding your breath", "Forcing deep breaths"]
        ),
        Exercise(
            id: "burpee", name: "Burpee", category: .cardio,
            muscles: [.chest, .quads, .core, .heart], difficulty: 2, icon: "figure.mixed.cardio",
            summary: "Everyone's favourite conditioning tool. Floor to air, over and over.",
            steps: [
                "Squat down and place your hands on the floor.",
                "Jump your feet back and lower your chest to the floor.",
                "Push up, jump your feet back to your hands.",
                "Jump and clap overhead."
            ],
            cues: ["Find a rhythm and breathe", "Step it out if you need to scale"],
            mistakes: ["Sagging hips in the plank"]
        ),
        Exercise(
            id: "push_up", name: "Push-Up", category: .press,
            muscles: [.chest, .triceps, .shoulders, .core], difficulty: 1, icon: "figure.strengthtraining.traditional",
            summary: "The classic upper-body push. Scale it with your knees on the floor or hands on a bench.",
            steps: [
                "Start in a high plank, hands under your shoulders.",
                "Lower your chest to just above the floor, elbows at 45 degrees.",
                "Push back up to full lockout."
            ],
            cues: ["Body in one straight line", "Screw your hands into the floor"],
            mistakes: ["Hips sagging", "Elbows flared out at 90 degrees"]
        ),
        Exercise(
            id: "pike_push_up", name: "Pike Push-Up", category: .press,
            muscles: [.shoulders, .triceps], difficulty: 2, icon: "figure.strengthtraining.traditional",
            summary: "A push-up with your hips high that shifts the work to your shoulders.",
            steps: [
                "Start in a downward-dog position, hips high.",
                "Bend your elbows and lower the top of your head toward the floor.",
                "Press back up."
            ],
            cues: ["Head goes forward of the hands, forming a tripod"],
            mistakes: ["Dropping the hips"]
        ),
        Exercise(
            id: "air_squat", name: "Air Squat", category: .squat,
            muscles: [.quads, .glutes], difficulty: 1, icon: "figure.strengthtraining.functional",
            summary: "A bodyweight squat. The base of everything.",
            steps: [
                "Feet shoulder-width apart.",
                "Sit your hips back and down below knee level as your arms reach forward.",
                "Stand up fully."
            ],
            cues: ["Knees track over your toes", "Weight in the whole foot"],
            mistakes: ["Partial depth", "Heels rising"]
        ),
        Exercise(
            id: "jump_squat", name: "Jump Squat", category: .squat,
            muscles: [.quads, .glutes, .calves, .heart], difficulty: 2, icon: "figure.strengthtraining.functional",
            summary: "An explosive squat that builds power in your legs.",
            steps: [
                "Squat down.",
                "Explode up and leave the ground.",
                "Land softly and go straight into the next rep."
            ],
            cues: ["Land quietly", "Arms drive you up"],
            mistakes: ["Knees caving on the landing"]
        ),
        Exercise(
            id: "lunge", name: "Alternating Lunge", category: .squat,
            muscles: [.quads, .glutes], difficulty: 1, icon: "figure.strengthtraining.functional",
            summary: "A bodyweight lunge, alternating legs.",
            steps: [
                "Step back and lower until your back knee nearly touches the floor.",
                "Drive up and alternate legs.",
                "Each leg counts as one rep."
            ],
            cues: ["Tall torso"],
            mistakes: ["Front knee caving in"]
        ),
        Exercise(
            id: "glute_bridge", name: "Glute Bridge", category: .hinge,
            muscles: [.glutes, .hamstrings], difficulty: 1, icon: "figure.cross.training",
            summary: "Wakes up your glutes and teaches hip extension.",
            steps: [
                "Lie on your back, knees bent, feet flat.",
                "Drive through your heels to lift your hips until knees, hips and shoulders line up.",
                "Squeeze at the top, then lower."
            ],
            cues: ["Ribs down, squeeze your glutes hard"],
            mistakes: ["Arching your lower back"]
        ),
        Exercise(
            id: "mountain_climber", name: "Mountain Climber", category: .cardio,
            muscles: [.core, .shoulders, .heart], difficulty: 1, icon: "figure.highintensity.intervaltraining",
            summary: "Drive your knees in fast from a plank.",
            steps: [
                "Start in a high plank.",
                "Drive one knee toward your chest, then switch quickly.",
                "Each knee counts as one rep."
            ],
            cues: ["Hips low and steady"],
            mistakes: ["Bouncing hips"]
        ),
        Exercise(
            id: "jumping_jack", name: "Jumping Jack", category: .cardio,
            muscles: [.calves, .shoulders, .heart], difficulty: 1, icon: "figure.mixed.cardio",
            summary: "Simple, effective cardio. Great for warm-ups and active recovery.",
            steps: ["Jump your feet out as your arms go overhead.", "Jump back to the start."],
            cues: ["Stay light on the balls of your feet"],
            mistakes: ["Flat-footed landings"]
        ),
        Exercise(
            id: "high_knees", name: "High Knees", category: .cardio,
            muscles: [.quads, .core, .heart], difficulty: 1, measure: .seconds, icon: "figure.run",
            summary: "Run on the spot, driving your knees to hip height.",
            steps: ["Run in place.", "Drive your knees up to hip height.", "Pump your arms."],
            cues: ["Quick feet", "Tall posture"],
            mistakes: ["Leaning back"]
        ),
        Exercise(
            id: "plank", name: "Plank", category: .core,
            muscles: [.core, .shoulders], difficulty: 1, measure: .seconds, icon: "figure.core.training",
            summary: "Hold a rigid straight line on your forearms.",
            steps: ["Forearms on the floor, elbows under your shoulders.", "Legs straight, glutes and abs tight.", "Hold."],
            cues: ["Pull your elbows toward your toes", "Squeeze your glutes"],
            mistakes: ["Sagging hips", "Butt in the air"]
        ),
        Exercise(
            id: "side_plank", name: "Side Plank", category: .core,
            muscles: [.obliques, .core], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.core.training",
            summary: "A plank on one forearm that targets your obliques.",
            steps: ["Lie on your side, elbow under your shoulder.", "Lift your hips into a straight line.", "Hold, then switch sides."],
            cues: ["Hips high and forward"],
            mistakes: ["Hips sagging"]
        ),
        Exercise(
            id: "hollow_hold", name: "Hollow Hold", category: .core,
            muscles: [.core], difficulty: 2, measure: .seconds, icon: "figure.core.training",
            summary: "A gymnastics core staple: hold a banana shape with your lower back pressed into the floor.",
            steps: [
                "Lie on your back with your arms overhead.",
                "Press your lower back into the floor and lift your shoulders and legs.",
                "Hold the shape."
            ],
            cues: ["Lower back glued to the floor", "Bend your knees to make it easier"],
            mistakes: ["Lower back arching off the floor"]
        ),
        Exercise(
            id: "sit_up", name: "Sit-Up", category: .core,
            muscles: [.core], difficulty: 1, icon: "figure.core.training",
            summary: "A full sit-up: from lying down to touching your toes.",
            steps: ["Lie down with knees bent or the soles of your feet together.", "Sit all the way up and reach for your toes.", "Lower back down with control."],
            cues: ["Use your arms to build momentum"],
            mistakes: ["Yanking on your neck"]
        ),
        Exercise(
            id: "v_up", name: "V-Up", category: .core,
            muscles: [.core], difficulty: 2, icon: "figure.core.training",
            summary: "Lift your arms and legs at the same time to meet in the middle.",
            steps: ["Lie flat with your arms overhead.", "Lift your legs and torso together, reaching for your toes.", "Lower with control."],
            cues: ["Straight legs", "Tuck your knees to make it easier"],
            mistakes: ["Crashing down"]
        ),
        Exercise(
            id: "superman", name: "Superman", category: .pull,
            muscles: [.lowerBack, .upperBack, .glutes], difficulty: 1, icon: "figure.core.training",
            summary: "A face-down back extension that strengthens your whole back line: spinal erectors, upper back and glutes. Great for desk posture and for the hinge.",
            steps: [
                "Lie face down with your arms reaching overhead and legs straight.",
                "Squeeze your glutes and lift your chest, arms and legs a few centimetres off the floor at the same time.",
                "Hold the top for a two-second count, reaching long through fingers and toes.",
                "Lower slowly and repeat."
            ],
            cues: ["Squeeze your shoulder blades", "Reach long, not high", "Eyes on the floor, neck long"],
            mistakes: ["Cranking your neck back", "Bending the knees to get the feet higher", "Rushing without a pause at the top"]
        ),
        Exercise(
            id: "reverse_snow_angel", name: "Reverse Snow Angel", category: .pull,
            muscles: [.upperBack, .shoulders, .lowerBack], difficulty: 1, icon: "figure.core.training",
            summary: "Lying face down, sweep your arms from your hips to overhead and back, like a snow angel. Builds the small upper-back and shoulder muscles that keep your shoulders healthy under the bell.",
            steps: [
                "Lie face down, forehead just off the floor, arms by your sides with palms down.",
                "Lift your chest and arms slightly off the floor.",
                "Keeping your arms straight and off the floor, sweep them out to the sides and all the way overhead.",
                "Sweep them back down to your hips the same way. That's one rep."
            ],
            cues: ["Thumbs up as the arms pass your shoulders", "Squeeze your shoulder blades down and together", "Slow and controlled the whole way"],
            mistakes: ["Letting the hands drag on the floor", "Shrugging the shoulders toward the ears", "Arching the neck to look forward"]
        ),
        Exercise(
            id: "inchworm", name: "Inchworm", category: .mobility,
            muscles: [.hamstrings, .shoulders, .core], difficulty: 1, icon: "figure.flexibility",
            summary: "Walk your hands out to a plank and back. A great warm-up.",
            steps: ["Hinge forward and place your hands on the floor.", "Walk your hands out to a plank.", "Walk them back and stand up."],
            cues: ["Keep your legs as straight as you comfortably can"],
            mistakes: ["Rushing"]
        ),
        Exercise(
            id: "worlds_greatest_stretch", name: "World's Greatest Stretch", category: .mobility,
            muscles: [.glutes, .hamstrings, .upperBack], difficulty: 1, perSide: true, icon: "figure.flexibility",
            summary: "A lunge, a rotation and a hamstring stretch in one flowing move.",
            steps: [
                "Step into a deep lunge with both hands inside your front foot.",
                "Rotate and reach your inside arm to the sky.",
                "Return your hand to the floor, straighten your front leg, then switch sides."
            ],
            cues: ["Breathe into each position"],
            mistakes: ["Bouncing"]
        ),
    ]

    // MARK: - Other equipment

    static let gear: [Exercise] = [
        Exercise(
            id: "pull_up", name: "Pull-Up", category: .pull,
            requires: [.pullUpBar], muscles: [.lats, .biceps, .upperBack, .forearms],
            difficulty: 3, icon: "figure.play",
            summary: "The ultimate upper-body pull, done strict with the knees bent so it works on a doorway bar. Scale it with a band or jumping negatives.",
            steps: [
                "Hang from the bar, hands just wider than your shoulders.",
                "Bend your knees and cross your ankles behind you so your feet stay clear of the floor and the door frame.",
                "Pull until your chin clears the bar, keeping your knees still.",
                "Lower all the way down."
            ],
            cues: ["Pull your elbows to your pockets", "Start every rep from a dead hang", "Squeeze your glutes to stop any swing"],
            mistakes: ["Half reps", "Kicking or swinging the legs", "Feet brushing the floor at the bottom"]
        ),
        Exercise(
            id: "toes_to_bar", name: "Toes-to-Bar", category: .core,
            requires: [.openBar], muscles: [.core, .lats, .forearms],
            difficulty: 3, icon: "figure.play",
            summary: "Hang from the bar and bring your toes up to touch it. Needs a tall bar with room to swing: a doorway bar is too low and narrow.",
            steps: ["Hang with an active grip.", "Kip your shoulders and bring your toes to the bar.", "Control the swing on the way down."],
            cues: ["Push the bar away as your feet come up"],
            mistakes: ["Losing your grip from too much swing"]
        ),
        Exercise(
            id: "hanging_knee_raise", name: "Hanging Knee Raise", category: .core,
            requires: [.pullUpBar], muscles: [.core, .forearms],
            difficulty: 2, icon: "figure.play",
            summary: "Hang and raise your knees to your chest. Done strict, so it fits a doorway bar.",
            steps: ["Hang from the bar with your knees slightly bent so your feet clear the floor.", "Raise your knees to chest height.", "Lower with control, without letting your feet touch down."],
            cues: ["No swinging: control it", "Curl your pelvis up at the top"],
            mistakes: ["Swinging the legs", "Dropping the legs fast"]
        ),
        Exercise(
            id: "single_under", name: "Single Unders", category: .cardio,
            requires: [.jumpRope], muscles: [.calves, .heart],
            difficulty: 1, icon: "figure.jumprope",
            summary: "Basic rope skipping: one turn per jump.",
            steps: ["Hold the handles at your hips.", "Turn the rope with your wrists.", "Make small hops off the balls of your feet."],
            cues: ["Wrists turn the rope, not your arms"],
            mistakes: ["Jumping too high", "Donkey-kicking your legs"]
        ),
        Exercise(
            id: "double_under", name: "Double Unders", category: .cardio,
            requires: [.jumpRope], muscles: [.calves, .shoulders, .heart],
            difficulty: 3, icon: "figure.jumprope",
            summary: "The rope passes under your feet twice per jump.",
            steps: ["Jump a little higher than for singles.", "Flick your wrists fast so the rope passes twice.", "Land softly and rebound."],
            cues: ["Hands stay by your hips", "Stay tall"],
            mistakes: ["Piking your legs", "Arms flaring out"]
        ),
        Exercise(
            id: "box_jump", name: "Box Jump", category: .squat,
            requires: [.box], muscles: [.quads, .glutes, .calves, .heart],
            difficulty: 2, icon: "figure.step.training",
            summary: "Jump onto a box and stand up fully at the top.",
            steps: ["Stand facing the box.", "Swing your arms and jump, landing softly with your whole foot on the box.", "Stand tall, then step down."],
            cues: ["Step down to save your Achilles"],
            mistakes: ["Landing with heels hanging off"]
        ),
        Exercise(
            id: "step_up", name: "Step-Up", category: .squat,
            requires: [.bench], muscles: [.quads, .glutes],
            difficulty: 1, icon: "figure.step.training",
            summary: "Step up onto a bench or sturdy step, alternating legs.",
            steps: ["Place one foot on the box.", "Drive through that heel to stand on the box.", "Step down and alternate."],
            cues: ["The top leg does the work"],
            mistakes: ["Pushing off the bottom foot"]
        ),
        Exercise(
            id: "bulgarian_split_squat", name: "Bulgarian Split Squat", category: .squat,
            requires: [.bench], muscles: [.quads, .glutes, .core],
            difficulty: 1, perSide: true, icon: "figure.strengthtraining.functional",
            summary: "A single-leg squat with the back foot up on a bench. It fixes left-right imbalances and builds strong, stable legs.",
            steps: [
                "Stand about a long stride in front of a bench and rest the top of your back foot on it.",
                "Hands on your hips or clasped at your chest.",
                "Lower straight down until your back knee nearly touches the floor.",
                "Drive through the whole front foot to stand. Finish all reps, then switch legs when the app tells you."
            ],
            cues: ["Most of your weight on the front foot", "Front shin roughly vertical", "Torso tall, slight forward lean"],
            mistakes: ["Front foot too close to the bench", "Pushing off the back foot", "Front knee caving in"]
        ),
        Exercise(
            id: "bench_dip", name: "Bench Dip", category: .press,
            requires: [.bench], muscles: [.triceps, .chest],
            difficulty: 1, icon: "figure.strengthtraining.traditional",
            summary: "A triceps dip using a bench or box behind you.",
            steps: ["Hands on the edge of the bench, legs out in front.", "Lower until your elbows reach 90 degrees.", "Press back up."],
            cues: ["Shoulders down and away from your ears"],
            mistakes: ["Going too deep and straining your shoulders"]
        ),
        Exercise(
            id: "band_pull_apart", name: "Band Pull-Apart", category: .pull,
            requires: [.resistanceBand], muscles: [.upperBack, .shoulders],
            difficulty: 1, icon: "infinity",
            summary: "Good for posture and a great shoulder warm-up.",
            steps: ["Hold the band at shoulder height, arms straight.", "Pull it apart until it touches your chest.", "Return slowly."],
            cues: ["Squeeze your shoulder blades together"],
            mistakes: ["Shrugging"]
        ),
        Exercise(
            id: "band_row", name: "Band Row", category: .pull,
            requires: [.resistanceBand], muscles: [.lats, .upperBack, .biceps],
            difficulty: 1, icon: "infinity",
            summary: "Anchor a band and row it toward you.",
            steps: ["Anchor the band at chest height.", "Row the handles to your ribs.", "Return slowly."],
            cues: ["Elbows back, chest proud"],
            mistakes: ["Leaning back to cheat"]
        ),
        Exercise(
            id: "run_200", name: "Run", category: .cardio,
            requires: [.runningSpace], muscles: [.quads, .calves, .heart],
            difficulty: 1, measure: .meters, icon: "figure.run",
            summary: "Get out the door and run the distance.",
            steps: ["Run the set distance at a hard but sustainable pace.", "Come back in and get straight into the next movement."],
            cues: ["Relaxed shoulders", "Quick turnover"],
            mistakes: ["Sprinting the first round and dying later"]
        ),
    ]

    // MARK: - Cool-down stretches

    /// Static stretches used by the automatic cool-down. Listed in the order they're performed:
    /// standing first, then kneeling, then on the floor.
    // MARK: - Balance

    /// Single-leg control work for stronger, more resilient knees and ankles.
    /// All bodyweight except the suitcase balance, which adds a light bell for an offset load.
    static let balance: [Exercise] = [
        Exercise(
            id: "single_leg_stand", name: "Single-Leg Balance", category: .balance,
            muscles: [.calves, .glutes, .core], measure: .seconds, perSide: true, icon: "figure.stand",
            summary: "Stand on one leg to train the small muscles that keep your ankle and knee stable.",
            steps: [
                "Stand tall and shift your weight onto one foot.",
                "Lift the other knee to hip height and hold.",
                "Keep the standing knee soft and over your toes, not caving in.",
                "Switch legs when the timer tells you."
            ],
            cues: ["Grip the floor with your whole foot", "Eyes on a fixed point"],
            mistakes: ["Standing knee caving inward", "Hip dropping on the lifted side"]
        ),
        Exercise(
            id: "sl_calf_raise", name: "Single-Leg Calf Raise", category: .balance,
            muscles: [.calves], perSide: true, icon: "figure.stand",
            summary: "Rise onto the ball of one foot to build strong, resilient calves and ankles.",
            steps: [
                "Stand on one foot. Lightly touch a wall for balance if you need to.",
                "Rise as high as you can onto the ball of your foot.",
                "Pause at the top, then lower slowly for a count of three.",
                "Finish your reps, then switch feet."
            ],
            cues: ["Slow on the way down", "Push through the big toe"],
            mistakes: ["Bouncing at the bottom", "Ankle rolling outward"]
        ),
        Exercise(
            id: "sl_reach", name: "Single-Leg Reach", category: .balance,
            muscles: [.hamstrings, .glutes, .core], perSide: true, icon: "figure.cross.training",
            summary: "A bodyweight single-leg deadlift. Hinge and reach on one leg to build knee and hip control.",
            steps: [
                "Stand on one leg with a soft knee.",
                "Hinge forward and reach both hands toward the floor as your free leg extends behind you.",
                "Keep your hips level and the standing knee over your toes.",
                "Return to standing with control. Switch legs after your reps."
            ],
            cues: ["Long line from head to back heel", "Knee tracks over the middle toes"],
            mistakes: ["Knee caving inward", "Rushing the way back up"]
        ),
        Exercise(
            id: "skater_stick", name: "Skater Hop & Stick", category: .balance,
            muscles: [.glutes, .quads, .calves], difficulty: 2, perSide: true, icon: "figure.run",
            summary: "Hop sideways onto one leg and freeze on landing. Teaches your knee and ankle to absorb force safely. Done on one leg, then the other.",
            steps: [
                "Stand on the non-working leg, a short hop away from where you'll land.",
                "Hop sideways onto the working leg, landing softly with a bent knee.",
                "Freeze for two seconds: knee over toes, hips level.",
                "Step back to the start and repeat. Only the working leg lands. Switch legs when told."
            ],
            cues: ["Land quietly", "Stick the landing before you hop again"],
            mistakes: ["Knee collapsing inward on landing", "Landing with a straight leg"]
        ),
        Exercise(
            id: "suitcase_balance", name: "Suitcase Single-Leg Balance", category: .balance,
            requires: [.kettlebell], muscles: [.glutes, .obliques, .calves, .core],
            difficulty: 2, measure: .seconds, perSide: true, load: .light, icon: "figure.stand",
            summary: "Balance on one leg holding a light bell at your side. The offset weight makes your ankle, knee and hip work harder to stay stable.",
            steps: [
                "Hold a light bell in the hand opposite your standing leg.",
                "Lift the other knee and hold, standing tall.",
                "Don't let the bell pull you sideways. Keep your shoulders level.",
                "Switch hands and legs for the other side."
            ],
            cues: ["Shoulders level", "Soft standing knee"],
            mistakes: ["Leaning toward the bell", "Using a heavy bell"]
        ),
    ]

    static let stretches: [Exercise] = [
        Exercise(
            id: "forearm_stretch", name: "Wrist & Forearm Stretch", category: .mobility,
            muscles: [.forearms, .biceps], difficulty: 1, measure: .seconds, perSide: true, icon: "hand.raised.fill",
            summary: "Undo all that gripping. Stretches the forearm flexors that work hard on swings and carries.",
            steps: [
                "Hold one arm straight out in front, palm up.",
                "With your other hand, gently pull the fingers down and back.",
                "Hold and breathe slowly. The app tells you when to switch arms."
            ],
            cues: ["Keep the elbow straight"],
            mistakes: ["Pulling hard enough to hurt"]
        ),
        Exercise(
            id: "chest_opener", name: "Chest Opener", category: .mobility,
            muscles: [.chest, .shoulders, .biceps], difficulty: 1, measure: .seconds, icon: "figure.mind.and.body",
            summary: "Clasp your hands behind you and lift your chest to open up the front of the shoulders.",
            steps: [
                "Stand tall and interlace your fingers behind your back.",
                "Straighten your arms and squeeze your shoulder blades together.",
                "Lift your hands slightly away from your body and your chest toward the ceiling."
            ],
            cues: ["Chest proud, chin level", "Breathe into the front of your shoulders"],
            mistakes: ["Arching the lower back", "Shrugging"]
        ),
        Exercise(
            id: "cross_body_shoulder", name: "Cross-Body Shoulder Stretch", category: .mobility,
            muscles: [.shoulders, .upperBack], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.cooldown",
            summary: "Pull one arm across your chest to stretch the back of the shoulder.",
            steps: [
                "Bring one arm straight across your chest.",
                "Hook your other forearm over it, just above the elbow.",
                "Gently pull it closer to your chest. Then switch arms when the app tells you."
            ],
            cues: ["Keep the shoulder down, away from your ear"],
            mistakes: ["Rotating your torso to follow the arm"]
        ),
        Exercise(
            id: "overhead_triceps", name: "Overhead Triceps Stretch", category: .mobility,
            muscles: [.triceps, .lats, .shoulders], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.cooldown",
            summary: "Reach a hand down your back to stretch the triceps and the side of the torso.",
            steps: [
                "Raise one arm, bend the elbow and let your hand drop behind your head.",
                "Use your other hand to gently push the elbow back and down.",
                "Then switch arms when the app tells you."
            ],
            cues: ["Ribs down, stand tall"],
            mistakes: ["Arching the lower back", "Pushing the head forward"]
        ),
        Exercise(
            id: "standing_side_bend", name: "Standing Side Bend", category: .mobility,
            muscles: [.obliques, .lats], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.flexibility",
            summary: "Reach up and over to lengthen the lats and obliques.",
            steps: [
                "Stand with feet hip-width apart, one hand on your hip.",
                "Reach the other arm overhead and lean away from it.",
                "Hold, then switch sides when the app tells you."
            ],
            cues: ["Lean sideways, not forward"],
            mistakes: ["Twisting the chest toward the floor"]
        ),
        Exercise(
            id: "standing_quad_stretch", name: "Standing Quad Stretch", category: .mobility,
            muscles: [.quads], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.cooldown",
            summary: "Pull your heel toward your glute to stretch the front of the thigh.",
            steps: [
                "Stand on one leg. Hold a wall or reach the free arm forward for balance.",
                "Bend the other knee and hold that ankle behind you.",
                "Keep your knees together and gently push your hips forward. Then switch legs when the app tells you."
            ],
            cues: ["Knees side by side, hips forward"],
            mistakes: ["Letting the knee drift out to the side", "Arching the lower back"]
        ),
        Exercise(
            id: "kneeling_hip_flexor", name: "Kneeling Hip Flexor Stretch", category: .mobility,
            muscles: [.quads, .glutes, .core], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.flexibility",
            summary: "A half-kneeling stretch for the hip flexors that get tight from squats and swings.",
            steps: [
                "Kneel on one knee with the other foot flat in front of you.",
                "Squeeze the glute of the back leg and shift your hips forward.",
                "Reach your arms overhead to deepen it. Then switch legs when the app tells you."
            ],
            cues: ["Squeeze the back glute"],
            mistakes: ["Arching the lower back instead of moving the hips"]
        ),
        Exercise(
            id: "down_dog", name: "Downward Dog", category: .mobility,
            muscles: [.hamstrings, .calves, .shoulders, .lats], difficulty: 1, measure: .seconds, icon: "figure.yoga",
            summary: "Hips high and heels reaching down: a stretch for the whole back of the body.",
            steps: [
                "From hands and knees, lift your hips up and back.",
                "Push the floor away and let your head hang between your arms.",
                "Press your heels toward the floor. Pedal your feet if it's tight."
            ],
            cues: ["Long spine before straight legs", "Push the floor away"],
            mistakes: ["Rounding the back to get the heels down"]
        ),
        Exercise(
            id: "cobra", name: "Cobra Stretch", category: .mobility,
            muscles: [.core, .lowerBack], difficulty: 1, measure: .seconds, icon: "figure.yoga",
            summary: "Lie face down and press your chest up to stretch the abs and hip flexors.",
            steps: [
                "Lie on your front with your hands under your shoulders.",
                "Press up gently, keeping your hips on the floor.",
                "Only go as high as feels comfortable for your lower back."
            ],
            cues: ["Shoulders away from your ears", "Hips stay down"],
            mistakes: ["Forcing the range and pinching the lower back"]
        ),
        Exercise(
            id: "childs_pose", name: "Child's Pose", category: .mobility,
            muscles: [.lats, .lowerBack, .upperBack, .shoulders], difficulty: 1, measure: .seconds, icon: "figure.mind.and.body",
            summary: "Sit back onto your heels and reach forward to relax the back and lats.",
            steps: [
                "Kneel and sit back onto your heels.",
                "Fold forward and walk your hands out in front of you.",
                "Rest your forehead on the floor and breathe deeply."
            ],
            cues: ["Reach long through the fingertips", "Slow breaths into your back"],
            mistakes: ["Hips lifting off the heels"]
        ),
        Exercise(
            id: "seated_hamstring", name: "Seated Hamstring Stretch", category: .mobility,
            muscles: [.hamstrings, .lowerBack, .calves], difficulty: 1, measure: .seconds, icon: "figure.flexibility",
            summary: "Sit with straight legs and fold forward to stretch the hamstrings after all that hinging.",
            steps: [
                "Sit with your legs straight out in front.",
                "Hinge forward from your hips with a long spine.",
                "Reach toward your shins or toes and breathe."
            ],
            cues: ["Hinge from the hips, not the upper back", "Soft knees are fine"],
            mistakes: ["Bouncing", "Rounding hard through the spine"]
        ),
        Exercise(
            id: "figure_four", name: "Figure-Four Glute Stretch", category: .mobility,
            muscles: [.glutes, .lowerBack], difficulty: 1, measure: .seconds, perSide: true, icon: "figure.cooldown",
            summary: "Lie on your back with one ankle over the opposite knee to open up the glutes.",
            steps: [
                "Lie on your back with both knees bent.",
                "Cross one ankle over the opposite knee.",
                "Pull the bottom thigh toward your chest. Then switch sides when the app tells you."
            ],
            cues: ["Flex the top foot to protect the knee"],
            mistakes: ["Lifting the head and shoulders off the floor"]
        ),
    ]
}
