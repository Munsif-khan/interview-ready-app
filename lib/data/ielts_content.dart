/// Original IELTS-style practice material written for this app.
/// (It is practice material, not real past papers.)

enum QKind { mcq, tfng, text }

class IeltsQuestion {
  final String text;
  final QKind kind;

  /// Accepted answers. For mcq: the text of the correct option.
  /// For tfng: 'True', 'False' or 'Not Given'. For text: every accepted spelling.
  final List<String> answers;
  final List<String> options;
  final String explain;

  const IeltsQuestion(
    this.text,
    this.kind,
    this.answers, {
    this.options = const [],
    this.explain = '',
  });

  List<String> get choices =>
      kind == QKind.tfng ? const ['True', 'False', 'Not Given'] : options;
}

/// One Listening or Reading test (a script or passage plus questions).
class IeltsQuizTest {
  final String id;
  final String skill; // listening | reading
  final String track; // both | academic | general
  final String title;
  final String subtitle;
  final String body; // reading passage OR listening script
  final int minutes;
  final List<IeltsQuestion> questions;

  const IeltsQuizTest({
    required this.id,
    required this.skill,
    required this.track,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.minutes,
    required this.questions,
  });
}

class WritingTask {
  final String id;
  final int part; // 1 or 2
  final String track; // both | academic | general
  final String title;
  final String prompt;
  final String data; // table / figures shown with an Academic Task 1
  final int minWords;
  final int minutes;
  final bool isLetter;
  final List<String> tips;

  const WritingTask({
    required this.id,
    required this.part,
    required this.track,
    required this.title,
    required this.prompt,
    this.data = '',
    required this.minWords,
    required this.minutes,
    this.isLetter = false,
    this.tips = const [],
  });
}

class SpeakingSet {
  final String id;
  final int part; // 1, 2 or 3
  final String topic;
  final List<String> questions; // part 1 and 3
  final String cue; // part 2 cue card title
  final List<String> bullets; // part 2 cue card points

  const SpeakingSet({
    required this.id,
    required this.part,
    required this.topic,
    this.questions = const [],
    this.cue = '',
    this.bullets = const [],
  });
}

class IeltsContent {
  IeltsContent._();

