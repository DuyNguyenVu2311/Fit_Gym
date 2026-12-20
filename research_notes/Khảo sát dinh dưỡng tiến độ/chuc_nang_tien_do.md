# Progress feature in leading gym and fitness apps: metrics, business rules, presentation

Research date: 2026-12-17. Note: several official help pages (help.hevyapp.com, help.fitbod.me, hevyapp.com/features, fitbod.me/blog) returned HTTP 403 to the fetch tool. For those apps, the claims below come from search-result extracts of the official pages and are marked "(search extract)". These are the vendors' own words, but the full page could not be read.

## 1. Which metrics the apps show and how they are computed

### Takeaway
All the serious lifting apps compute progress from logged sets (weight x reps). The common core is: workout volume per set, session and exercise; sets per muscle group per week; estimated 1RM (Brzycki or similar, only for low-rep sets); several kinds of PR per exercise; workout frequency or streak; and body weight and measurements. Recovery or readiness is either a heuristic from training load (Fitbod, JEFIT) or a physiological score from a wearable (WHOOP, Garmin).

### Cited Findings
**Volume and PR types**
- Hevy keeps four PR types for weight-and-reps exercises: Heaviest Weight, Best 1RM, Best Set Volume (the set with the highest weight x reps) and Best Session Volume (the most total weight across all sets of that exercise in one workout) — [Hevy: Set Records vs Personal Records](https://help.hevyapp.com/hc/en-us/articles/38279531346455-Set-Records-vs-Personal-Records) (search extract)
- Hevy separates a "set record" (heaviest weight for a given rep count, shown in a table on the exercise page) from a "personal record". Set records do not trigger the live PR announcement — [Hevy help](https://help.hevyapp.com/hc/en-us/articles/38279531346455-Set-Records-vs-Personal-Records) (search extract)
- Hevy's live PR feature alerts during the workout on a new best 1RM, heaviest weight for multiple reps, set volume, most reps or duration — [Hevy: What is a PR?](https://help.hevyapp.com/hc/en-us/articles/35649367857175) (search extract)
- Boostcamp checks four PR measures on every completed set: top weight, max set volume, estimated 1RM and actual 1RM (the heaviest single logged). Exercises without load track reps, time, distance and pace instead — [Boostcamp: Personal Records](https://www.boostcamp.app/features/personal-records)
- Alpha Progression PRs: heaviest weight, most reps, highest volume, highest estimated 1RM and highest estimated 10RM. It also shows best performances per muscle group — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)

**Estimated 1RM**
- Boostcamp uses Brzycki, `1RM = weight x 36 / (37 - reps)`, applied only to sets of 1 to 12 reps. Higher-rep sets are excluded "because the formula becomes unreliable". Warm-up sets do not count toward records — [Boostcamp](https://www.boostcamp.app/features/personal-records)
- MyFitCoach says Brzycki is most reliable for sets of 2 to 10 reps. It defines a PR as the heaviest weight for a rep range and e1RM as a projection — [MyFitCoach help](https://intercom.help/myfitcoach/en/articles/11842468-what-is-the-estimated-1rm-e1rm)
- Stronglifts puts its e1RM in the "Progress" tab and computes it from logged workouts — [Stronglifts support](https://support.stronglifts.com/article/139-understanding-your-estimated-1-rep-max-e1rm)
- Strong's App Store listing advertises graphs for "Volume and 1RM Progression" — [Strong on App Store](https://apps.apple.com/gb/app/id464254577). A 2026 review says Strong's 1RM estimator updates automatically from working sets and shows the estimated max over time per exercise — [RepReturn review](https://repreturn.com/strong-app-review/). I found no source that names Strong's formula.

**Sets per muscle group**
- Hevy's Statistics tab has "Set count per muscle group" (filter by week or month), "Muscle distribution" as a chart (last 30 days, 3 months, year, all time) and as a body diagram (current calendar week only), plus a monthly report that compares muscle distribution with the previous month — [Hevy Statistics Explained](https://help.hevyapp.com/hc/en-us/articles/35702030346903-Hevy-Statistics-Explained-Track-Your-Training-Progress-and-Muscle-Growth) (search extract); [Hevy sets per muscle group per week](https://www.hevyapp.com/features/sets-per-muscle-group-per-week/) (search extract)
- Hevy's content cites 10 to 20 weekly sets per muscle as a general guideline — [Hevy how many sets](https://www.hevyapp.com/how-many-sets/) (search extract; this is marketing content)
- Research on set counting: a 2025 Pelland et al. meta-regression (SportRxiv preprint) compared "total", "direct" and "fractional" counting (an indirect set counts as 0.5). Fractional counting predicted hypertrophy best. Hypertrophy gains levelled off around 11 fractional sets per session — [BarBend summary](https://barbend.com/news/scientifically-correct-number-sets-per-workout/); [SportRxiv preprint](https://sportrxiv.org/index.php/server/preprint/download/460/967/908). This is a preprint, so treat it as preliminary.
- Menno Henselmans also describes how to count indirect volume when designing a split — [mennohenselmans.com](https://mennohenselmans.com/how-to-count-training-volume-design-training-split/)

**Bodyweight exercises in volume**
- Hevy has three types. Assisted: effective load = bodyweight - assistance (example: 100 kg BW, 10 kg assist, 10 reps gives 900 kg volume). Only best total reps and most reps count as PRs. Weighted (pull-up, chin-up, dip): bodyweight + added weight. Partial-bodyweight exercises (weighted push-up, sit-up): only the added weight counts. Custom bodyweight exercises never add bodyweight. If no bodyweight is logged, no volume is calculated — [Hevy bodyweight types](https://help.hevyapp.com/hc/en-us/articles/38386262243223-Bodyweight-Exercises-in-Hevy-Bodyweight-vs-Assisted-vs-Weighted); [Hevy weighted BW](https://help.hevyapp.com/hc/en-us/articles/38387131819799-Weighted-Bodyweight-Exercises-Is-Bodyweight-Included-in-Volume); [Hevy assisted](https://help.hevyapp.com/hc/en-us/articles/34380762441111-Assisted-Bodyweight-Exercises-How-it-Calculates-Volume-and-PRs) (all search extracts; the weighted-BW article's own example is internally inconsistent: 110 kg load vs 10 x 90 kg)
- Alpha Progression uses bodyweight multiplied by a per-exercise percentage in its 1RM and 10RM calculations for bodyweight exercises — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- RepCount documents a "bodyweight multiplier" concept — [RepCount help](https://intercom.help/repcount/en/articles/11363446-what-is-the-bodyweight-multiplier) (search result only, not read)

**Adherence and streaks**
- Alpha Progression streaks count consecutive weeks that meet a weekly target of 1 to 7 workouts, and also consecutive training days. Week start (Sunday or Monday) is a setting — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- JEFIT's Progress tab shows a calendar heatmap of training frequency, a streak and a streak leaderboard, plus one score per workout for comparing sessions. Its "Progress Index" (weekly intensity and effort against a target zone) is paid — [JEFIT muscle recovery](https://www.jefit.com/features/muscle-recovery); [JEFIT performance tracking](https://www.jefit.com/features/performance-tracking)

**Recovery and readiness**
- Fitbod gives each muscle group a recovery percentage from 0 to 100%, from the sum of sets, reps and load across all exercises that target it. A muscle is about fully recovered after about 6 to 7 days (the official pages differ). Cardio and activity from connected apps also count. Users can override the percentage by hand — [Fitbod Muscle Recovery](https://help.fitbod.me/hc/en-us/articles/360006269014-Muscle-Recovery); [Fitbod blog](https://fitbod.me/blog/muscle-recovery/) (search extracts; no exact formula is published)
- JEFIT's Muscle Recovery body map (Progress > Body) shows recently trained muscles dark and recovered ones light, with a recovery rate and time per muscle. It is derived from "how hard you trained each muscle, and how long ago". Users in JEFIT's forum question the accuracy — [JEFIT](https://www.jefit.com/features/muscle-recovery); [JEFIT forum](https://www.jefit.com/post/102699364/do-you-pay-attention-to-the-tab-muscle-recovery)
- WHOOP Recovery runs from 0 to 100%: green 67–100, yellow 34–66, red 0–33. Inputs are HRV (the main driver), resting HR, sleep and respiratory rate, all measured during sleep and compared with the user's own baseline — [WHOOP Recovery 101](https://whoop.com/thelocker/how-does-whoop-recovery-work-101); [WHOOP podcast 40](https://www.whoop.com/thelocker/podcast-40-whoop-recovery-maximize-readiness/); [WHOOP developer 101](https://developer.whoop.com/docs/whoop-101)
- Garmin Training Readiness runs from 1 to 100 in five bands (Prime 95–100 down to Poor 1–24). Inputs are the sleep score, recovery time, HRV status, acute load, the last 3 nights of sleep history and the last 3 days of stress history. Garmin does not publish the weights — [Garmin manual](https://www8.garmin.com/manuals/webhelp/GUID-31D23DBB-57C2-4DF7-A0C9-8D1A00AB4BE7/EN-US/GUID-C21BE0C8-A08E-4DA1-B6C6-2E0E2DDDB372.html)

**Body weight, measurements and photos**
- Alpha Progression records bodyweight, body-fat % and circumferences (chest, waist, hips, neck, shoulders, thighs, calves, forearms, upper arms) and charts them as absolute values or as change. This is free — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- For MacroFactor's weight trend, see section 3.

### Inferences
- PRs should be stored as typed records per exercise (heaviest weight, best e1RM, best set volume, best session volume, plus reps-at-weight for bodyweight work), not as a single "best" number.
- e1RM must exclude warm-up sets and sets above about 10–12 reps. Otherwise PRs inflate.
- For a SQL Server design, every metric above can be derived from a set log table (session, exercise, set_no, kg, reps, is_warmup, completed). Sets per muscle needs an exercise-to-muscle mapping that has a role (primary = 1, secondary = 0.5) to support fractional counting.

### Gaps
- Strong's exact e1RM formula and PR types: its help center was not found (a guessed URL returned 404).
- Fitbod's and JEFIT's recovery formulas are not public.
- Progress photos: no official documentation was retrieved for any app in this round.

## 2. Time grouping, what is shown first, PR announcements, missed sessions and deloads

### Takeaway
Apps group by week, month and year (sometimes 30 days, 3 months or all time) and compare with the previous period. PRs are announced live on the set during the workout. Good apps use sequence-based plans, so a missed session shifts the plan instead of failing it. They also allow a PR "reset" date and planned deloads that pause progression.

### Cited Findings
- Hevy filters: last 30 days, 3 months, year, all time. The body-map view covers the current calendar week only. A monthly report compares with the previous month. The free tier is limited to 3 months of data — [Hevy Statistics Explained](https://help.hevyapp.com/hc/en-us/articles/35702030346903-Hevy-Statistics-Explained-Track-Your-Training-Progress-and-Muscle-Growth) (search extract); [Hevy monthly report](https://www.hevyapp.com/features/monthly-report/) (search extract)
- Alpha Progression has weekly, monthly and yearly reports with comparison to the previous period — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- Boostcamp charts (e1RM, actual 1RM, total volume, best set, max consecutive reps) can be viewed by day, week or month. Lifetime and "This Week" PR boards are free. The PR badge appears on the set during the workout and disappears if the set is unchecked. Users can set a new PR start date for an exercise after a break or an equipment change, and the history is kept — [Boostcamp](https://www.boostcamp.app/features/personal-records)
- Apple Fitness Trends compare the last 90 days with the last 365 days and show up or down arrows. They need 180 days of data before they appear — [Apple Support](https://support.apple.com/HT205406); [Apple Fitness trends](https://apple.co/36ggRsf)
- Missed sessions: Alpha Progression plans "are not tied to calendar dates". The user continues in sequence after missed sessions. When performance drops, the next recommendations get easier and e1RM can drop. "Alpha Progression does not assume that performance must improve every session." — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- Deloads: Alpha Progression can end a plan with a deload, or mark a single workout as a deload. Recommendations then stop pushing progression. Deloads are not available for plans with unlimited duration — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide); a deload is defined as "very few sets, or a sharp weight reduction at low effort" — [Alpha Progression glossary](https://alphaprogression.com/en/glossary/progression)

### Inferences
- Suggested screen order (based on the patterns above, not documented as a rule): summary cards for this week (sessions done/planned, sets, PRs) → per-exercise e1RM chart → sets per muscle → body weight trend. Periods should be week, month and all of the 4-week plan, each compared with the previous period.
- Deload weeks and sessions marked as deload should be excluded from "progress expected" logic and from negative trend alerts.
- A "PR start date" per member and exercise is a cheap rule that handles injury breaks.

### Gaps
- No vendor documentation says explicitly that "summary cards come before charts". Screen order should be checked against screenshots, which this round did not capture.

## 3. Integrating nutrition and rest, and "next step" recommendations

### Takeaway
MacroFactor is the reference model. A weekly check-in combines the smoothed weight trend with actual intake to back-calculate expenditure and adjust targets, and it does not penalise missed logging. Training apps give the next step per set (weight and reps). Wearables give the daily step as a readiness colour.

### Cited Findings
- MacroFactor bases expenditure and the weekly calorie target on the weight trend, not on scale weight. The trend is a moving average that weights recent weigh-ins more heavily. Missing days are filled by linear interpolation. The trend lags: it sits below scale weight while gaining and above it while losing. Raw weights show as a pale line and the trend as a solid line — [MacroFactor Weight Trend](https://help.macrofactorapp.com/dashboard/weight_trend/)
- Their example: reacting to a 2 lb week-over-week jump in scale weight could wrongly cut over 1,000 kcal/day, which is why they use the trend — [MacroFactor Weight Trend](https://help.macrofactorapp.com/dashboard/weight_trend/)
- Expenditure principle: eating 2000 kcal/day while losing at a rate that implies a 400 kcal deficit means expenditure of about 2400 kcal/day — [MacroFactor: interpret expenditure](https://help.macrofactorapp.com/en/articles/26-how-should-i-interpret-changes-to-my-energy-expenditure) (search extract)
- The weekly check-in comes after a week of logging and recommends intake and macro adjustments based on what was actually eaten, not on the plan — [MacroFactor goal adjustments](https://help.macrofactorapp.com/en/articles/222-how-does-macrofactor-make-adjustments-for-a-weight-gain-or-weight-loss-goal) (search extract)
- Weigh-in frequency: weekly is the minimum, daily is preferred, and 3 per week is enough. With no weigh-ins, expenditure goes from "updating" to "holding" instead of guessing — [MacroFactor FAQ 109](https://help.macrofactorapp.com/en/articles/109-how-frequently-do-i-need-to-log-my-weight-for-the-expenditure-algorithm-and-weekly-coaching-updates) (search extract)
- MacroFactor adds a smoothing layer so recommended changes are not 1:1 with expenditure changes. It markets itself as "adherence neutral", with no warnings or red numbers — [MacroFactor App Store](https://apps.apple.com/us/app/-/id1553503471) (marketing claim)
- Per-set next step: Alpha Progression recommends weight, reps and an optional RIR from past sessions plus today's sets. It respects the gym's real load increments: with 7.5 kg dumbbells and a 10 kg next step (+33%), it first suggests more reps at 7.5 kg. It avoids impractical barbell reloads and gives no recommendation until an exercise has been logged once — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide). Its progression model is double progression (reps first, then weight) — [Alpha Progression glossary](https://alphaprogression.com/en/glossary/progression)
- Daily step from recovery: WHOOP green means a high-strain day is reasonable, yellow means moderate and red means rest or active recovery — [WHOOP Recovery 101](https://whoop.com/thelocker/how-does-whoop-recovery-work-101). Fitbod uses muscle recovery % to choose which muscles the generated workout trains — [Fitbod How Fitbod Creates Your Workout](https://help.fitbod.me/hc/en-us/articles/360004429814-How-Fitbod-Creates-Your-Workout) (search extract)

### Inferences
- For Fit_Gym without wearables, a self-reported weekly check-in (sleep hours, energy, soreness) plus training adherence and the weight trend is a feasible substitute for HRV-based readiness. It should be labelled as self-reported, not as a physiological score.
- The weekly check-in can be a SQL table (member, week_start, trend_weight, avg_intake, sessions_done, sessions_planned, sleep_avg, recommendation_code), with one row per member per week (UNIQUE constraint).
- Next-step rule for a 4-week plan: double progression. If every set reaches the top of the rep range, increase load by the smallest available increment next session. Otherwise keep the load and aim for more reps.

### Gaps
- MacroFactor's exact smoothing constants are not published.
- No retrieved source documents how Hevy, Strong or JEFIT link sleep or nutrition into their progress screens. They appear not to do so natively, but this is not confirmed.

## 4. Common UX pitfalls and how good apps avoid them

### Takeaway
The documented pitfalls are: noisy daily weight (solved with a trend line), unreliable e1RM from high-rep sets (rep cap), volume for bodyweight exercises (explicit load rules, or reps-only PRs), inflated records from warm-ups (exclusion), punishing users for missed logging (adherence-neutral design), and recovery percentages presented with false precision.

### Cited Findings
- Noisy weight: show raw weight pale and the trend line solid, and base decisions on the trend only — [MacroFactor](https://help.macrofactorapp.com/dashboard/weight_trend/)
- e1RM inflation: cap at 12 reps — [Boostcamp](https://www.boostcamp.app/features/personal-records); or 10 reps — [MyFitCoach](https://intercom.help/myfitcoach/en/articles/11842468-what-is-the-estimated-1rm-e1rm). Brzycki is said to be accurate within 5–10% for 1–10 reps — [Fitbod strength tester](https://fitbod.me/strength-tester) (search extract). An arXiv paper notes Brzycki's original equation "was not accompanied by a formal empirical study" — [arXiv 2603.17495](https://arxiv.org/pdf/2603.17495v1.pdf) (search extract)
- Warm-ups excluded from records — [Boostcamp](https://www.boostcamp.app/features/personal-records)
- Bodyweight volume: no volume without a logged bodyweight. Assisted exercises get reps-only PRs — [Hevy assisted](https://help.hevyapp.com/hc/en-us/articles/34380762441111-Assisted-Bodyweight-Exercises-How-it-Calculates-Volume-and-PRs) (search extract)
- "Progress must go up every session" is a false assumption that Alpha Progression explicitly rejects — [Alpha Progression Guide](https://alphaprogression.com/en/blog/alpha-progression-guide)
- Recovery-percentage skepticism from users — [JEFIT forum](https://www.jefit.com/post/102699364/do-you-pay-attention-to-the-tab-muscle-recovery). WHOOP stresses that scores are relative to the personal baseline, not absolute — [WHOOP Recovery 101](https://whoop.com/thelocker/how-does-whoop-recovery-work-101)
- Volume is a hypertrophy driver with diminishing returns per session, so "more total kg" is not automatically better — [BarBend on Pelland et al.](https://barbend.com/news/scientifically-correct-number-sets-per-workout/)

### Inferences
- Total tonnage (kg lifted per month) is a vanity metric if it is shown alone. Pair it with per-exercise e1RM and hard sets per muscle compared with a target range.
- For push-ups and bodyweight squats in Fit_Gym, track reps (and AI form score) as the progress metric, not kg volume, unless a bodyweight percentage rule is stored per exercise.
- Avoid red "failed" states for missed sessions. Show done/planned and let the plan continue in sequence.

### Gaps
- No formal UX case study (for example from NN/g or a design blog) on fitness progress screens was retrieved in this round.
