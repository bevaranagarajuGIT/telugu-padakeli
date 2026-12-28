enum WritingLetterGroup {
  vowels('అచ్చులు', 'Vowels'),
  consonants('హల్లులు', 'Consonants'),
  guninthalu('గుణింతాలు', 'Guninthalu'),
  marks('గుర్తులు', 'Marks');

  const WritingLetterGroup(this.telugu, this.english);

  final String telugu;
  final String english;
}

class WritingLetter {
  const WritingLetter(
    this.id,
    this.text,
    this.guide,
    this.group, {
    this.note,
    this.teluguNote,
  }) : assert((note == null) == (teluguNote == null));

  final String id;
  final String text;
  final String guide;
  final WritingLetterGroup group;
  final String? note;
  final String? teluguNote;
}

const _vowel = WritingLetterGroup.vowels;
const _consonant = WritingLetterGroup.consonants;
const _mark = WritingLetterGroup.marks;
const _uncommonVowel = 'Traditional vowel; uncommon in everyday Telugu.';
const _uncommonVowelTelugu =
    'సాంప్రదాయ అచ్చు; రోజువారీ తెలుగులో అరుదుగా వాడతారు.';

// Printed references, not reviewed handwriting strokes or a pronunciation pack.
const writingLetters = [
  WritingLetter('vowel-a', 'అ', 'a', _vowel),
  WritingLetter('vowel-aa', 'ఆ', 'aa', _vowel),
  WritingLetter('vowel-i', 'ఇ', 'i', _vowel),
  WritingLetter('vowel-ii', 'ఈ', 'ee', _vowel),
  WritingLetter('vowel-u', 'ఉ', 'u', _vowel),
  WritingLetter('vowel-uu', 'ఊ', 'oo', _vowel),
  WritingLetter('vowel-r', 'ఋ', 'ṛ', _vowel),
  WritingLetter(
    'vowel-rr',
    'ౠ',
    'ṝ',
    _vowel,
    note: _uncommonVowel,
    teluguNote: _uncommonVowelTelugu,
  ),
  WritingLetter(
    'vowel-l',
    'ఌ',
    'ḷ',
    _vowel,
    note: _uncommonVowel,
    teluguNote: _uncommonVowelTelugu,
  ),
  WritingLetter(
    'vowel-ll',
    'ౡ',
    'ḹ',
    _vowel,
    note: _uncommonVowel,
    teluguNote: _uncommonVowelTelugu,
  ),
  WritingLetter('vowel-e', 'ఎ', 'e', _vowel),
  WritingLetter('vowel-ee', 'ఏ', 'ē', _vowel),
  WritingLetter('vowel-ai', 'ఐ', 'ai', _vowel),
  WritingLetter('vowel-o', 'ఒ', 'o', _vowel),
  WritingLetter('vowel-oo', 'ఓ', 'ō', _vowel),
  WritingLetter('vowel-au', 'ఔ', 'au', _vowel),
  WritingLetter('consonant-ka', 'క', 'ka', _consonant),
  WritingLetter('consonant-kha', 'ఖ', 'kha', _consonant),
  WritingLetter('consonant-ga', 'గ', 'ga', _consonant),
  WritingLetter('consonant-gha', 'ఘ', 'gha', _consonant),
  WritingLetter('consonant-nga', 'ఙ', 'ṅa', _consonant),
  WritingLetter('consonant-cha', 'చ', 'cha', _consonant),
  WritingLetter('consonant-chha', 'ఛ', 'chha', _consonant),
  WritingLetter('consonant-ja', 'జ', 'ja', _consonant),
  WritingLetter('consonant-jha', 'ఝ', 'jha', _consonant),
  WritingLetter('consonant-nya', 'ఞ', 'ña', _consonant),
  WritingLetter('consonant-tta', 'ట', 'ṭa', _consonant),
  WritingLetter('consonant-ttha', 'ఠ', 'ṭha', _consonant),
  WritingLetter('consonant-dda', 'డ', 'ḍa', _consonant),
  WritingLetter('consonant-ddha', 'ఢ', 'ḍha', _consonant),
  WritingLetter('consonant-nna', 'ణ', 'ṇa', _consonant),
  WritingLetter('consonant-ta', 'త', 'ta', _consonant),
  WritingLetter('consonant-tha', 'థ', 'tha', _consonant),
  WritingLetter('consonant-da', 'ద', 'da', _consonant),
  WritingLetter('consonant-dha', 'ధ', 'dha', _consonant),
  WritingLetter('consonant-na', 'న', 'na', _consonant),
  WritingLetter('consonant-pa', 'ప', 'pa', _consonant),
  WritingLetter('consonant-pha', 'ఫ', 'pha', _consonant),
  WritingLetter('consonant-ba', 'బ', 'ba', _consonant),
  WritingLetter('consonant-bha', 'భ', 'bha', _consonant),
  WritingLetter('consonant-ma', 'మ', 'ma', _consonant),
  WritingLetter('consonant-ya', 'య', 'ya', _consonant),
  WritingLetter('consonant-ra', 'ర', 'ra', _consonant),
  WritingLetter('consonant-la', 'ల', 'la', _consonant),
  WritingLetter('consonant-va', 'వ', 'va', _consonant),
  WritingLetter('consonant-sha', 'శ', 'śa', _consonant),
  WritingLetter('consonant-ssha', 'ష', 'ṣa', _consonant),
  WritingLetter('consonant-sa', 'స', 'sa', _consonant),
  WritingLetter('consonant-ha', 'హ', 'ha', _consonant),
  WritingLetter('consonant-lla', 'ళ', 'ḷa', _consonant),
  WritingLetter(
    'consonant-ksha',
    'క్ష',
    'kṣa',
    _consonant,
    note: 'A traditional alphabet entry combining క్ + ష.',
    teluguNote: 'క్ + ష కలయికతో ఏర్పడిన సాంప్రదాయ అక్షరం.',
  ),
  WritingLetter(
    'consonant-rra',
    'ఱ',
    'ṟa',
    _consonant,
    note: 'Traditional letter; uncommon in everyday Telugu.',
    teluguNote: 'సాంప్రదాయ అక్షరం; రోజువారీ తెలుగులో అరుదుగా వాడతారు.',
  ),
  WritingLetter(
    'mark-anusvara',
    'అం',
    'aṃ',
    _mark,
    note: 'The mark ం is shown with అ for practice; it is not another vowel.',
    teluguNote: 'సాధన కోసం ం గుర్తును ‘అ’తో చూపిస్తున్నాం; ఇది అదనపు అచ్చు కాదు.',
  ),
  WritingLetter(
    'mark-visarga',
    'అః',
    'aḥ',
    _mark,
    note: 'The mark ః is shown with అ for practice; it is not another vowel.',
    teluguNote: 'సాధన కోసం ః గుర్తును ‘అ’తో చూపిస్తున్నాం; ఇది అదనపు అచ్చు కాదు.',
  ),
];