  // ---------------------------------------------------------------- Listening
  static const List<IeltsQuizTest> listening = [
    IeltsQuizTest(
      id: 'L1',
      skill: 'listening',
      track: 'both',
      title: 'Community Library Tour',
      subtitle: 'Form and note completion, multiple choice',
      minutes: 10,
      body:
          'Good morning, everyone, and welcome to Riverside Community Library. My name is Helen and I will show you around today. '
          'The library opens at nine o\'clock on weekdays and closes at seven in the evening, except on Thursdays, when we stay open until nine. '
          'On Saturdays we open from ten until four, and we are closed on Sundays. '
          'To join, you need two things: proof of your address and a passport-size photograph. '
          'Membership is free for residents, but visitors from outside the city pay twelve pounds a year. '
          'Members can borrow up to eight books at a time for three weeks. If you want to keep a book longer, you can renew it online or by phone, but only twice. '
          'The quiet study room is on the second floor, and the computer room is next to the cafe on the ground floor. '
          'Please remember that mobile phones must be switched to silent. '
          'Finally, every Tuesday at six o\'clock we hold a free reading club for adults, and the children\'s story hour is on Saturday mornings at eleven.',
      questions: [
        IeltsQuestion('The library stays open until 9 p.m. on ______.', QKind.text,
            ['thursday', 'thursdays']),
        IeltsQuestion('The library is closed on ______.', QKind.text, ['sunday', 'sundays']),
        IeltsQuestion('What must new members bring?', QKind.mcq,
            ['Proof of address and a photograph'],
            options: [
              'Proof of address and a photograph',
              'A passport and a fee',
              'A student card and a photograph',
              'A letter from an employer',
            ]),
        IeltsQuestion('Yearly fee for visitors from outside the city (£): ______', QKind.text,
            ['12', 'twelve', '£12']),
        IeltsQuestion('Members can borrow ______ books at a time.', QKind.text, ['8', 'eight']),
        IeltsQuestion('How many times can a book be renewed?', QKind.mcq, ['Twice'],
            options: ['Once', 'Twice', 'Three times', 'As often as you like']),
        IeltsQuestion('The computer room is next to the ______.', QKind.text, ['cafe', 'café']),
        IeltsQuestion('The adults\' reading club meets every ______ at six o\'clock.',
            QKind.text, ['tuesday', 'tuesdays']),
      ],
    ),
    IeltsQuizTest(
      id: 'L2',
      skill: 'listening',
      track: 'both',
      title: 'Booking a Weekend Course',
      subtitle: 'Numbers, dates and multiple choice',
      minutes: 10,
      body:
          'Thank you for calling Greenfield College. You asked about the weekend photography course. '
          'The course starts on the fourteenth of March and lasts for four weekends. '
          'Classes run on Saturdays from ten in the morning until one in the afternoon. '
          'The total fee is one hundred and eighty pounds, and this includes all materials. '
          'Students must bring their own camera, but any type is fine, even a mobile phone. '
          'The first two classes are held in Room Twelve, and after that the group moves to the Arts Building for the practical sessions. '
          'There is a ten per cent discount for students and for people over sixty-five, but you must show a valid card on the first day. '
          'To book a place, you can fill in the form on our website or come to the main office, which is open from eight until five. '
          'Please note that the maximum number in each group is fifteen, and the last day to book is the first of March. '
          'If you cancel more than a week before the start, you will receive a full refund.',
      questions: [
        IeltsQuestion('The course starts on the ______ of March.', QKind.text,
            ['14', '14th', 'fourteenth', 'fourteen']),
        IeltsQuestion('The course lasts for ______ weekends.', QKind.text, ['4', 'four']),
        IeltsQuestion('Total fee (£): ______', QKind.text,
            ['180', '£180', 'one hundred and eighty']),
        IeltsQuestion('What must students bring?', QKind.mcq, ['Their own camera'],
            options: ['A laptop', 'Their own camera', 'Printed photographs', 'A tripod']),
        IeltsQuestion('The first two classes are in Room ______.', QKind.text, ['12', 'twelve']),
        IeltsQuestion('Who gets a ten per cent discount?', QKind.mcq,
            ['Students and people over 65'],
            options: [
              'Only students',
              'Students and people over 65',
              'Only staff',
              'Groups of ten',
            ]),
        IeltsQuestion('Maximum number in each group: ______', QKind.text, ['15', 'fifteen']),
        IeltsQuestion('The last day to book is the ______ of March.', QKind.text,
            ['1', '1st', 'first']),
      ],
    ),
  ];

