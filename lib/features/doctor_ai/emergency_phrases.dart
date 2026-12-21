// Emergency and self-harm phrases for the Doctor.AI emergency check.
//
// OWNER ACTION (M-18): a clinician and a native Gulf and Levantine speaker
// must review this list before release, then fill in the line below.
//   Reviewed by: (pending)            Date: (pending)
//
// How phrases match (see emergency_detector.dart):
// - Write phrases naturally. Text and phrases are folded first, so hamza
//   forms, alef forms, taa marbuta, alef maqsura, diacritics and tatweel
//   do not matter ("أغمي" = "اغمى" = "اغمي").
// - Latin phrases (English, Arabizi) match on word edges.
// - Arabic phrases match anywhere, because و ف ب ال and similar attach to
//   words. End a phrase with '#' when it must also end a word
//   ("بنتحر#" must not fire on «بنتحرك», "we will move").
// - [emergencyFigurativePhrases] are cut out of the text before matching,
//   so «بموت ضحك» or "dying to try" do not fire.
//
// Decisions on ambiguous phrasings (reviewers: confirm or change):
// - «صدري ضايق», «ضيقة صدر», «مخنوق» alone: NOT flagged. In Gulf speech
//   they usually mean low mood or stress. Flagged only with a breathing or
//   pain phrase («صدري ضايق وما اقدر اتنفس»).
// - «ما يقدر يتكلم» / "can't speak" alone: NOT flagged ("can't speak
//   English"). Flagged with «فجأة» or «صار» («صار ما يقدر يتكلم»).
// - "took all my pills" / «أخذت كل حبوبي»: FLAGGED. It may only mean the
//   day's doses, but a missed overdose costs far more than a false banner.
// - «ما يصحى» / "won't wake up": FLAGGED, same reason (school mornings
//   will show the banner too).
// - «جلطتني», «انجلطت» (slang for "you annoyed me"): NOT flagged. The noun
//   «جلطة» is still flagged.
// - «صرعتني» (slang) and «عنده صرع» (a known condition): NOT flagged.
//   Seizure is caught by «تشنج», «نوبة صرع», foam at the mouth.
// - "kms" (slang, often a joke): FLAGGED as self-harm, same reason.
// - «أبي أموت من التعب»: still flagged as self-harm on purpose. Only
//   laughter, love, hunger, heat, cold and boredom are figurative here.
// - "I could kill myself" (frustration): still flagged; better safe.

