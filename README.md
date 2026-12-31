# Telugu Padakeli

An offline, Telugu-first Flutter learning and crossword app for children,
families, students and older adults. No account, analytics, ads, live AI,
speech recognition, runtime font download or backend is required.

## Reporting problems

Settings > Report a problem opens a bilingual description form. Diagnostic
attachment is **optional and unchecked**. Preview shows the exact report before
Share opens the device's share menu with a UTF-8 text file. The user chooses
their developer contact or helper and finishes sending in that app; there is no
configured support inbox, automatic upload, or delivery confirmation.
Descriptions are not saved in gameplay or diagnostic preferences. Users should
not include private information; children should ask a parent or guardian.
Temporary report files may remain in sharing caches, and already-shared copies
cannot be recalled by clearing local history.

Local diagnostics are separate from learning progress. Settings provides an
on/off switch (off also clears history), Clear diagnostic history, and visible
storage-failure/retry handling. History is capped at 100 events and seven days,
pruned on startup, changes, export and expiry while the app runs. It records
only UTC timestamps, allowlisted screen names, bounded level numbers (1-20) when
available, and fixed Flutter/platform/storage error categories. Repeated
answers do not create an event unless the screen/level changes. Raw errors,
stacks, saved answers, user identifiers, screenshots and device identifiers are
never added. There is no remote analytics SDK. Recent error categories may help
identify the affected flow, but this is not native crash/ANR reporting or
guaranteed crash-time persistence. Flutter's original error reporting is kept.
Diagnostic failures never block gameplay or change learning/recovery data.

## Current features

### Telugu Culture

Home > Telugu Culture is enabled by default in debug and release builds. It has
no separate bottom-navigation tab. To omit it from a build, pass
`--dart-define=ENABLE_TELUGU_CULTURE=false` to `flutter run` or `flutter build`.

The original, offline activity introduces seven weekdays, twelve named Telugu
lunar months and six traditional seasons. Three separate category cards lead
to one readable name at a time, with a direct name picker and Previous/Next.
The final Next becomes Categories; system Back returns to categories before
leaving the activity. Telugu names and Roman reading guides remain visible;
the shared Telugu/EN header switch changes explanatory text locally without changing settings,
game saves, rewards or Resume. No pronunciation audio or live date calculation
is provided. It reuses the app's selection background/card shell, colours and
fonts with an original colourful muggu Home illustration, shaded mango leaves,
marigolds and lamps, plus calendar illustrations inside the activity. Artwork
keeps its proportions on wide cards.
Culture and Writing reuse `ActivityLanguageSelector` for the gold selected-language
control, with a language menu for enlarged text (and crowded Writing toolbars).