  // ------------------------------------------------------------------ Reading
  static const List<IeltsQuizTest> reading = [
    IeltsQuizTest(
      id: 'R1',
      skill: 'reading',
      track: 'academic',
      title: 'The Return of the Urban Bee',
      subtitle: 'True / False / Not Given, multiple choice, completion',
      minutes: 15,
      body:
          'Bees are often linked with the countryside, yet in recent years many cities have become surprisingly good homes for them. '
          'A study of urban areas across Europe found that parks, gardens and even balconies offer a wide range of flowers that bloom at different times of the year, giving bees food from spring to autumn. '
          'In contrast, large areas of modern farmland often contain a single crop that flowers for only a few weeks. '
          'Rooftop hives have become fashionable, and several companies now keep bees on their office buildings. '
          'However, scientists warn that keeping more honeybees is not always helpful. Wild bees, which live alone rather than in large colonies, compete with honeybees for the same flowers, and in some cities their numbers have fallen as hive numbers have risen. '
          'Researchers therefore recommend that city planners focus on planting native flowers and leaving small areas of ground uncut, where wild bees can build nests. '
          'Pesticide use is another concern: although cities generally use fewer chemicals than farms, private gardeners sometimes apply them heavily. '
          'Experts believe that clear public guidance could reduce this problem at little cost.',
      questions: [
        IeltsQuestion('Cities can provide bees with food for most of the year.', QKind.tfng,
            ['True'],
            explain: 'Flowers bloom from spring to autumn in parks and gardens.'),
        IeltsQuestion('Modern farmland usually contains a wide variety of flowers.', QKind.tfng,
            ['False'],
            explain: 'Farmland often has a single crop.'),
        IeltsQuestion('All scientists agree that rooftop hives help bee populations.',
            QKind.tfng, ['False'],
            explain: 'Scientists warn more honeybees is not always helpful.'),
        IeltsQuestion('Wild bees mostly live in large colonies.', QKind.tfng, ['False'],
            explain: 'The passage says wild bees live alone.'),
        IeltsQuestion('Pesticide use in city gardens has increased over the last ten years.',
            QKind.tfng, ['Not Given'],
            explain: 'No time period or trend is mentioned.'),
        IeltsQuestion('What do researchers recommend to city planners?', QKind.mcq,
            ['Plant native flowers and leave some ground uncut'],
            options: [
              'Ban all rooftop hives',
              'Plant native flowers and leave some ground uncut',
              'Bring in more honeybees',
              'Replace lawns with farmland',
            ]),
        IeltsQuestion('Wild bees can build nests in small areas of ______ that are left uncut.',
            QKind.text, ['ground']),
        IeltsQuestion('Experts think clear public ______ could reduce pesticide problems cheaply.',
            QKind.text, ['guidance']),
      ],
    ),
    IeltsQuizTest(
      id: 'R2',
      skill: 'reading',
      track: 'academic',
      title: 'Learning in Two Languages',
      subtitle: 'True / False / Not Given, multiple choice, completion',
      minutes: 15,
      body:
          'For many years, parents worried that raising children with two languages would confuse them. Research over the past three decades has largely rejected this view. '
          'Bilingual children may mix words from both languages in a single sentence, but this is a normal stage and not a sign of problems. '
          'In fact, studies suggest that managing two languages gives the brain regular exercise in switching attention, which may help with tasks such as problem solving. '
          'One experiment compared two groups of seven-year-olds on a test that required them to ignore misleading information; the bilingual group completed the test slightly faster. '
          'Nevertheless, the benefits should not be exaggerated. Vocabulary in each language can be smaller than that of a child who speaks only one language, because time is divided between them. '
          'Teachers can help by recognising the child\'s full knowledge across both languages. '
          'The most successful families, according to one survey, are those who keep a clear routine, such as using one language at home and the other at school, and who continue to use both languages as the child grows older.',
      questions: [
        IeltsQuestion('Experts once believed that two languages could confuse children.',
            QKind.tfng, ['True']),
        IeltsQuestion('Mixing words from two languages is a sign of a learning problem.',
            QKind.tfng, ['False'],
            explain: 'It is described as a normal stage.'),
        IeltsQuestion(
            'The bilingual children in the experiment were much faster than the other group.',
            QKind.tfng,
            ['False'],
            explain: 'They were only slightly faster.'),
        IeltsQuestion('Bilingual children always have larger vocabularies than other children.',
            QKind.tfng, ['False']),
        IeltsQuestion('The survey included families from more than ten countries.', QKind.tfng,
            ['Not Given']),
        IeltsQuestion('What do the most successful families do?', QKind.mcq,
            ['Keep a clear routine for each language'],
            options: [
              'Use only the school language',
              'Keep a clear routine for each language',
              'Avoid mixing languages completely',
              'Study grammar every evening',
            ]),
        IeltsQuestion('Managing two languages gives the brain regular ______.', QKind.text,
            ['exercise']),
        IeltsQuestion('Teachers should recognise a child\'s full knowledge across ______ languages.',
            QKind.text, ['both']),
      ],
    ),
    IeltsQuizTest(
      id: 'R3',
      skill: 'reading',
      track: 'general',
      title: 'Leisure Centre Notice',
      subtitle: 'General Training: notices and short texts',
      minutes: 10,
      body:
          'WESTBROOK LEISURE CENTRE - NOTICE TO MEMBERS. '
          'From 1 September the swimming pool will open at 6.30 a.m. instead of 7.00 a.m. on weekdays to meet requests from early-morning swimmers. '
          'Lane swimming will be available in the main pool until 9.00 a.m.; after that time the pool will be reserved for lessons and family sessions. '
          'Adult lessons will continue on Wednesday evenings, but the price will rise from £8 to £9 per session. '
          'Children under eight must be accompanied in the water by an adult at all times. '
          'Lockers now require a £1 coin, which is returned when you open the locker. '
          'Please note that the sauna will be closed for repairs throughout September. '
          'Members who wish to cancel their membership must give 14 days\' written notice at the front desk. '
          'For more information, please speak to any member of staff.',
      questions: [
        IeltsQuestion('From 1 September the pool opens at ______ a.m. on weekdays.', QKind.text,
            ['6.30', '6:30', '630']),
        IeltsQuestion('After 9.00 a.m. the main pool will be used for:', QKind.mcq,
            ['Lessons and family sessions'],
            options: [
              'Lane swimming only',
              'Lessons and family sessions',
              'Staff training',
              'Private hire',
            ]),
        IeltsQuestion('Price of an adult lesson after the rise (£): ______', QKind.text,
            ['9', '£9', 'nine']),
        IeltsQuestion('Children aged six may swim without an adult.', QKind.tfng, ['False']),
        IeltsQuestion('The ______ will be closed for repairs in September.', QKind.text,
            ['sauna']),
        IeltsQuestion('Cancelling membership needs ______ days\' written notice.', QKind.text,
            ['14', 'fourteen']),
      ],
    ),
    IeltsQuizTest(
      id: 'R4',
      skill: 'reading',
      track: 'general',
      title: 'Warehouse Assistant Advertisement',
      subtitle: 'General Training: job advertisement',
      minutes: 10,
      body:
          'WAREHOUSE ASSISTANT WANTED - HARBOUR LOGISTICS. '
          'We are looking for a reliable warehouse assistant to join our friendly team at the Eastfield depot. '
          'The job involves unloading deliveries, checking stock against order lists and preparing parcels for dispatch. '
          'Hours are Monday to Friday, 8.00 a.m. to 4.30 p.m., with a thirty-minute lunch break. '
          'The starting salary is £10.50 per hour, rising to £11.75 after a six-month trial period. '
          'No previous experience is needed because full training is provided, but applicants must be able to lift 15 kilograms. '
          'A forklift licence would be an advantage, though not essential. '
          'We offer 25 days of paid holiday and free parking on site. '
          'To apply, send your CV and a short covering letter to the depot manager by 20 October. '
          'Interviews will take place in the week beginning 27 October.',
      questions: [
        IeltsQuestion('The depot is in ______.', QKind.text, ['eastfield']),
        IeltsQuestion('Working hours finish at ______ p.m.', QKind.text, ['4.30', '4:30', '430']),
        IeltsQuestion('Salary after the trial period (£ per hour): ______', QKind.text,
            ['11.75', '£11.75']),
        IeltsQuestion('Previous experience is essential.', QKind.tfng, ['False']),
        IeltsQuestion('A forklift licence is required.', QKind.tfng, ['False']),
        IeltsQuestion('Applications must arrive by 20 ______.', QKind.text, ['october']),
      ],
    ),
  ];