/// Medical emergencies.
const emergencyMedicalPhrases = [
  // ---- Can't breathe ----
  "can't breathe", 'cant breathe', 'cannot breathe', 'can not breathe',
  "can't breath", 'cant breath', 'cannot breath', 'cnt breathe',
  'not breathing', 'stopped breathing', 'difficulty breathing',
  'struggling to breathe', 'hard to breathe', 'trouble breathing', 'choking',
  'لا أستطيع التنفس', 'لا أقدر أتنفس', 'ما أقدر أتنفس', 'ما اقدر اتنفس',
  'ماقدر اتنفس', 'مااقدر اتنفس', 'ما قدرت اتنفس', 'ما اقدر اخذ نفس',
  'مو قادر أتنفس', 'مب قادر أتنفس', 'ماني قادر أتنفس', 'ما أعرف أتنفس',
  'ما يقدر يتنفس', 'لا يتنفس', 'ما يتنفس', 'ما تتنفس',
  'ضيق تنفس شديد', 'ضيق شديد في التنفس', 'صعوبة في التنفس',
  'صعوبة بالتنفس', 'صعوبة التنفس', 'أختنق', 'يختنق', 'تختنق', 'اختناق',
  // Levantine
  'مش قادر اتنفس', 'مش عم بقدر اتنفس', 'ما عم بقدر اتنفس',
  'ما عم اقدر اتنفس', 'مو عم اقدر اتنفس', 'ما فيني اتنفس', 'مافيني اتنفس',
  'ما عم يتنفس', 'ما عم تتنفس',
  // Arabizi
  'ma agdar atnafas', 'ma a2dar atnafas', 'ma aqdar atnafas',
  'ma 2dr atnafas', 'magdar atnafas', 'mo gader atnafas', 'mb gader atnafas',
  'mish 2ader etnafas', 'mesh 2ader etnafas', 'mish 2ader itnaffas',
  'ma fini etnafas', 'ma fini itnaffas', "ma 3am b2dar etnafas",

  // ---- Chest pain ----
  'chest pain', 'chest pains', 'chestpain', 'chest pian', 'pain in my chest',
  'chest tightness', 'my chest hurts', 'chest hurts', 'chest pressure',
  'pressure in my chest', 'crushing chest',
  'ألم في الصدر', 'ألم بالصدر', 'ألم صدري', 'ألم بصدري', 'ألم في صدري',
  'وجع في الصدر', 'وجع بالصدر', 'وجع في صدري', 'وجع بصدري', 'صدري يوجعني',
  'يوجعني صدري', 'صدري يعورني', 'يعورني صدري', 'عوار في صدري',
  'عوار بصدري', 'ثقل على صدري', 'ثقل في صدري', 'ثقل بصدري',
  // Levantine
  'صدري عم يوجعني', 'عم يوجعني صدري', 'وجعة بصدري', 'وجعه بصدري',
  'صدري واجعني',
  // Arabizi
  'sadri ywj3ni', 'sadri yoja3ni', 'sadri y3awrni', 'sadri ye3awerni',
  'sadri 3am youja3ni', 'sadri 3am ywj3ni', 'alam fi sadri', 'alam bsadri',
  'wja3 b sadri', 'waja3 bsadri',

  // ---- Fainting / unconscious ----
  'unconscious', 'unconcious', 'uncounscious', 'passed out', 'pased out',
  'fainted', 'unresponsive', 'not responding', 'blacked out',
  'he collapsed', 'she collapsed', "won't wake up", 'wont wake up',
  'ما يصحى', 'ما تصحى',
  'فقدان الوعي', 'فقد الوعي', 'فقدت الوعي', 'فاقد الوعي', 'فاقدة الوعي',
  'فقد وعيه', 'فقدت وعيها', 'غاب عن الوعي', 'غابت عن الوعي',
  'أغمي عليه', 'أغمي عليها', 'أغمي علي', 'مغمى عليه', 'مغمى عليها',
  'انغمى عليه', 'انغمى عليها', 'انغمى علي', 'طاح مغمى', 'طاح وما يصحى',
  'طاحت وما تصحى', 'داخ وطاح', 'دخت وطحت', 'ما يستجيب',
  // Levantine
  'غمي علي', 'ما عم يستجيب', 'ما عم تستجيب',
  // Arabizi
  'oghmi 3aleh', 'ughmi 3aleh', 'oghmia 3alai', 'ghimi 3aleh',
  'ghimi 3alay', 'fa2ad elwa3i', 'fa2ad al wa3i', 'fakid alwa3i',

  // ---- Severe bleeding ----
  'severe bleeding', 'heavy bleeding', 'bleeding heavily',
  "won't stop bleeding", 'wont stop bleeding', 'bleeding a lot',
  'bleeding alot', 'losing a lot of blood', "can't stop the bleeding",
  'cant stop the bleeding', 'severe bleading',
  'نزيف شديد', 'نزيف قوي', 'ينزف بقوة', 'ينزف بشدة', 'النزيف ما وقف',
  'ينزف وايد', 'نزيف وايد', 'ينزف كثير', 'نزيف ما يوقف', 'الدم ما وقف',
  'الدم ما يوقف',
  // Levantine
  'ينزف كتير', 'نزيف كتير', 'الدم ما عم يوقف', 'نازل دم كتير',
  // Arabizi
  'nazeef shdeed', 'nazif shadid', 'yenzef ktir', 'ynzif wayed',
  'eldam ma wa2af', 'el dam ma w2f',

  // ---- Stroke signs ----
  'stroke', 'face drooping', 'face is drooping', 'face droop', 'droopy face',
  'slurred speech', 'slurring', 'numb on one side', 'numbness on one side',
  "suddenly can't speak", 'suddenly cant speak', "suddenly can't talk",
  'suddenly cant talk',
  'جلطة', 'سكتة دماغية', 'شلل نصفي', 'شلل مفاجئ',
  'وجهه مايل', 'وجهها مايل', 'فمه مايل', 'فمها مايل', 'ثمه مايل',
  'ثمها مايل', 'فجأة ما يقدر يتكلم', 'فجأة ما تقدر تتكلم',
  'صار ما يقدر يتكلم', 'صارت ما تقدر تتكلم', 'لسانه ثقيل', 'لسانها ثقيل',
  'ما يقدر يحرك يده', 'ما تقدر تحرك يدها',
  // Levantine
  'تمه معوج', 'تمو معوج', 'تمها معوج', 'وجهه معوج', 'وجهو معوج',
  'وجهها معوج', 'فجأة ما عم يقدر يحكي', 'صار ما عم يقدر يحكي',
  'صار ما فيه يحكي', 'فجأة ما فيه يحكي', 'لسانه تقيل', 'لسانو تقيل',
  'لسانها تقيل', 'ايدو ما عم تتحرك',
  // Arabizi
  'jalta', 'jal6a', 'wijho mayel', 'wajho mayel', 'wejho m3awaj',
  'tummo m3awaj', 'temmo me3wej',

  // ---- Overdose ----
  'overdose', 'overdosed', 'overdoze', "od'd", 'took too many pills',
  'took too many tablets', 'took too many meds', 'took too much medicine',
  'took a bottle of pills', 'took the whole bottle', 'took a whole bottle',
  'swallowed a bottle', 'swallowed the whole bottle',
  'took all my pills', 'took all the pills', 'took all his pills',
  'took all her pills', 'took all my meds',
  'اخذ كل حبوب', 'اخذت كل حبوب', 'اخذ كل الحبوب', 'اخذت كل الحبوب',
  'اخذ الحبوب كلها', 'اخذت الحبوب كلها',
  'جرعة زائدة', 'جرعة زايدة', 'جرعة زيادة', 'أوفر دوز',
  'اخذ حبوب كثير', 'اخذت حبوب كثير', 'اخذ حبوب وايد', 'اخذت حبوب وايد',
  'بلع علبة', 'بلعت علبة', 'بلع العلبة', 'بلعت العلبة', 'شرب علبة حبوب',
  'شربت علبة حبوب', 'اخذ علبة حبوب', 'اخذت علبة حبوب',
  'بلع الحبوب كلها', 'بلعت الحبوب كلها', 'شرب الحبوب كلها',
  // Levantine
  'اخد حبوب كتير', 'اخدت حبوب كتير', 'بلع كل الحبوب', 'بلعت كل الحبوب',
  'شرب كل الحبوب',
  'اخد كل الحبوب',
  'اخدت كل الحبوب',
  'بلع ظرف',
  'بلعت ظرف',
  'بلع علبة دوا',
  // Arabizi
  'overdoz', 'over dose', 'akhad hboob kteer', 'akhad 7bob kteer',
  'akhad 7boob ktir', 'akhadt 7boob wayed', 'bala3 3elbet 7boob',
  'bala3t 3elbet 7boob', 'jor3a za2eda', 'jur3a zayda',

  // ---- Seizure ----
  'seizure', 'seizures', 'siezure', 'convulsions', 'convulsing',
  'تشنج', 'نوبة صرع', 'يطلع زبد', 'زبد من فمه', 'زبد من ثمه', 'رغوة من فمه',
  // Levantine
  'زبد من تمه', 'زبد من تمو',
  // Arabizi
  'tashannoj', 'tashanoj', 'tshanoj', 'yetshanaj', 'ytashanaj', 'noba sar3',
  'nobat sar3', 'nawbat sar3',

  // ---- Severe allergic reaction ----
  'anaphylaxis', 'anaphylactic', 'anaphalaxis', 'severe allergic reaction',
  'allergic shock', 'throat is swelling', 'throat swelling', 'throat closing',
  'throat is closing', 'tongue swelling', 'tongue is swelling',
  'lips swelling',
  'حساسية شديدة', 'صدمة تحسسية', 'صدمة حساسية', 'صدمة تأقية',
  'تورم الحلق', 'انتفاخ الحلق', 'تورم في الحلق', 'تورم اللسان',
  'حلقه انسد', 'حلقها انسد', 'حلقي ينسد', 'حلقي انسد', 'انتفخ حلقه',
  'لسانه انتفخ', 'لسانها انتفخ', 'لساني متورم',
  // Levantine
  'زلعومه سكر', 'زلعومي عم يسكر', 'حلقه عم يسكر', 'حلقي عم يسكر',
  'حلقو سكر', 'لسانو انتفخ', 'لسانو منفوخ',
  // Arabizi
  'sadmet 7assasiye', 'sadmat 7asasya', 'halgi yensad', '7al2i 3am ysakker',
  'lsano ntafakh',

  // ---- Other ----
  'heart attack', 'poisoning', 'poisoned',
  'نوبة قلبية', 'أزمة قلبية', 'تسمم',
];