class WritingCollection {
  const WritingCollection({
    required this.id,
    required this.title,
    required this.english,
    required this.group,
    this.letters = const [],
    this.children = const [],
  });

  final String id;
  final String title;
  final String english;
  final WritingLetterGroup group;
  final List<WritingLetter> letters;
  final List<WritingCollection> children;

  Iterable<WritingLetter> get allLetters sync* {
    yield* letters;
    for (final child in children) {
      yield* child.allLetters;
    }
  }
}

const _consonantFamilies = [
  (
    id: 'ka',
    title: 'క వర్గం',
    english: 'Ka group',
    ids: ['ka', 'kha', 'ga', 'gha', 'nga'],
  ),
  (
    id: 'cha',
    title: 'చ వర్గం',
    english: 'Cha group',
    ids: ['cha', 'chha', 'ja', 'jha', 'nya'],
  ),
  (
    id: 'tta',
    title: 'ట వర్గం',
    english: 'Ṭa group',
    ids: ['tta', 'ttha', 'dda', 'ddha', 'nna'],
  ),
  (
    id: 'ta',
    title: 'త వర్గం',
    english: 'Ta group',
    ids: ['ta', 'tha', 'da', 'dha', 'na'],
  ),
  (
    id: 'pa',
    title: 'ప వర్గం',
    english: 'Pa group',
    ids: ['pa', 'pha', 'ba', 'bha', 'ma'],
  ),
  (
    id: 'ya',
    title: 'య ర ల వ',
    english: 'Ya, Ra, La, Va',
    ids: ['ya', 'ra', 'la', 'va'],
  ),
  (
    id: 'sha',
    title: 'శ నుంచి ఱ',
    english: 'Sha and remaining letters',
    ids: ['sha', 'ssha', 'sa', 'ha', 'lla', 'ksha', 'rra'],
  ),
];

List<WritingLetter> _references(Iterable<String> ids) => List.unmodifiable([
  for (final id in ids) writingLetters.singleWhere((letter) => letter.id == id),
]);

const _vowelForms = [
  (id: 'a', sign: '', guide: 'a'),
  (id: 'aa', sign: 'ా', guide: 'aa'),
  (id: 'i', sign: 'ి', guide: 'i'),
  (id: 'ii', sign: 'ీ', guide: 'ee'),
  (id: 'u', sign: 'ు', guide: 'u'),
  (id: 'uu', sign: 'ూ', guide: 'oo'),
  (id: 'r', sign: 'ృ', guide: 'ṛ'),
  (id: 'rr', sign: 'ౄ', guide: 'ṝ'),
  (id: 'e', sign: 'ె', guide: 'e'),
  (id: 'ee', sign: 'ే', guide: 'ē'),
  (id: 'ai', sign: 'ై', guide: 'ai'),
  (id: 'o', sign: 'ొ', guide: 'o'),
  (id: 'oo', sign: 'ో', guide: 'ō'),
  (id: 'au', sign: 'ౌ', guide: 'au'),
  (id: 'anusvara', sign: 'ం', guide: 'aṃ'),
  (id: 'visarga', sign: 'ః', guide: 'aḥ'),
];