  // ------------------------------------------------------------------ Writing
  static const List<WritingTask> writing = [
    WritingTask(
      id: 'W1A',
      part: 1,
      track: 'academic',
      title: 'Café drink sales (table)',
      prompt:
          'The table shows the average daily sales of three types of drink at a café in four seasons.\n\n'
          'Summarise the information by selecting and reporting the main features, and make comparisons where relevant.',
      data: 'Average daily sales (cups)\n'
          'Season  | Tea | Coffee | Cold drinks\n'
          'Winter  | 120 | 210    | 15\n'
          'Spring  | 135 | 190    | 60\n'
          'Summer  | 90  | 140    | 230\n'
          'Autumn  | 140 | 200    | 70',
      minWords: 150,
      minutes: 20,
      tips: [
        'Write an introduction that rewrites the question in your own words.',
        'Add an overview sentence: what is the biggest change or pattern?',
        'Use figures to support each main point and compare, do not list every number.',
      ],
    ),
    WritingTask(
      id: 'W1B',
      part: 1,
      track: 'academic',
      title: 'Library visits (line graph data)',
      prompt:
          'The figures show the number of visits to a city library between 2010 and 2020.\n\n'
          'Summarise the information by selecting and reporting the main features.',
      data: 'Annual visits to Central Library (thousands)\n'
          '2010: 420\n2013: 380\n2016: 310\n2018: 290\n'
          '2020: 150 (building closed for three months)',
      minWords: 150,
      minutes: 20,
      tips: [
        'Describe the trend with verbs such as fell, declined, dropped sharply.',
        'Mention the lowest point and give a likely reason only if it is in the data.',
        'Use time words: between, from ... to, over the period.',
      ],
    ),
    WritingTask(
      id: 'W1C',
      part: 1,
      track: 'general',
      title: 'Letter: damaged laptop',
      prompt:
          'You recently bought a laptop from an online shop, but it arrived damaged.\n\n'
          'Write a letter to the shop manager. In your letter:\n'
          '- explain what happened\n- describe the problem\n- say what you want the shop to do',
      minWords: 150,
      minutes: 20,
      isLetter: true,
      tips: [
        'Start with "Dear Sir or Madam," if you do not know the name.',
        'Cover all three bullet points, each in its own short paragraph.',
        'Use a polite but firm tone and end with "Yours faithfully,".',
      ],
    ),
    WritingTask(
      id: 'W1D',
      part: 1,
      track: 'general',
      title: 'Letter: moving to a new city',
      prompt:
          'You are going to move to a new city for work. A friend of yours lives there.\n\n'
          'Write a letter to your friend. In your letter:\n'
          '- tell your friend about your plans\n- ask for advice about where to live\n- suggest a time to meet',
      minWords: 150,
      minutes: 20,
      isLetter: true,
      tips: [
        'A letter to a friend can be informal: use "Dear Sara," and "Best wishes,".',
        'Keep the tone friendly, but still write full sentences.',
        'Give specific details, such as dates and the area you prefer.',
      ],
    ),
    WritingTask(
      id: 'W2A',
      part: 2,
      track: 'both',
      title: 'Foreign language at primary school',
      prompt:
          'Some people think that children should start learning a foreign language at primary school, while others believe secondary school is the better time.\n\n'
          'Discuss both views and give your own opinion.',
      minWords: 250,
      minutes: 40,
      tips: [
        'Plan for 5 minutes: two ideas for each view, then your opinion.',
        'Use four paragraphs: introduction, view 1, view 2 plus opinion, conclusion.',
        'Give one example for each main idea.',
      ],
    ),
    WritingTask(
      id: 'W2B',
      part: 2,
      track: 'both',
      title: 'City traffic problems',
      prompt:
          'In many cities, the amount of traffic is increasing.\n\n'
          'What problems does this cause, and what measures could be taken to reduce it?',
      minWords: 250,
      minutes: 40,
      tips: [
        'Answer both questions: problems first, then solutions.',
        'Keep each paragraph to one main idea with an explanation and an example.',
        'Avoid memorised phrases; clear, accurate sentences score higher.',
      ],
    ),
    WritingTask(
      id: 'W2C',
      part: 2,
      track: 'both',
      title: 'Working from home',
      prompt:
          'Some people believe that working from home is better for both employees and companies.\n\n'
          'To what extent do you agree or disagree?',
      minWords: 250,
      minutes: 40,
      tips: [
        'State your position clearly in the introduction and keep it consistent.',
        'Consider the other side briefly before you explain why you still agree or disagree.',
        'Use linking words, but only where they help the reader.',
      ],
    ),
    WritingTask(
      id: 'W2D',
      part: 2,
      track: 'both',
      title: 'Social media',
      prompt:
          'Many young people today spend a lot of time on social media.\n\n'
          'Do the advantages of this outweigh the disadvantages?',
      minWords: 250,
      minutes: 40,
      tips: [
        'Decide your answer before you write: mostly advantages, mostly disadvantages, or balanced.',
        'Give at least two advantages and two disadvantages, each explained.',
        'Finish with a conclusion that repeats your answer in different words.',
      ],
    ),
  ];

