enum CultureTopic {
  weekdays(
    'వారాలు',
    'Weekdays',
    'ఏడు రోజుల పేర్లు',
    'Names for the seven days',
  ),
  months(
    'మాసాలు',
    'Telugu months',
    'చైత్రం నుంచి ఫాల్గుణం వరకు',
    'From Chaitra to Phalguna',
  ),
  seasons(
    'ఋతువులు',
    'Seasons',
    'మన ఆరు ఋతువులు',
    'Discover the six traditional seasons',
  );

  const CultureTopic(this.telugu, this.english, this.hintTe, this.hintEn);

  final String telugu;
  final String english;
  final String hintTe;
  final String hintEn;

  List<CultureEntry> get entries => switch (this) {
    weekdays => cultureWeekdays,
    months => cultureMonths,
    seasons => cultureSeasons,
  };
}

class CultureEntry {
  const CultureEntry(this.telugu, this.reading, this.meaning);

  final String telugu;
  final String reading;
  final String meaning;
}

const cultureWeekdays = [
  CultureEntry('ఆదివారం', 'Aadivaaram', 'Sunday'),
  CultureEntry('సోమవారం', 'Somavaaram', 'Monday'),
  CultureEntry('మంగళవారం', 'Mangalavaaram', 'Tuesday'),
  CultureEntry('బుధవారం', 'Budhavaaram', 'Wednesday'),
  CultureEntry('గురువారం', 'Guruvaaram', 'Thursday'),
  CultureEntry('శుక్రవారం', 'Shukravaaram', 'Friday'),
  CultureEntry('శనివారం', 'Shanivaaram', 'Saturday'),
];

const cultureMonths = [
  CultureEntry('చైత్రం', 'Chaitram', 'Chaitra'),
  CultureEntry('వైశాఖం', 'Vaishaakham', 'Vaishakha'),
  CultureEntry('జ్యేష్ఠం', 'Jyeshtham', 'Jyeshtha'),
  CultureEntry('ఆషాఢం', 'Aashaadham', 'Ashadha'),
  CultureEntry('శ్రావణం', 'Shraavanam', 'Shravana'),
  CultureEntry('భాద్రపదం', 'Bhaadrapadam', 'Bhadrapada'),
  CultureEntry('ఆశ్వయుజం', 'Aashwayujam', 'Ashwayuja'),
  CultureEntry('కార్తీకం', 'Kaarteekam', 'Kartika'),
  CultureEntry('మార్గశిరం', 'Maargashiram', 'Margashira'),
  CultureEntry('పుష్యం', 'Pushyam', 'Pushya'),
  CultureEntry('మాఘం', 'Maagham', 'Magha'),
  CultureEntry('ఫాల్గుణం', 'Phaalgunam', 'Phalguna'),
];

const cultureSeasons = [
  CultureEntry('వసంత ఋతువు', 'Vasanta rutuvu', 'Spring'),
  CultureEntry('గ్రీష్మ ఋతువు', 'Greeshma rutuvu', 'Summer'),
  CultureEntry('వర్ష ఋతువు', 'Varsha rutuvu', 'Rainy season'),
  CultureEntry('శరదృతువు', 'Sharad rutuvu', 'Autumn'),
  CultureEntry('హేమంత ఋతువు', 'Hemanta rutuvu', 'Early winter'),
  CultureEntry('శిశిర ఋతువు', 'Shishira rutuvu', 'Late winter'),
];