List<WritingLetter> _guninthalu(WritingLetter base) {
  assert(base.guide.endsWith('a'));
  final stem = base.guide.substring(0, base.guide.length - 1);
  return List.unmodifiable([
    for (final form in _vowelForms)
      WritingLetter(
        'guninthalu-${base.id}-${form.id}',
        '${base.text}${form.sign}',
        '$stem${form.guide}',
        WritingLetterGroup.guninthalu,
        note: switch (form.id) {
          'rr' => 'Traditional vowel sign; uncommon in everyday Telugu.',
          'anusvara' => 'Ends in anusvara (ం), not a vowel sign.',
          'visarga' => 'Ends in visarga (ః), not a vowel sign.',
          _ => base.note,
        },
        teluguNote: switch (form.id) {
          'rr' =>
            'సాంప్రదాయ గుణింతపు గుర్తు; రోజువారీ తెలుగులో అరుదుగా వాడతారు.',
          'anusvara' => 'చివర ఉన్నది అనుస్వారం (ం); గుణింతపు గుర్తు కాదు.',
          'visarga' => 'చివర ఉన్నది విసర్గ (ః); గుణింతపు గుర్తు కాదు.',
          _ => base.teluguNote,
        },
      ),
  ]);
}

final writingCollections = List<WritingCollection>.unmodifiable([
  WritingCollection(
    id: 'vowels',
    title: 'అచ్చులు',
    english: 'Vowels',
    group: _vowel,
    children: [
      WritingCollection(
        id: 'vowels-first',
        title: 'అ ఆ ఇ ఈ ఉ ఊ',
        english: 'Start with అ to ఊ',
        group: _vowel,
        letters: _references([
          'vowel-a',
          'vowel-aa',
          'vowel-i',
          'vowel-ii',
          'vowel-u',
          'vowel-uu',
        ]),
      ),
      WritingCollection(
        id: 'vowels-next',
        title: 'ఎ ఏ ఐ ఒ ఓ ఔ',
        english: 'Continue with ఎ to ఔ',
        group: _vowel,
        letters: _references([
          'vowel-e',
          'vowel-ee',
          'vowel-ai',
          'vowel-o',
          'vowel-oo',
          'vowel-au',
        ]),
      ),
      WritingCollection(
        id: 'vowels-vocalic',
        title: 'ఋ ౠ ఌ ౡ',
        english: 'Vocalic vowels',
        group: _vowel,
        letters: _references(['vowel-r', 'vowel-rr', 'vowel-l', 'vowel-ll']),
      ),
    ],
  ),
  WritingCollection(
    id: 'consonants',
    title: 'హల్లులు',
    english: 'Consonants',
    group: _consonant,
    children: [
      for (final family in _consonantFamilies)
        WritingCollection(
          id: 'consonants-${family.id}',
          title: family.title,
          english: family.english,
          group: _consonant,
          letters: _references([for (final id in family.ids) 'consonant-$id']),
        ),
    ],
  ),
  WritingCollection(
    id: 'guninthalu',
    title: 'గుణింతాలు',
    english: 'Guninthalu',
    group: WritingLetterGroup.guninthalu,
    children: [
      for (final family in _consonantFamilies)
        WritingCollection(
          id: 'guninthalu-${family.id}',
          title: family.title,
          english: family.english,
          group: WritingLetterGroup.guninthalu,
          children: [
            for (final base in _references([
              for (final id in family.ids) 'consonant-$id',
            ]))
              WritingCollection(
                id: 'guninthalu-${base.id}',
                title: '${base.text} గుణింతాలు',
                english: '${base.guide} vowel forms',
                group: WritingLetterGroup.guninthalu,
                letters: _guninthalu(base),
              ),
          ],
        ),
    ],
  ),
  WritingCollection(
    id: 'marks',
    title: 'గుర్తులు',
    english: 'Marks',
    group: _mark,
    letters: _references(['mark-anusvara', 'mark-visarga']),
  ),
]);

List<WritingCollection> writingCollectionPath(String id) {
  List<WritingCollection>? search(List<WritingCollection> collections) {
    for (final collection in collections) {
      if (collection.id == id) return [collection];
      final nested = search(collection.children);
      if (nested != null) return [collection, ...nested];
    }
    return null;
  }

  final path = search(writingCollections);
  if (path == null) throw ArgumentError.value(id, 'id', 'Unknown writing set');
  return path;
}