  // ----------------------------------------------------------------- Speaking
  static const List<SpeakingSet> speaking = [
    SpeakingSet(
      id: 'S1A',
      part: 1,
      topic: 'Hometown',
      questions: [
        'Where is your hometown?',
        'What do you like most about living there?',
        'Has your hometown changed much in recent years?',
        'Would you like to live there in the future?',
      ],
    ),
    SpeakingSet(
      id: 'S1B',
      part: 1,
      topic: 'Work or study',
      questions: [
        'Do you work or are you a student?',
        'What do you enjoy most about it?',
        'Is there anything you find difficult?',
        'What would you like to do in the future?',
      ],
    ),
    SpeakingSet(
      id: 'S1C',
      part: 1,
      topic: 'Free time',
      questions: [
        'What do you usually do in your free time?',
        'Do you prefer to relax alone or with other people?',
        'Is there a new hobby you would like to try?',
        'How much free time do you have during the week?',
      ],
    ),
    SpeakingSet(
      id: 'S1D',
      part: 1,
      topic: 'Food',
      questions: [
        'What kind of food do you like to eat?',
        'Do you prefer to cook at home or eat out?',
        'Is there a food you disliked as a child but like now?',
        'What is a traditional dish from your country?',
      ],
    ),
    SpeakingSet(
      id: 'S1E',
      part: 1,
      topic: 'Technology',
      questions: [
        'How often do you use your phone every day?',
        'What do you mainly use the internet for?',
        'Do you think technology makes life easier?',
        'Is there any technology you find hard to use?',
      ],
    ),
    SpeakingSet(
      id: 'S2A',
      part: 2,
      topic: 'A teacher',
      cue: 'Describe a teacher who helped you learn something.',
      bullets: [
        'who this person was',
        'what they taught you',
        'how they helped you',
        'and explain why you remember them.',
      ],
    ),
    SpeakingSet(
      id: 'S2B',
      part: 2,
      topic: 'A place to relax',
      cue: 'Describe a place you like to visit to relax.',
      bullets: [
        'where it is',
        'how often you go there',
        'what you do there',
        'and explain why it helps you relax.',
      ],
    ),
    SpeakingSet(
      id: 'S2C',
      part: 2,
      topic: 'Helping someone',
      cue: 'Describe a time when you helped someone.',
      bullets: [
        'who you helped',
        'what the problem was',
        'how you helped',
        'and explain how you felt afterwards.',
      ],
    ),
    SpeakingSet(
      id: 'S2D',
      part: 2,
      topic: 'Useful technology',
      cue: 'Describe a piece of technology you find useful.',
      bullets: [
        'what it is',
        'when you got it',
        'how you use it',
        'and explain why it is useful to you.',
      ],
    ),
    SpeakingSet(
      id: 'S2E',
      part: 2,
      topic: 'A memorable trip',
      cue: 'Describe a trip you remember well.',
      bullets: [
        'where you went',
        'who you went with',
        'what you did there',
        'and explain why you remember it.',
      ],
    ),
    SpeakingSet(
      id: 'S3A',
      part: 3,
      topic: 'Education',
      questions: [
        'What qualities make a good teacher?',
        'Do you think students learn better in small classes?',
        'How might education change in the next twenty years?',
      ],
    ),
    SpeakingSet(
      id: 'S3B',
      part: 3,
      topic: 'Technology and society',
      questions: [
        'How has technology changed the way people communicate?',
        'Are there any disadvantages of relying on technology?',
        'Should children have limits on screen time? Why?',
      ],
    ),
    SpeakingSet(
      id: 'S3C',
      part: 3,
      topic: 'Travel',
      questions: [
        'Why do some people prefer to travel abroad rather than at home?',
        'What are the effects of tourism on local communities?',
        'Do you think travel will become more or less popular in the future?',
      ],
    ),
    SpeakingSet(
      id: 'S3D',
      part: 3,
      topic: 'Work',
      questions: [
        'What is more important in a job: salary or satisfaction?',
        'Do you think people should work from home more often?',
        'How will artificial intelligence change jobs in the future?',
      ],
    ),
  ];