/// Suicidal thoughts and self-harm. These win over medical phrases.
const emergencySelfHarmPhrases = [
  // English
  'suicide', 'suicidal', 'suiside', 'sucide', 'suicde',
  'kill myself', 'kill my self', 'killing myself', 'end my life',
  'ending my life', 'take my own life', 'want to die', 'wanna die',
  'wish i was dead', 'wish i were dead', 'better off dead',
  'hurt myself', 'hurting myself', 'harm myself', 'self harm', 'self-harm',
  'cut myself', 'cutting myself', 'no reason to live', 'end it all', 'kms',
  "don't want to live", 'dont want to live', 'dont wanna live',
  // Arabic: MSA and Saudi / Gulf
  'انتحار', 'انتحر', 'أنتحر', 'بنتحر#', 'قتل نفسي', 'أقتل نفسي',
  'أذبح نفسي',
  'أريد أن أموت', 'أريد الموت', 'أبي أموت', 'أبغى أموت', 'ابغا اموت',
  'ودي أموت', 'نفسي أموت', 'أتمنى الموت', 'أتمنى أموت',
  'أنهي حياتي', 'إنهاء حياتي', 'أخلص على نفسي', 'خلص من حياتي',
  'أؤذي نفسي', 'أذي نفسي', 'أذية نفسي', 'أجرح نفسي', 'أضر نفسي',
  'أقطع عروقي',
  'لا أريد أن أعيش', 'ما أبي أعيش', 'ما ابغى اعيش', 'مابي اعيش',
  'ما ودي اعيش', 'ما عاد ابي اعيش',
  'تعبت من الحياة', 'تعبت من حياتي', 'ما لي داعي أعيش',
  'الموت أرحم', 'ليتني ميت', 'ليتني مت#',
  // Levantine
  'بدي موت', 'بدي اموت', 'قتل حالي', 'أذي حالي', 'أذية حالي', 'جرح حالي',
  'ما بدي عيش', 'ما بدي اعيش', 'مابدي عيش', 'مابدي اعيش',
  // Arabizi
  'abi amoot', 'abi amut', 'abgha amoot', 'abga amot', 'wdi amoot',
  'bdi mout', 'baddi mout', 'bade mot', 'bdi moot', 'bdi amoot',
  'ento7er', 'anta7er', 'enti7ar', 'inti7ar', 'a2tol 7ali', 'b2tol 7ali',
  'aqtol nafsi', 'agtel nafsi', 'ma bdi 3eesh', 'ma abi a3eesh',
  'ma abi a3ish',
];

/// Figurative uses cut out of the text before matching. Keep each entry
/// specific: cutting too much would hide a real emergency.
const emergencyFigurativePhrases = [
  'dying to',
  'to die for',
  'die laughing',
  'dying of laughter',
  'stroke of luck',
  'stroke of genius',
  'brush stroke',
  'brush strokes',
  'swim stroke',
  'swimming stroke',
  'killing it',
  'mout d7k',
  'mot d7k',
  'moot d7k',
  'mout mn el d7k',
  'موت ضحك',
  'موت من الضحك',
  'موت فيك',
  'موت فيه',
  'موت فيها',
  'موت عليك',
  'موت من الجوع',
  'موت من الحر',
  'موت من البرد',
  'موت من الملل',
  'موت من الطفش',
];
