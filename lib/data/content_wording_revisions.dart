// Earlier wording of bundled content that was corrected without changing what
// the learner must answer. Saved progress recorded against the earlier wording
// stays valid, so a language correction never undoes completed or in-progress
// work. The next save records the current wording's signature.
//
// Only presentation text belongs here. Changing an answer, choice, tile, grid
// cell, level or identifier must still invalidate saved progress.

class RiddleWording {
  const RiddleWording({this.question, this.hint});

  final String? question;
  final String? hint;
}

class ClueWording {
  const ClueWording({this.clue, this.hint});

  final String? clue;
  final String? hint;
}

class KidsQuestionWording {
  const KidsQuestionWording({this.prompt, this.englishExplanation});

  final String? prompt;
  final String? englishExplanation;
}

const riddleWordingRevisions = <String, RiddleWording>{
  'draft-footprints': RiddleWording(
    question:
        'నడిచే వ్యక్తిని కాదు; అయినా ఎవరో నడిచిన దారిని చూపిస్తాను. '
        'ఇసుకలో వరుసగా కనిపిస్తాను; అల వస్తే చెరిగిపోతాను. నేనెవరు?',
  ),
  'draft-school-globe': RiddleWording(
    question:
        'చిన్న బంతిలా తిరుగుతాను. నా మీద సముద్రాలు, ఖండాలు కనిపిస్తాయి. '
        'భూమిని చేతికి అందే నమూనాగా చూపేది ఎవరు?',
  ),
  'draft-kitchen-rollingpin': RiddleWording(
    question:
        'చిన్న పిండి ముద్దను నా కింద ముందుకు వెనక్కు నడిపితే పలుచని '
        'చపాతీగా మారుతుంది. నేనెవరు?',
  ),
  'draft-wildlife-frog': RiddleWording(hint: 'నా పిల్లను కప్పపిల్ల అంటారు.'),
  'draft-language-script': RiddleWording(
    question:
        'వినిపించే భాషను కనిపించే గుర్తులుగా రాస్తాను. '
        'తెలుగు అక్షరాల వ్యవస్థను ఏమంటారు?',
  ),
  'draft-reasoning-sequence': RiddleWording(hint: 'ఎనిమిదికి రెండు కలపండి.'),
  'draft-horizons-compost': RiddleWording(
    question:
        'ఎండిన ఆకులు, అనుకూల వంటింటి సేంద్రియ అవశేషాలు క్రమంగా కుళ్లి '
        'నేలకు పోషణనిచ్చే పదార్థంగా మారాయి. అది ఏమిటి?',
  ),
};

// Keyed by puzzle id, then by '<across|down>:<clue number>'.
const puzzleClueWordingRevisions = <int, Map<String, ClueWording>>{
  5: {'down:1': ClueWording(hint: 'తాళం చెవితో తెరిచేది')},
  7: {'down:2': ClueWording(hint: 'కవి రాసేది')},
  10: {
    'down:3': ClueWording(
      clue: 'వంటలో రంగు కోసం వాడే పసుపు రంగు పొడి',
      hint: 'పసుపు కొమ్ము నుంచి తయారవుతుంది',
    ),
  },
  15: {'down:1': ClueWording(clue: 'కవితలు రాసే వ్యక్తి')},
  17: {'down:7': ClueWording(hint: 'మర్యాదగా ఆహ్వానించి సత్కరించే వ్యక్తి')},
  23: {'across:1': ClueWording(clue: 'కూరగాయలతో వండే వంటకం')},
  33: {'down:1': ClueWording(hint: 'ప్రయాణం మొదటిదానితో మొదలవుతుంది.')},
  35: {
    'across:1': ClueWording(
      clue: 'తేనెటీగలు పూల నుంచి సేకరించి తయారుచేసే తీపి పదార్థం',
      hint: 'తేనెపట్టులో నిల్వ ఉంటుంది.',
    ),
    'across:3': ClueWording(hint: 'మలి ప్రయత్నం అని అంటారు.'),
  },
  41: {'across:5': ClueWording(hint: 'దీని రసంతో నిమ్మరసం చేస్తారు.')},
  42: {'across:3': ClueWording(hint: 'నవ్వు ముందు చేరితే చిరునవ్వు.')},
  44: {
    'across:1': ClueWording(hint: 'పూలది సువాసన.'),
    'down:1': ClueWording(hint: 'సోమవారం నుంచి ఆదివారం వరకు.'),
  },
  48: {'down:1': ClueWording(hint: 'తుది నిర్ణయం అని అంటారు.')},
};