  // ----------------------------------------------------------- Learn material
  static const Map<String, List<String>> facts = {
    'listening': [
      '4 sections, 40 questions, about 30 minutes plus 10 minutes to transfer answers.',
      'Section 1: everyday conversation. Section 2: a talk on a general topic.',
      'Section 3: a discussion between students. Section 4: an academic lecture.',
      'You hear each recording once only. Spelling counts.',
    ],
    'reading': [
      'Academic: 3 long texts. General Training: 3 sections of shorter everyday texts.',
      '40 questions in 60 minutes. There is no extra time to copy answers.',
      'Question types include True / False / Not Given, matching, completion and multiple choice.',
      'Each correct answer is worth one mark, so never leave a blank.',
    ],
    'writing': [
      'Task 1 (20 minutes, 150 words): Academic describes a chart or table; General is a letter.',
      'Task 2 (40 minutes, 250 words): an essay. Task 2 counts for twice as much as Task 1.',
      'Marked on Task Response, Coherence and Cohesion, Lexical Resource, Grammar.',
      'Writing fewer words than required lowers your mark.',
    ],
    'speaking': [
      '11 to 14 minutes, face to face with an examiner.',
      'Part 1: introduction and familiar topics. Part 2: one minute to prepare, up to two minutes to speak.',
      'Part 3: a discussion of more abstract ideas linked to Part 2.',
      'Marked on Fluency and Coherence, Lexical Resource, Grammar, Pronunciation.',
    ],
  };

  static const Map<String, List<String>> tips = {
    'listening': [
      'Read the questions first and predict the type of answer: a number, a name, a place.',
      'Answers come in the same order as the recording.',
      'Listen for paraphrases: the speaker rarely uses the exact words in the question.',
      'Check spelling and singular / plural before you finish.',
    ],
    'reading': [
      'Skim the passage for 2 minutes, then read the questions carefully.',
      'For True / False / Not Given: False means the text says the opposite; Not Given means it does not say.',
      'Underline key words in the question and find the matching idea, not the same word.',
      'Do not spend more than 20 minutes on one passage.',
    ],
    'writing': [
      'Always plan for a few minutes. A clear plan improves coherence.',
      'Use a range of sentence types, but keep them accurate.',
      'Use paragraphs. One main idea in each paragraph.',
      'Leave 3 minutes to check spelling, articles and verb forms.',
    ],
    'speaking': [
      'Extend answers: give a reason and an example, not just yes or no.',
      'Speak naturally. A short pause to think is fine; long silence is not.',
      'Use a range of vocabulary and paraphrase if you forget a word.',
      'Practise Part 2 with a one-minute plan: opening, 3 points, ending.',
    ],
  };
}
