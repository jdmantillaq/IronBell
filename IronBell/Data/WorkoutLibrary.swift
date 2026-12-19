import Foundation

/// Hand-built workouts. Any movement the athlete can't do with their equipment is swapped
/// automatically by `WorkoutResolver`.
enum WorkoutLibrary {
    static let all: [Workout] = [
        Workout(
            id: "swing-100", name: "Swing 100", tagline: "One hundred swings. Simple, not easy.",
            details: "A classic kettlebell test of power endurance. Break the swings into sets that you can hold with crisp form, and track your time as you get fitter.",
            focus: .engine, difficulty: 1,
            parts: [
                WorkoutPart(title: "WOD", format: .forTime(rounds: 1, capMinutes: 10), items: [.reps("two_hand_swing", 100)])
            ]
        ),
        Workout(
            id: "ember", name: "Ember", tagline: "A swing-squat-push triplet that keeps burning.",
            details: "A balanced AMRAP that hits hips, legs and upper body. Keep moving at a pace you can sustain for the whole 12 minutes.",
            focus: .fullBody, difficulty: 1,
            parts: [
                WorkoutPart(title: "WOD", format: .amrap(minutes: 12), items: [
                    .reps("two_hand_swing", 10), .reps("goblet_squat", 8), .reps("push_up", 6)
                ])
            ]
        ),
        Workout(
            id: "ladder-climb", name: "Ladder Climb", tagline: "Five rounds of press, squat and swing.",
            details: "Grind through the clean & presses, then flow through the squats and swings. Score is total time.",
            focus: .fullBody, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .forTime(rounds: 5, capMinutes: 20), items: [
                    .reps("clean_press", 5), .reps("goblet_squat", 10), .reps("two_hand_swing", 15)
                ])
            ]
        ),
        Workout(
            id: "furnace", name: "Furnace", tagline: "An EMOM that turns up the heat every minute.",
            details: "Four stations, four rounds. Finish the work early in each minute to earn more rest.",
            focus: .engine, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .emom(minutes: 16, every: 60), items: [
                    .reps("two_hand_swing", 15), .reps("burpee", 8), .reps("goblet_squat", 10), .secs("plank", 40)
                ])
            ]
        ),
        Workout(
            id: "tabata-bells", name: "Tabata Bells", tagline: "Four minutes of all-out swing-squat Tabata.",
            details: "Twenty seconds of max effort, ten seconds of rest, alternating swings and goblet squats for eight intervals. Then do it again.",
            focus: .engine, difficulty: 2,
            parts: [
                WorkoutPart(title: "Tabata 1", format: .intervals(work: 20, rest: 10, rounds: 4), items: [
                    .secs("two_hand_swing", 20), .secs("goblet_squat", 20)
                ]),
                WorkoutPart(title: "Tabata 2", format: .intervals(work: 20, rest: 10, rounds: 4), items: [
                    .secs("burpee", 20), .secs("high_pull", 20)
                ], scored: false)
            ]
        ),
        Workout(
            id: "get-up-grind", name: "Get-Up Grind", tagline: "Slow strength. Total control.",
            details: "Turkish get-ups paired with goblet squats for a slow strength and stability day. Take your time on every rep.",
            focus: .fullBody, difficulty: 2,
            parts: [
                WorkoutPart(title: "Warm-up", format: .intervals(work: 30, rest: 10, rounds: 1), items: [
                    .secs("halo", 30), .secs("goblet_hold", 30), .secs("worlds_greatest_stretch", 30), .secs("glute_bridge", 30)
                ], scored: false),
                WorkoutPart(title: "Strength", format: .sets(sets: 5, rest: 60), items: [
                    .reps("tgu", 1), .reps("goblet_squat", 5, .heavy)
                ])
            ]
        ),
        Workout(
            id: "stand-tall", name: "Stand Tall", tagline: "Get up, lock out, then swing.",
            details: "Turkish get-ups and windmills on both sides for a strong, stable overhead position, followed by a short swing-squat-push AMRAP. Use a light bell or dumbbell for the get-ups.",
            focus: .fullBody, difficulty: 2,
            parts: [
                WorkoutPart(title: "Strength", format: .sets(sets: 3, rest: 60), items: [
                    .reps("tgu", 2), .reps("windmill", 3)
                ], scored: false),
                WorkoutPart(title: "WOD", format: .amrap(minutes: 8), items: [
                    .reps("one_arm_swing", 10), .reps("goblet_squat", 8), .reps("push_up", 8)
                ])
            ]
        ),
        Workout(
            id: "press-builder", name: "Press Builder", tagline: "Stronger shoulders, stronger back.",
            details: "Heavy presses balanced with rows and a Turkish get-up on each side for shoulder stability, then a short pushing finisher.",
            focus: .upper, difficulty: 2,
            parts: [
                WorkoutPart(title: "Warm-up", format: .intervals(work: 30, rest: 10, rounds: 1), items: [
                    .secs("halo", 30), .secs("inchworm", 30), .secs("band_pull_apart", 30), .secs("push_up", 30)
                ], scored: false),
                WorkoutPart(title: "Strength", format: .sets(sets: 5, rest: 90), items: [
                    .reps("strict_press", 5, .heavy), .reps("bent_row", 8, .heavy), .reps("tgu", 1)
                ], scored: false),
                WorkoutPart(title: "Finisher", format: .amrap(minutes: 6), items: [
                    .reps("push_press", 6), .reps("push_up", 8), .reps("renegade_row", 4)
                ])
            ]
        ),
        Workout(
            id: "leg-forge", name: "Leg Forge", tagline: "Squat heavy, then empty the tank.",
            details: "Build your legs with heavy goblet squats and single-leg deadlifts, then finish with a fast lower-body AMRAP.",
            focus: .lower, difficulty: 2,
            parts: [
                WorkoutPart(title: "Warm-up", format: .intervals(work: 30, rest: 10, rounds: 1), items: [
                    .secs("jumping_jack", 30), .secs("goblet_hold", 30), .secs("glute_bridge", 30), .secs("worlds_greatest_stretch", 30)
                ], scored: false),
                WorkoutPart(title: "Strength", format: .sets(sets: 4, rest: 90), items: [
                    .reps("goblet_squat", 8, .heavy), .reps("sl_rdl", 6)
                ], scored: false),
                WorkoutPart(title: "Finisher", format: .amrap(minutes: 6), items: [
                    .reps("front_rack_lunge", 5), .reps("jump_squat", 10), .reps("two_hand_swing", 15)
                ])
            ]
        ),
        Workout(
            id: "split-decision", name: "Split Decision", tagline: "One leg at a time. No hiding.",
            details: "A single-leg session built around the Bulgarian split squat. Every one-sided move is done left, then right, so both legs get the same work. You'll need a bench or box for the back foot.",
            focus: .lower, difficulty: 2,
            parts: [
                WorkoutPart(title: "Warm-up", format: .intervals(work: 30, rest: 10, rounds: 1), items: [
                    .secs("jumping_jack", 30), .secs("worlds_greatest_stretch", 30), .secs("glute_bridge", 30), .secs("air_squat", 30)
                ], scored: false),
                WorkoutPart(title: "Strength", format: .sets(sets: 4, rest: 90), items: [
                    .reps("goblet_bss", 8, .medium), .reps("sl_rdl", 6)
                ], scored: false),
                WorkoutPart(title: "WOD", format: .emom(minutes: 10, every: 60), items: [
                    .reps("suitcase_bss", 5, .heavy), .reps("two_hand_swing", 15)
                ]),
                WorkoutPart(title: "Finisher", format: .intervals(work: 30, rest: 15, rounds: 2), items: [
                    .secs("bulgarian_split_squat", 30), .secs("plank", 30)
                ], scored: false)
            ]
        ),
        Workout(
            id: "snatch-sprint", name: "Snatch Sprint", tagline: "Five minutes. One bell. All snatches.",
            details: "The classic kettlebell snatch test, done as an AMRAP. Switch hands as often as you like. Only attempt this once your snatch is solid.",
            focus: .engine, difficulty: 3,
            parts: [
                WorkoutPart(title: "Test", format: .amrap(minutes: 5), items: [.reps("snatch", 5)])
            ]
        ),
        Workout(
            id: "long-haul", name: "The Long Haul", tagline: "A single-round chipper. Just keep moving.",
            details: "Work from top to bottom. Break it up however you need to, but don't stop moving.",
            focus: .fullBody, difficulty: 3,
            parts: [
                WorkoutPart(title: "WOD", format: .forTime(rounds: 1, capMinutes: 25), items: [
                    .reps("two_hand_swing", 50), .reps("goblet_squat", 40), .reps("push_press", 15),
                    .reps("burpee", 20), .reps("sl_rdl", 10), .reps("tgu", 2)
                ])
            ]
        ),
        Workout(
            id: "double-trouble", name: "Double Trouble", tagline: "Two bells. Fifteen minutes. A complex.",
            details: "A double-kettlebell complex: clean, front squat, press. Don't put the bells down within a round if you can help it.",
            focus: .fullBody, difficulty: 3,
            parts: [
                WorkoutPart(title: "WOD", format: .amrap(minutes: 15), items: [
                    .reps("double_clean", 5), .reps("double_front_squat", 5), .reps("double_press", 5)
                ])
            ]
        ),
        Workout(
            id: "engine-builder", name: "Engine Builder", tagline: "Forty on, twenty off. Five stations.",
            details: "A steady, aerobic interval workout. Find a pace you can repeat for every round.",
            focus: .engine, difficulty: 2,
            parts: [
                WorkoutPart(title: "Intervals", format: .intervals(work: 40, rest: 20, rounds: 3), items: [
                    .secs("two_hand_swing", 40), .secs("mountain_climber", 40), .secs("goblet_squat", 40),
                    .secs("jumping_jack", 40), .secs("high_pull", 40)
                ])
            ]
        ),
        Workout(
            id: "pull-and-swing", name: "Pull & Swing", tagline: "Bar, bell and floor every minute.",
            details: "An EMOM that pairs pulling with hips and pushing. Your pull-ups get swapped for rows if you don't have a bar.",
            focus: .upper, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .emom(minutes: 12, every: 60), items: [
                    .reps("pull_up", 5), .reps("one_arm_swing", 8), .reps("push_up", 10)
                ])
            ]
        ),
        Workout(
            id: "rope-and-bell", name: "Rope & Bell", tagline: "Skip, swing, squat. Repeat.",
            details: "A fast couplet-plus-one with the jump rope. No rope? Jumping jacks will do.",
            focus: .engine, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .forTime(rounds: 5, capMinutes: 18), items: [
                    .reps("single_under", 50), .reps("two_hand_swing", 15), .reps("goblet_squat", 10)
                ])
            ]
        ),
        Workout(
            id: "box-burner", name: "Box Burner", tagline: "Jump, thrust, repeat.",
            details: "Plyometrics plus thrusters. Step down from every box jump to protect your Achilles.",
            focus: .lower, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .amrap(minutes: 14), items: [
                    .reps("box_jump", 8), .reps("thruster", 10), .reps("step_up", 12)
                ])
            ]
        ),
        Workout(
            id: "core-forge", name: "Core Forge", tagline: "Twelve minutes of trunk work.",
            details: "Rotation, anti-rotation and stability, all with a kettlebell.",
            focus: .core, difficulty: 2,
            parts: [
                WorkoutPart(title: "Intervals", format: .intervals(work: 30, rest: 15, rounds: 3), items: [
                    .secs("around_world", 30), .secs("russian_twist", 30), .secs("hollow_hold", 30),
                    .secs("windmill", 30), .secs("plank", 30)
                ])
            ]
        ),
        Workout(
            id: "carry-day", name: "Carry Day", tagline: "Heavy things, short walks.",
            details: "Loaded carries build grip, posture and a strong trunk. Pick up the heaviest bell you own.",
            focus: .core, difficulty: 1,
            parts: [
                WorkoutPart(title: "Strength", format: .sets(sets: 4, rest: 60), items: [
                    .secs("farmer_carry", 45), .secs("suitcase_carry", 30), .reps("kb_deadlift", 10, .heavy)
                ])
            ]
        ),
        Workout(
            id: "no-bell", name: "No Bell Needed", tagline: "Bodyweight only. Anywhere, anytime.",
            details: "Travelling or away from your bells? This classic bodyweight triplet gets it done.",
            focus: .fullBody, difficulty: 1,
            parts: [
                WorkoutPart(title: "WOD", format: .amrap(minutes: 15), items: [
                    .reps("burpee", 8), .reps("air_squat", 20), .reps("sit_up", 15)
                ])
            ]
        ),
        Workout(
            id: "mobility-flow", name: "Mobility Flow", tagline: "Ten minutes to move better.",
            details: "A recovery session for rest days or after a hard week. Breathe deeply and move slowly.",
            focus: .mobility, difficulty: 1,
            parts: [
                WorkoutPart(title: "Flow", format: .intervals(work: 45, rest: 10, rounds: 2), items: [
                    .secs("halo", 45), .secs("worlds_greatest_stretch", 45), .secs("goblet_hold", 45),
                    .secs("inchworm", 45), .secs("glute_bridge", 45)
                ], scored: false)
            ]
        ),
        Workout(
            id: "run-and-bell", name: "Out & Back", tagline: "Runs and bells, outside and in.",
            details: "Alternate running with kettlebell work. No running space? The runs become rope skips or high knees.",
            focus: .engine, difficulty: 2,
            parts: [
                WorkoutPart(title: "WOD", format: .forTime(rounds: 4, capMinutes: 24), items: [
                    .meters("run_200", 400), .reps("two_hand_swing", 21), .reps("goblet_squat", 12)
                ])
            ]
        ),
    ]
}