const kidsQuestionWordingRevisions = <String, KidsQuestionWording>{
  'build-3-jackal': KidsQuestionWording(
    prompt: 'అడవిలో ఉండే నక్క పేరు నిర్మించండి',
  ),
  'meaning-water': KidsQuestionWording(
    englishExplanation: 'water and water have similar meanings.',
  ),
  'meaning-earth': KidsQuestionWording(
    englishExplanation: 'earth and earth have similar meanings.',
  ),
  'meaning-friend': KidsQuestionWording(
    englishExplanation: 'friend and friend have similar meanings.',
  ),
  'situations-school-5': KidsQuestionWording(
    prompt: 'గ్రంథాలయం పుస్తకం చదివేశారు. తర్వాత ఏం చేయాలి?',
  ),
  'digital-choices-5': KidsQuestionWording(
    prompt:
        'దీర్ఘకాలం తెర చూస్తున్నారు. కళ్లకు విరామం ఇవ్వడానికి ఏది '
        'ఉపయోగపడుతుంది?',
  ),
  // Phase 3C: English helper sentences now start with a capital letter.
  'meaning-truth': KidsQuestionWording(
    englishExplanation: 'truth and truthfulness have similar meanings.',
  ),
  'meaning-anger': KidsQuestionWording(
    englishExplanation: 'anger and rage have similar meanings.',
  ),
  'meaning-forest': KidsQuestionWording(
    englishExplanation: 'woodland and forest have similar meanings.',
  ),
  'meaning-big': KidsQuestionWording(
    englishExplanation: 'big is the opposite of small.',
  ),
  'meaning-cold': KidsQuestionWording(
    englishExplanation: 'cold is the opposite of heat.',
  ),
  'meaning-night': KidsQuestionWording(
    englishExplanation: 'night is the opposite of day.',
  ),
  'meaning-bad': KidsQuestionWording(
    englishExplanation: 'bad is the opposite of good.',
  ),
  'meaning-old': KidsQuestionWording(
    englishExplanation: 'old is the opposite of new.',
  ),
  'meaning-far': KidsQuestionWording(
    englishExplanation: 'far is the opposite of near.',
  ),
  'meaning-below': KidsQuestionWording(
    englishExplanation: 'below is the opposite of above.',
  ),
  'meaning-outside': KidsQuestionWording(
    englishExplanation: 'outside is the opposite of inside.',
  ),
  'meaning-defeat': KidsQuestionWording(
    englishExplanation: 'defeat is the opposite of victory.',
  ),
  'meaning-less': KidsQuestionWording(
    englishExplanation: 'less is the opposite of more.',
  ),
  'meaning-end': KidsQuestionWording(
    englishExplanation: 'end is the opposite of beginning.',
  ),
};

// An instruction shared by many questions, keyed by its current wording and
// listing every earlier wording, oldest first. It applies only to questions
// that currently use that exact instruction.
const kidsSharedPromptRevisions = <String, List<String>>{
  'ఖాళీలో సరిపోయే అక్షరాన్ని ఎంచుకోండి': ['తప్పిన అక్షరాన్ని ఎంచుకోండి'],
  'ఖాళీలో సరిపోయే అక్షరాన్ని ఎంచుకోండి.': ['తప్పిన అక్షరాన్ని ఎంచుకోండి.'],
};

// Practice questions are identified by their unique missing-letter prompt.
const practiceHintRevisions = <String, String>{
  'వి_నం': 'అధ్యయనం ద్వారా పొందే జ్ఞానం',
  'పరి_భ్రత': 'మనల్ని, మన పరిసరాలను శుభ్రంగా ఉంచడం',
  'సమా_త్వం': 'అందరికీ సమానమైన గౌరవం, హక్కులు ఉండడం',
  'సాంకే_కం': 'సాంకేతిక పరిజ్ఞానానికి సంబంధించినది',
};