Month/season pairs use traditional lunar-month grouping, not fixed Gregorian
dates or a local weather forecast. Adhika masam is mentioned rather than
claiming every year has exactly twelve months. Content order and pairings were
cross-checked against
[Telugu months and ruthuvulu](https://www.ssbhakthi.com/en/articles/telugu-months-and-ruthuvulu);
the prose and artwork are independently authored. Telugu language/education
review and native iOS review are still required before release. Festivals,
tithis, the sixty-year cycle, quizzes and progress tracking are outside this
first review.

### Writing practice

Home > Practice writing and the Writing navigation tab are enabled by default
in debug and release builds. To omit both entry points, pass
`--dart-define=ENABLE_AKSHARA_WRITING=false` to `flutter run` or `flutter build`.
The two feature flags are independent and do not change games, Resume or saved
progress.

Writing opens to separate Vowels, Consonants, Guninthalu and Marks categories.
Vowels use small sets; consonants use families. A set opens directly to a
horizontal letter strip above the writing pad. Swipe to browse and tap a
letter to practise it without leaving the pad.
In Guninthalu, a family opens directly to the writing pad. The first strip
switches consonants and the second shows the selected consonant's vowel forms,
with anusvara and visarga identified separately from vowel signs.
Previous/Next stay inside the selected set. Back returns to the set chooser;
the grid button returns directly to all categories.
The inventory includes labelled uncommon traditional vowels and ఱ. The traditional entry క్ష
is explicitly identified as a conjunct. Related marks ం and ః are separate from
vowels and shown with అ as a carrier, rather than counted as extra vowels.
The inventory and order live in `lib/features/writing/writing_letters.dart`;
the UI derives its groups and navigation from that data. Historical letters,
vattulu and further conjunct lessons are outside this review. Guninthalu references
compose complete consonant strings with Telugu signs, without splitting Telugu
text into UTF-16 code units. New references still require Telugu language review.

Writing uses the existing Home FeatureCard with original notebook/pencil
artwork and the app's blue gradient, and retains a white writing surface on a
warm cream background. The category chooser uses the existing blue,
purple, orange and teal colour family, not a separate global theme.
New screens and activities should start from the existing Telugu Padakeli
layout and reusable components, not an independent visual template. Writing
reuses the Home FeatureCard (with a compact chooser variant) and shares Classic
Padakeli's selection template and raised pastel card surfaces, with a gentler
cream/lavender backdrop. The letter strip uses colourful tiles and marks the
current letter in blue with a checkmark. The practice view scrolls vertically
on short screens or with larger accessibility text rather than shrinking the
writing pad.
Tracing guides are centered by their visible outlines. Each guide's longer
dimension fills 75% of the pad without stretching the letter or its vowel sign.
The blue Writing header has a Telugu/EN switch for Writing's interface,
instructions, help and tool labels; letters and Roman reading guides remain
visible in either mode. English is the initial interface language. The choice
survives Writing navigation and tab changes during this app session only,
without changing global settings or saved progress. Large-text layouts expose
the same choice through a language menu to preserve readable text and targets.
The switch sits beside the title in a compact, single-row header. Narrow
practice screens also use the menu so the title and drawing tools are not crowded.
It includes a square
finger/stylus page, four pencil colours, a whole-stroke eraser, Undo, undoable
Clear, a reference toggle and unscored side-by-side self-comparison. Drawings
survive letter and bottom-tab changes while the app remains open, but are
cleared on app restart or app progress reset. They are never persisted,
uploaded or added to game progress. Input is normalized independently of the
display size, and a canvas gesture cannot scroll the surrounding page.
Normal-height phones keep the controls and main action visible; tablets use
a larger page beside a toolbox. Short displays and enlarged text can scroll.

The pale letters are printed references rendered with the app's bundled Telugu
font, **not handwriting stroke paths**. There is no inferred stroke order,
direction coaching, pronunciation playback, correctness score or handwriting
recognition. Reviewed, independently authored handwriting centreline data must
be visually validated for అ before adding animated/directional teaching paths
or expanding that teaching curriculum. The references are not a reviewed
handwriting curriculum. Language/education review and native iOS review are still
required before release. No competitor artwork, layouts or source are included.

### Existing application

- Tirumala opening on every fresh launch; family Welcome appears once. Warm
  resume preserves the current screen. Existing illustration credits remain.
- Home prioritizes Classic, Kids and a real saved Resume action. Daily Puzzle
  and My Progress are compact secondary destinations, not placeholders.
  On taller phones, the main activity artwork uses spare vertical space rather
  than leaving a large empty area above navigation. Smaller screens, saved
  Resume content and enlarged text retain natural scrolling; switching themes
  preserves layout and in-progress answers.
- Classic has 50 local puzzles with 275 clues across all five difficulties:
  ten each of Beginner, Easy, Medium, Hard and Expert. New boards are appended;
  all previously available boards and saved identities are unchanged.
  Complete Telugu aksharas occupy cells; crossings, numbering, coverage and connectivity
  are checked before play. Across/Down clue selection, a letter palette, selected
  word editing, authored hints, one-cell reveals and confirmed reset remain.
  Selecting a clue or switching Across/Down prefers an unfilled/incorrect cell;
  typing skips already-correct crossings. Explicit cell taps still allow editing.
  Classic edits answers directly in the grid, without a duplicate answer-preview
  row. Compact spacing retains 48-dp targets; arrow-marked Across/Down chips use
  a strong selected state, and the letter palette repeats the current direction
  and clue number so it stays clear when the board is scrolled out of view.
  Expert Across sorts the unique letter choices in Telugu alphabetical order;
  elsewhere the palette uses a stable per-puzzle shuffle so letters never appear
  in answer order. Beginner and Easy show up to six large suggestions for the
  selected box (the answer, look-alike letters and other puzzle letters) with an
  "All letters" toggle. Letters whose boxes are all correct are greyed out and
  disabled until a box is cleared. The selected unsolved clue shows a gold 💡
  button that opens the hints sheet.
  Across uses muted blue and Down muted violet, matching each selected direction
  button to its active clue with white text and an arrow in both themes.
  Unselected direction buttons have a light tint; completed clues retain
  checkmarks and turn green when not selected.
  Play again restarts the current puzzle with an empty board, not the completed save;
  ordinary Resume and difficulty re-selection still restore saved answers.
  Completed words validate automatically, with checkmarks for correct words and
  wrong-cell feedback only once a word is filled. Finishing every answer correctly
  opens a success dialog with explicit Next puzzle/Next level, Play again, Home
  and Choose level actions; no timer advances the board. Saved completions reopen
  with these choices. Filled-cell percentage is not an accuracy claim.
  Completion choices use full-width blue Next, violet Play again and gold Choose
  level buttons, with a filled teal Home action and gold success badge.
  The dialog scrolls at enlarged text sizes. Restart confirmation keeps its
  warning visible with full-width Cancel and violet Restart controls.
  Daily completion uses the same padded success layout, with separate Telugu
  and English headings, a saved-date label, and a primary Next level action
  above Practice again and Home. Fresh completions in Classic, Daily, Riddles,
  children's activities and Original Practice share the Hanuman popup before
  their existing completion choices. Classic, Daily and Riddles level wins hold
  the శభాష్! popup for about 3 seconds so children can enjoy it; a tap skips
  it early. Per-answer cheers stay brief. Reduce Motion skips the popup, and reopening
  a saved completion does not replay it. Replay can celebrate again without
  duplicating rewards.
  Next level opens the board immediately after
  the completed puzzle (8/10 goes to 9/10), advancing difficulty after 10/10.
  It continues in Classic rather than resuming an unrelated board; previous
  Classic saves are checkpointed before switching. The final board has no
  Next level action. Daily stays one puzzle per date, and continuing or replaying
  never awards another daily star for that date.
  The filled muted-blue Review answers button opens a read-only list of all
  numbered Across/Down clues and their answers after Classic completion, including restored completed
  puzzles. Done or Back returns to completion choices without changing saved
  answers, hints or rewards; review never advances or restarts the puzzle.
  Review uses blue Across and violet Down section headers, tinted answer lists,
  correct-answer checkmarks, and a matching rounded Done button.
  Labeled gold Hint and violet Actions buttons replace ambiguous top-bar icons;
  Actions opens a scrollable sheet for Clear word and confirmed Restart.
  Clear letter and Backspace remain beside the palette with rich gold/violet
  icon buttons: an eraser for Clear letter and a left arrow for Backspace, not
  matching cross symbols. Long-press help explains selected-cell erasing versus
  Backspace's previous-cell behavior. Brief press feedback, equal normal-text
  targets and a large-text stacked layout remain; reduced motion disables the
  press animation. Editing behavior is unchanged.
  Classic adapts to each board's occupied rows and columns, with readable cells
  rather than shrinking letters to fit. Phones use spaced, vertically scrollable
  board/clue/input sections; wide windows place the board beside the controls.
  Enlarged text returns to the stacked layout. The letter palette has a separate
  direction label and spaced, rounded-square targets; all clues remain available.
- Home follows the approved Refined layout with separate, transparent artwork
  extracted from the approved concept: a perched welcome parrot, crossword and
  picture-card tiles, and a parrot with a question bubble for Riddles. Labels
  remain real, wrapping Flutter text. The rounded blue Resume action is shown
  only for saved play; violet Classic and orange Learn tiles have equal heights.
  White labels use darker gradient backing where needed for readable contrast.
  Daily Puzzle and My Progress sit side by side on pale, theme-aware surfaces;
  narrow screens and enlarged text stack the actions without clipping.
  Bilingual labels, native bottom navigation and saved progress are preserved.
  Native navigation uses blue selection and an underline without changing tab
  behavior. Artwork provenance is in assets/artwork/home/ATTRIBUTION.txt.
- Home also opens పొడుపు కథలు / Telugu Riddles, an offline collection with 100
  **original draft riddles awaiting Telugu review**, not a verified traditional
  collection. Each screen has four shuffled choices with balanced answer
  positions, an optional hint, retry feedback, and an explanation after success.
  Next is explicit; solved answers and used hints survive restart. Review lists
  only solved riddles and never changes progress. The pilot does not award stars.
  Riddle progress has its own saved section; Classic, Kids, and existing rewards
  are preserved. Edited content invalidates only that riddle's old solution.
  Completion replaces the finished question and disabled choices with a focused
  Hanuman result screen, while keeping the final answer's explanation available.
  Next level stays in the bottom action area, or Review answers after the final
  level. Review and Play again remain available without changing saved progress;
  reopened completions keep Hanuman visible without replaying the animation.
  Review uses
  numbered question/answer/explanation panels and keeps Done visible while
  scrolling; enlarged text wraps without hiding that exit action.
  The drafts form a sequential twenty-level adventure. The original nine levels
  remain: మొదటి మెరుపు / First
  spark (3), ఆలోచనల ఆట / Brainwave trail (3), పొడుపుల వీరుడు / Riddle hero
  (2), ప్రకృతి పలుకులు / Nature whispers (4), చిట్టి రహస్యాలు / Little mysteries
  (4), పొడుపుల విజేత / Riddle champion (4), తోటలో వింతలు / Garden discoveries
  (4), రోజుకో అద్భుతం / Everyday wonders (4), and ఆకాశ యాత్ర / Sky explorer (4).
  Eleven appended levels explore home, learning, cooking, wildlife, travel,
  celebrations, science, technology, language, reasoning and new horizons.
  The first nine new levels have six riddles each; the last two have seven each.
  All previous 32 riddles retain their IDs, signatures, order and level groups.
  Completed original levels stay complete, with Around the home unlocked after
  the previously complete nine-level journey. Older six-level saves still open
  Garden discoveries next.
  Completing a level unlocks the next, brings its encouraging milestone
  into view, and offers explicit Next level. Home opens the journey; Resume returns to the saved
  riddle, and Back returns to the journey. Unlocks derive from valid saved answers,
  so the original pilot's solved answers carry over without reset or new rewards.
  Level placement is excluded from content signatures; editing actual riddle
  content still invalidates its answer and rechecks access to later levels.
  Draft review status stays in the content metadata and documentation, without
  displaying a review-pending notice on player-facing screens.
  Completed levels also offer Play again: a fresh practice round with its own
  choices and hints. Replays never overwrite saved answers, the saved current
  riddle, unlocks or rewards. Review still shows the original solved answers;
  leaving the level or restarting the app ends the temporary practice round.
  The journey highlights the next available level and uses compact completed
  stops, with overall riddle and level totals. My Progress shows the same
  content-validated totals, the next unfinished level and a View journey action.
  Riddle totals do not change daily goals, first-attempt accuracy, streaks or stars,
  and temporary replays never increase these totals.
- Kids offers three freely selectable Telugu-first learning paths: చిన్నారులు,
  బాల మిత్రులు and పద వీరులు. Picture, letter, missing-akshara, word-builder and
  meaning games retain retries and explicit continuation. There are 179 question
  entries across 30 distinct activities. Fifteen appended rounds add picture
  discovery, letter recognition, practical word building, missing aksharas,
  school situations, science observations, contextual meanings, nature care,
  Telugu arts, digital choices and everyday reasoning. Suggested Early rounds
  stay at five questions; new Explorer rounds have six and Champion rounds seven.
  Longer Telugu phrases are supported in picture/context choices without
  weakening akshara validation for word builders or missing-letter games.
  Existing activities, signatures and completed rounds are unchanged.
  These counts include vocabulary reused across modes, not 179 unique words.
  Original practice retains its existing seven levels and 54 questions, with
  automatic question progression. The current level has a distinct numbered
  badge and difficulty heading, separate from question progress and score.
  Spacing and artwork expand when the viewport has room, keeping the question,
  hint, choices and Check answer together on standard portrait phones without
  shrinking Telugu text. Small windows and enlarged text can still scroll;
  answer targets remain at least 48 logical pixels.
  Checking an answer automatically reveals the full feedback panel, including
  retry and missing-answer prompts, and respects reduced-motion settings.
  Learn's Check answer stays disabled until a choice is selected or every
  word-builder tile is placed. Empty or partial answers are not marked wrong
  and do not count as submitted checks; reopening an older incomplete attempt
  clears its invalid retry feedback. Changing a Practice selection clears the
  previous feedback until the new selection is checked.
  Its completed level stays visible until Next level is tapped; this checkpoint
  survives reopening. Question/level changes return the scroll position to the top.
  Choice-based Kids games and original practice use balanced, shuffled answer
  positions, stable during retries and saved attempts. Authored content identities
  and previously earned progress/rewards are unchanged.
  Word-builder Undo and Reset use compact gold/violet icon buttons with bilingual labels
  and reduced-motion-aware press feedback. Large text stacks these controls;
  their existing editing and correct-answer locking behavior is unchanged.
  The Kids result is a short, playful “hop to the next stop” screen: one
  శభాష్! cheer, a gold star with the total, and a mini-trail where the parrot
  hops from the finished round to the next one. Next is a deep-blue trail-style
  button; Play again (మళ్లీ) and Back to trail (దారి) are round icon buttons.
  The full score and star summary is read by screen readers from the heading.
  Next, Replay and Return remain usable without waiting for the celebration.
  These suggested paths are not verified age assessments.
  All paths remain freely selectable: age suggestions are not ability restrictions
  and adult learners can choose any starting point.
- A correct answer exposes Next/Finish in a separate adaptive SafeArea footer.
  Correct/retry feedback automatically scrolls into view above that footer,
  respecting reduced motion. Oversized feedback starts at its heading and remains
  scrollable without shrinking text. Scrolling answers/explanations never sits
  underneath the footer. Completion resets
  scroll position and focuses and announces its heading. On the learning trail,
  the result shows the trail and Next on common phones without scrolling; on
  very small screens with English on, the round buttons may scroll into view.
- Shared Telugu text adds a font-relative word gap (0.1 em beyond the font's
  natural space), scaling with app/system text size without spreading aksharas
  or changing answer text. English helper spacing is unchanged.
- English Helper adds translations beneath Telugu. Navigation/action controls
  remain bilingual regardless of Helper. Normal, large and extra-large app fonts
  compose with independent system text scaling. Light/dark themes, keyboard
  controls, accessible labels and reduced motion are preserved.
- Brief press/correct/retry feedback and the original articulated Flutter
  Hanuman celebration are presentation only. Inputs are immediately usable;
  animation stops when covered, hidden or backgrounded. Restored results are
  static, with no stale reward flight or sound.
  New correct answers in Learn and Practice also pop a short, one-shot spray of
  stars above the feedback card. Stars do not cover the explanation or intercept
  touches, finish within 900 ms, and are disabled by reduced motion. Incorrect
  answers and restored results do not trigger them; scoring and rewards are unchanged.

## Saved data and recovery

`LearningProgress` owns versioned local state through the injectable
`LearningStore` interface. Production uses the existing `shared_preferences`
dependency; tests use an in-memory implementation. No dependency was added.

The `padakeli.learning.v1` record contains settings (font, theme, Helper, sound,
daily goal), Kids category/current attempts/solved IDs, original-practice state,
Classic and date-specific Daily boards, answer records, completions, rewards and
achievements. Classic restores puzzle/difficulty, cells, selected direction/clue/
cell, hints and completion. Its latest board remains the Home Resume target;
each difficulty also retains its own current board. Re-selecting a difficulty
does not restart it or discard another difficulty's unfinished answers. Existing
version-1 saves without these additional board entries still resume normally.
Writes debounce for 250ms, serialize snapshots in order, and flush when the app
becomes inactive/backgrounded.

Stable IDs plus exact content signatures prevent old answers from being applied
to changed content. Kids keeps unchanged solved questions and returns to the
first changed/unsolved question. A changed Classic board starts fresh while other
progress is retained. A changed original-practice pack restarts that attempt;
historical rewards/records remain. Reopening never grants another reward.

Missing saves start clean. Unreadable JSON is preserved at
`padakeli.learning.v1.recovery`, with a visible notice. If a version-1 record has
an unreadable top-level section, only that section starts empty; all other
readable sections, including board answers and reward identities, are retained.
The complete original record is copied before any repair. If a different
recovery copy already exists, writes are blocked: neither the earlier copy nor
the current damaged record is silently overwritten. Unreadable reward identities
(or a missing reward ledger despite saved completions) also block writes and new
star awards; readable progress remains available, but lost reward history is not
guessed or silently replaced. There is no automatic
in-app backup-restore tool; such a conflict needs recovery/support or an
explicitly confirmed reset, not a promise that restarting repairs corruption.
Unsupported older/newer versions and failed reads also block writes rather than
overwriting unknown data. Write failure keeps play responsive and exposes Retry
saving in Settings. Read failure asks for an app restart. Reset requires an
explicit confirmation, clears learning state/rewards/all difficulty and Daily
boards and removes stale screens, but preserves preferences and the separate
completed-Welcome flag.

This is device-local convenience storage, **not** encrypted storage, a cloud
backup or a guaranteed transactional database. Abrupt process termination before
a pending write completes can lose the most recent change. Uninstalling or
clearing application data removes progress.

## Kids learning trail

Learn opens on a parrot-guided trail. The illustrated age-path badges show
each path's name and age range, with a check on the current path. The large
Play or Resume button recommends the first round without a completion star in
the selected age path. Every round in that path is a tappable stop on one
scrollable trail. Completed stops show a star and can be replayed; kids can
also jump ahead without unlocking stops. Existing saves and star rules are
unchanged.

The translate button in any Kids round, and in Riddles, toggles English Helper
without leaving the question. English appears alongside Telugu, not in place of
it; with Helper off, Riddles labels and parrot nudges are Telugu-only. With it
on, Riddles also show an English translation of each riddle, hint, answer
choice and explanation (`assets/data/riddles_en.json`, keyed by riddle id and
kept outside save signatures).
Results show the collected star total; the star pops only on the first clear.
Replays show the same total without another reward.

## My Progress: metric definitions

The dashboard uses saved events, never sample numbers or online rankings.
Today’s goal has a dedicated summary with the actual correct-question count
even after the goal is exceeded. Resume appears beside the learning summary,
followed by responsive all-time statistics, first-check results, learning paths
and earned/unearned achievements. Metric definitions are available in the
expandable “How progress is counted” section; the device-local storage notice
remains visible. Large text stacks the statistics without truncating labels.
Activities, puzzles, stars and streaks have blue, mint, gold and warm-orange
KPI backgrounds; first-check results use lavender. Each palette adapts to dark
mode and retains text labels, so colour is never the only way to identify a metric.
Learning paths use distinct mint, blue and lavender surfaces with matching
progress bars and a tonal Explore action; their counts still require
content-valid saved completions, not inferred mastery.

| Metric | Definition |
|---|---|
| Daily goal | Configurable 1–10 distinct correctly answered Kids/practice question versions per local day; default 3 |
| Today | Distinct correct question versions and completed activity IDs that day; repeats do not multiply them |
| Completed activities | Distinct Kids or original-practice level IDs ever completed |
| Classic puzzles | Distinct Classic content IDs completed, including those played in Daily |
| Earned stars | One per activity ID, one per Classic puzzle ID, and one per Daily date; replay is not another star |
| First-check correctness | First-ever submitted check for each unchanged Kids/practice question; a later retry cannot repair its first result |
| Submitted checks | Actual nonempty submitted attempts, not taps, impressions or unique vocabulary |
| Eventually correct | Question versions with a correct check, separately from first-check correctness |
| Path completion | Currently saved, completed packs whose solved-question signatures still match current content |
| Current/best streak | Consecutive local calendar days with a correct answer or activity/crossword completion; today may be empty if yesterday continues the run |

Achievements are First activity, First crossword, 10 first-check correct
questions and 3 consecutive learning days. Each is stored once. No answered word
is labelled mastered. Empty states avoid estimated accuracy and division by zero.
Resume reopens the most recently saved activity/practice/Classic/Daily attempt;
Explore allows revisiting all freely available activities.

Calendar arithmetic uses the ordinal of local year/month/day, not elapsed
24-hour periods. A forward jump can break a streak; backward-clock future
records are retained but excluded until their date returns. There is no trusted
online clock: changing device date/time zone can change which local date applies,
but cannot award the same stored reward key twice.

## Honest offline Daily Puzzle

Daily reuses the Classic solver. For a new date it sorts bundled IDs and selects
`daysFrom2026Jan01 mod packLength`, then stores that date and ID. Reordering the
pack does not replace a saved choice; missing saved content shows a retryable load
error rather than silently switching puzzles. Each date has its own saved cells
and completion, and its completion reward is once per date.

The finite local pack repeats. The UI discloses its rotating size and labels dates
outside the first cycle **Practice repeat**; it does not promise unlimited unique
boards. At midnight or foreground resume, an open old board is labelled as a saved
past date. It remains playable; return Home to open today's board. Completing it
qualifies the actual day of learning, not an unplayed date.

## Content, artwork and pronunciation pilot

`assets/data/content_review.json` is the editable review inventory for every
Kids, original-practice, Classic and Riddle question. It includes stable ID,
category/difficulty, prompt, answer, distractors, explanation, English, picture/audio
references, exact recording script, status and reviewer notes. Repeated vocabulary
is grouped explicitly; shared practice is not new unique-word growth.

Regenerate after source edits:

```powershell
dart run tool\export_content_review.dart
```

Reviewer notes survive by ID. Approval status survives only if the exact content
is unchanged. Automated structural/akshara/answer checks are **not** Telugu
educator approval. All current entries remain `pending-human-review`; a fluent
Telugu educator must review natural wording, translations, plausible distractors,
regional inclusivity and difficulty. The inventory contains 608 question/clue
entries across all four modes, including intentionally shared vocabulary.

The user-approved original nine-object illustration sheet supplies consistently
padded PNG vocabulary assets; the standalone parrot replaces the mixed-scene
picture. Picture questions use the newer standalone `mango-v2.png` from the
layout refinement, documented in `assets/artwork/kids/mango-v2.md`. The sheet
mango and other objects remain prepared artwork, not extra exercises.
Images use `BoxFit.contain` and accurate text descriptions. No Telugu lettering
is baked into images. See `assets/artwork/kids/ATTRIBUTION.txt` and
`assets/artwork/README.md` for provenance, generation and distribution limits.
The existing Hanuman remains original Flutter vector art, not finished 3D art;
its style is not identical to the new storybook vocabulary set. Final human
art/cultural/rights review remains necessary.
The expanded picture rounds reuse existing cat, fish, elephant, pencil, book,
banana and lotus illustrations for naming, observing and use-based questions;
these are not newly supplied illustrations. No new themed illustrations for the
school, travel, science, technology or festival rounds have been supplied.
Those rounds use text or existing word/akshara controls rather than placeholder
art; dedicated illustrations remain optional follow-up work.

**No approved recordings have been supplied yet.** The pronunciation pilot now
uses the owner-approved `audioplayers` dependency for bundled WAV playback.
`assets/data/pronunciation_pack.json` lists five letters/syllables
(అ, ఆ, ఇ, క, చి) and six familiar words
(అరటి, ఆవు, ఇల్లు, కలం, చిలుక, మామిడి). All 11 entries are
`pending-recording`; they are not fabricated recordings or completed human review.
The existing full content inventory retains null audio references until assets
are actually approved.

An approved entry requires `status: "reviewed"`, `nativeSpeakerReviewed: true`,
`distributionPermission: true`, nonempty `license` terms and a matching bundled
WAV file. The loader rejects incomplete approval, invalid/duplicate metadata and
missing/malformed approved files with a visible Settings error. Settings'
Retry recordings button retries a failed load without restarting the app.
Approval metadata does not prove someone listened; an adult native speaker
must review every final clip. Recording instructions and activation steps are in
`assets/audio/pronunciation/RECORDING-GUIDE.txt`. Check and stage supplied files
with `dart run tool/pronunciation_recordings.dart validate --source <folder>`
(or `import --source <folder>`). It writes a validation report and an
Excel-ready UTF-8 checklist to `build/pronunciation_validation/`, checks WAV
format, duration, silence, clipping, filenames and duplicates, and copies only
technically valid files into empty pending slots. It never edits the manifest,
approves a clip or overwrites an existing file, so imported files stay hidden
until a person records review and permission in the manifest.

Listen/Replay appears only for available reviewed items: the displayed letter in
letter activities, and the complete word/answer **after a correct answer**.
Picture/missing-letter/builder answers are not spoken in advance. Pending clips
do not expose dead buttons. Playback is tap-only, never autoplay, and separate
from the reward-sound preference. Requests replace earlier playback, including
pending starts; leaving a question/route/tab, restarting, backgrounding and
disposing stop it. Returning/rebuilding does not replay it. Playback errors are
visible and retryable; listening does not modify scores, stars or saved progress.
No microphone, online TTS, cloud API or speech recognition is used.

Kids reward feedback uses four short original effects in
`assets/audio/effects/` (correct, retry, completion, reward). They are
deterministic sine-tone syntheses produced by
`dart run tool/generate_effect_sounds.dart`; no samples, recordings, melodies or
third-party sounds are used, and a test checks that the generator reproduces the
bundled bytes exactly. Sound stays **off by default**. The app verifies all four
WAVs off the UI path before it offers effects; a missing or corrupt file falls
back to silence with a reported error. One lazily created player is reused,
requests no Android audio focus, and never changes system volume. Repeats of the
same cue within 300 ms collapse into one, a completion/reward cue is not cut off
by a lower-priority cue, and pronunciation always wins: starting a Listen clip
stops any effect, and no effect starts while speech plays. Leaving a route or
tab, backgrounding and interruptions stop effects; resuming never replays them.
Playback failures never affect gameplay, scoring or saved progress. Settings
offers a four-cue preview while sound is on. Automated tests keep the silent
backend unless they inject one.

Pilot preparation was checked with clean Flutter analysis, all 481 tests,
Android debug/release builds and a web build. The 34 new tests include synthetic
WAV validation, real backend method-channel cancellation/error handling, retry,
answer concealment and visible audio/Next controls at 320/390px widths with
normal/extra-large app text, both themes, English Helper and reduced motion.
Synthetic fixtures and mocked native channels do not prove audible playback.

On the Android 16/API36 QA emulator, the debug update retained all nine existing
rewards. The installed release opened offline with no default network and showed
the honest pending-recordings status. No app crash, missing-plugin exception or
asset-load error appeared in those smoke-test logs. The QA emulator initially
showed a System UI ANR; lowering its rendering resolution and disabling Bluetooth
allowed the check to proceed. The original emulator and its data were untouched.
Real speech quality, installed-device playback/cancellation, iOS and physical
device audio remain unverified until reviewed recordings are available.

## Official reference comparison

Sources retrieved 2026-11-10. These are verified product/store descriptions, not
hands-on app/animation observations or independent proof of learning outcomes.
The final column is this project's interpretation, not a quoted source feature.

| Official source | Verified description | Application here |
|---|---|---|
| [Learn Telugu Language Offline](https://play.google.com/store/apps/details?id=com.eduven.ld.lang.telugu&hl=en-GB) | Image/audio/phonetic vocabulary, named categories, saved learning and revision games | Recognizable isolated pictures, descriptive Telugu paths and an editable recording manifest; no unapproved audio |
| [Shoonya Telugu](https://www.shoonyadigital.com/telugu) | Foundational game-based language learning and heritage/cultural context | Preserve Telugu identity and varied child-sized rounds; no curriculum-approval claim |
| [Ling Telugu](https://ling-app.com/learn-language/telugu/) | Native-audio, vocabulary and conversation lessons with game-based challenges | Short, varied activities with Telugu-first instructions; not copied exercises or promised native audio |
| [Google Read Along](https://readalong.google/) | Reading encouragement through stars/badges, offline-capable mobile use and Classroom progress insights | Modest once-earned encouragement and clearly defined local progress; no microphone, AI or teacher-service integration |
| [Telugu Words Game – PadaKeli](https://play.google.com/store/apps/details?id=tech.ttalks.TeluguWordsGame&hl=en) | Telugu word puzzles, multiple levels and simple controls | Calm controls and distinct difficulty; its listing did **not** verify clue-based crosswords or resumable play, so those are our own requirements |

No competitor illustrations, logos, wording, scores, purchase locks or wholesale
layouts were copied. Meowdoku was a personality reference only, not a feature,
dependency or surveyed animation source.

## Develop and validate

Use the existing Flutter/Dart installation and platform tooling:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub --no-web-resources-cdn
flutter build apk --debug --no-pub
flutter run -d emulator-5554
```

`test/kids_visibility_test.dart` checks actual rectangles/hit testing at 320/390
widths, 480/568 heights, normal/extra-large app text, both themes, reduced motion
on/off and English Helper on. It taps Next/Finish without scrolling, checks the
heading/whole character inside completion's viewport, scrolls explanations above
the footer, verifies heading focus and reaches Replay/Return. Existing suites
also cover extreme system text, gameplay, aksharas, accessibility and motion.
Saved-game tests recreate screens with reloaded storage, including Classic hints/
selection, original-practice score, Daily replay/rollover and reset confirmation.

For release-web preview, serve `build\web` locally; all resources stay local:

```powershell
python -m http.server 52642 --bind 127.0.0.1 --directory build\web
```

Windows cannot build/sign iOS or run VoiceOver. Android emulator results do not
replace real-device/TalkBack testing. The development application identifiers
and debug signing are not store-ready. Existing emulator native access-violation
crashes remain an environment limitation, not a proven permanent app fix.

## Code map

- `lib/core/learning_progress.dart`: versioned saved state, metrics and writes.
- `lib/services/learning_store.dart`: production/test storage implementations.
- `lib/core/kids_learning_controller.dart`: signature-aware Kids attempts/rewards.
- `lib/services/daily_puzzle_service.dart`: deterministic, saved Daily choice.
- `lib/screens/`: Home, Classic/Daily, Kids, Progress and Settings.
- `lib/widgets/`: grid, footer, Telugu text, motion and character.
- `assets/data/`: offline puzzles and editable review inventory.
- `assets/artwork/`: original illustrations and required attribution.
- `assets/fonts/`: locally bundled Noto Sans Telugu (SIL OFL) and Roboto (Apache 2).
- `tool/`: content-review export, image preparation and existing icon tooling.
