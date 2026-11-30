/**
 * Kandungan kursus SPOC Islam Agama Fitrah (Pendidikan Islam Tingkatan 1).
 *
 * Sumber: Nota Tambahan Islam Agama Fitrah.txt
 *   - Modul 1: isi tempat kosong berpandu
 *   - Modul 2: padanan
 *   - Modul 3: betul / salah
 *   - Modul 4: objektif A–D
 *   - Pentaksiran akhir: MCQ, betul/salah, padanan, isi tempat kosong
 *     dan soalan KBAT berpandu (auto-markah).
 *
 * Jawapan betul TIDAK disimpan dalam fail awam. Fail ini hanya digunakan
 * untuk menjana publicCourseIAF.ts dan seed Supabase.
 */

import type { Module, Question, Quiz, Slide } from "./course.ts";

export const IAF_COURSE = {
  id: "islam-agama-fitrah",
  title: "Islam Agama Fitrah",
  subtitle: "Pendidikan Islam Tingkatan 1",
  description:
    "Kursus SPOC interaktif tentang Islam sebagai agama fitrah: maksud dan keperluan beragama, kesesuaian syariat dengan fitrah, kebenaran Islam, serta ciri-ciri agama fitrah.",
  classPrefix: "1",
  certificateTemplate: "sijil-template.png",
  certificateMode: "FULL",
} as const;

/* ------------------------------------------------------------------ */
/* Pembina soalan                                                      */
/* ------------------------------------------------------------------ */

function mcq(
  id: string,
  question: string,
  options: [string, string, string, string],
  correct: "A" | "B" | "C" | "D",
  explanation: string,
): Question {
  return {
    id,
    type: "MCQ",
    question,
    optionA: options[0],
    optionB: options[1],
    optionC: options[2],
    optionD: options[3],
    correctAnswer: correct,
    explanation,
    points: 1,
  };
}

function trueFalse(
  id: string,
  question: string,
  correct: "BETUL" | "SALAH",
  explanation: string,
): Question {
  return {
    id,
    type: "TRUE_FALSE",
    question,
    optionA: "BETUL",
    optionB: "SALAH",
    optionC: "",
    optionD: "",
    correctAnswer: correct,
    explanation,
    points: 1,
  };
}

function fillBlank(
  id: string,
  question: string,
  answer: string,
  wordBank: string[],
  explanation: string,
): Question {
  return {
    id,
    type: "FILL_BLANK",
    question,
    optionA: "",
    optionB: "",
    optionC: "",
    optionD: "",
    correctAnswer: answer,
    acceptedAnswers: [answer],
    wordBank,
    explanation,
    points: 1,
  };
}

function matching(
  id: string,
  question: string,
  leftItems: { key: string; text: string }[],
  rightItems: { key: string; text: string }[],
  correctPairs: Record<string, string>,
  explanation: string,
): Question {
  return {
    id,
    type: "MATCHING",
    question,
    optionA: "",
    optionB: "",
    optionC: "",
    optionD: "",
    leftItems,
    rightItems,
    correctPairs,
    subQuestionCount: leftItems.length,
    explanation,
    points: leftItems.length,
  };
}

/* ------------------------------------------------------------------ */
/* Modul 1                                                             */
/* ------------------------------------------------------------------ */

const MODULE_1_SLIDES: Slide[] = [
  {
    id: "iaf-m1-s1",
    title: "Maksud Islam Agama Fitrah",
    type: "TEXT",
    narration:
      "Assalamualaikum dan selamat datang ke Modul Pertama, Islam Agama Fitrah. Agama Islam amat sesuai dengan naluri fitrah beragama manusia yang ingin menyembah dan berdoa kepada Allah Subhanahu wa Taala, iaitu Tuhan Yang Maha Esa, Maha Berkuasa, serta pelindung kepada manusia.",
    body: [
      "Islam ialah agama yang selari dengan naluri semula jadi manusia yang ingin menyembah dan berdoa kepada Allah SWT.",
      "Fitrah beragama ialah kecenderungan asal manusia untuk mengenal, menyembah dan bergantung kepada Tuhan Yang Maha Esa.",
      "Islam bukan sesuatu yang asing daripada diri manusia, bahkan ia menyempurnakan keperluan fitrah tersebut.",
    ],
    sourcePage: "Nota Modul 1",
    standard: "1.1",
  },
  {
    id: "iaf-m1-s2",
    title: "Perjanjian Asali (Misaq)",
    type: "QUOTE",
    narration:
      "Para ulama tafsir seperti Ibnu Abbas dan Imam Ibnu Kathir menerangkan berdasarkan Surah Al-A'raf ayat 172 bahawa pengakuan tauhid sebenarnya telah tertanam kukuh dalam roh setiap insan sejak di alam arwah lagi, apabila Allah bertanya, bukankah Aku ini Tuhan kamu, lalu semua roh menjawab, benar, Engkaulah Tuhan kami.",
    body: [
      "Firman Allah SWT dalam Surah Al-A'raf ayat 172: “Bukankah Aku ini Tuhan kamu? Mereka menjawab: Benar, Engkaulah Tuhan kami.”",
      "Perjanjian ini menunjukkan pengakuan tauhid telah tertanam dalam roh setiap insan sejak di alam arwah.",
      "Para ulama tafsir seperti Ibnu Abbas dan Imam Ibnu Kathir menerangkan bahawa pengakuan tauhid ini telah tertanam kukuh dalam roh manusia.",
    ],
    sourcePage: "Nota Modul 1",
    standard: "1.1",
  },
  {
    id: "iaf-m1-s3",
    title: "Hadis Kelahiran Fitrah",
    type: "QUOTE",
    body: [
      "Rasulullah SAW bersabda: “Setiap anak dilahirkan di atas fitrah, maka kedua-dua ibu bapanyalah yang menjadikannya Yahudi, Nasrani, atau Majusi.” (Riwayat Bukhari & Muslim)",
      "Imam An-Nawawi dan Al-Hafiz Ibnu Hajar Al-Asqalani menjelaskan bahawa fitrah dalam hadis ini bermaksud agama Islam.",
      "Didikan ibu bapa dan pengaruh persekitaran boleh mengubah seseorang daripada fitrah asalnya.",
    ],
    sourcePage: "Nota Modul 1",
    standard: "1.1",
  },
  {
    id: "iaf-m1-s4",
    title: "Bukti Manusia Memerlukan Agama",
    type: "TEXT",
    body: [
      "Bukti diri manusia: jiwa manusia bersifat aktif mencari tempat bergantung. Apabila ditimpa kesusahan, manusia segera mencari Tuhan.",
      "Syeikhul Islam Ibnu Taymiyyah menegaskan bahawa jiwa manusia sentiasa memerlukan tempat bergantung dan bertuhan.",
      "Bukti sejarah: rumah ibadat pasti dibina dalam setiap kota tamadun manusia.",
    ],
    sourcePage: "Nota Modul 1",
    standard: "1.2",
  },
  {
    id: "iaf-m1-s5",
    title: "Allah SWT Tuhan Yang Sebenar",
    type: "TEXT",
    body: [
      "Hanya Allah SWT yang mencipta seluruh makhluk dan mentadbir seluruh alam.",
      "Semangat dan berhala yang disembah selain Allah hanyalah rekaan manusia dan juga makhluk ciptaan Allah.",
      "Manusia tidak dicipta sebagai kertas kosong tanpa arah; setiap bayi dilahirkan dalam keadaan fitrah yang mengakui kebenaran tauhid.",
    ],
    sourcePage: "Nota Modul 1",
    standard: "1.2",
  },
  {
    id: "iaf-m1-s6",
    title: "Rumusan Modul 1",
    type: "SUMMARY",
    body: [
      "Islam selari dengan fitrah semula jadi manusia untuk menyembah dan berdoa kepada Allah SWT.",
      "Perjanjian asali dan hadis kelahiran fitrah membuktikan tauhid telah tertanam dalam diri manusia sejak awal.",
      "Manusia memerlukan agama kerana fitrahnya mencari tempat bergantung, dan hanya Allah Tuhan yang sebenar.",
    ],
    sourcePage: "Rumusan Modul 1",
    standard: "1.3",
  },
];

const MODULE_1_QUIZ: Quiz = {
  id: "iaf-kuiz-modul-1",
  title: "Pengukuhan Modul 1 — Isi Tempat Kosong",
  passingScore: 80,
  questions: [
    fillBlank(
      "iaf-m1-q1",
      "Berdasarkan Surah Al-A'raf ayat 172, pengakuan tauhid terhadap keesaan Allah SWT telah tertanam dalam roh setiap insan sejak di {{blank}}.",
      "alam arwah",
      [
        "alam arwah",
        "Imam An-Nawawi",
        "rumah ibadat",
        "kesusahan",
        "rekaan manusia",
        "kertas kosong",
        "kekayaan",
      ],
      "Surah Al-A'raf ayat 172 menyebut perjanjian roh manusia dengan Allah di alam arwah.",
    ),
    fillBlank(
      "iaf-m1-q2",
      "Dalam mensyarahkan hadis kelahiran bayi di atas fitrah, {{blank}} menjelaskan bahawa jumhur ulama berpendapat maksud al-Fitrah ialah agama Islam.",
      "Imam An-Nawawi",
      [
        "alam arwah",
        "Imam An-Nawawi",
        "rumah ibadat",
        "kesusahan",
        "rekaan manusia",
        "kertas kosong",
        "kekayaan",
      ],
      "Imam An-Nawawi menjelaskan bahawa fitrah dalam hadis bermaksud agama Islam.",
    ),
    fillBlank(
      "iaf-m1-q3",
      "Apabila manusia berada dalam {{blank}} dan penderitaan, mereka pasti akan segera mencari Tuhan untuk memohon perlindungan.",
      "kesusahan",
      [
        "alam arwah",
        "Imam An-Nawawi",
        "rumah ibadat",
        "kesusahan",
        "rekaan manusia",
        "kertas kosong",
        "kekayaan",
      ],
      "Jiwa manusia mencari tempat bergantung terutamanya ketika ditimpa kesusahan.",
    ),
    fillBlank(
      "iaf-m1-q4",
      "Bukti sejarah menunjukkan keperluan manusia kepada agama apabila {{blank}} pasti dibina dalam setiap kota.",
      "rumah ibadat",
      [
        "alam arwah",
        "Imam An-Nawawi",
        "rumah ibadat",
        "kesusahan",
        "rekaan manusia",
        "kertas kosong",
        "kekayaan",
      ],
      "Setiap tamadun manusia mempunyai rumah ibadat sebagai bukti keperluan beragama.",
    ),
    fillBlank(
      "iaf-m1-q5",
      "Semangat dan berhala yang disembah selain Allah SWT hanyalah {{blank}} semata-mata.",
      "rekaan manusia",
      [
        "alam arwah",
        "Imam An-Nawawi",
        "rumah ibadat",
        "kesusahan",
        "rekaan manusia",
        "kertas kosong",
        "kekayaan",
      ],
      "Semangat dan berhala ialah rekaan manusia serta makhluk ciptaan Allah.",
    ),
  ],
};

/* ------------------------------------------------------------------ */
/* Modul 2                                                             */
/* ------------------------------------------------------------------ */

const MODULE_2_SLIDES: Slide[] = [
  {
    id: "iaf-m2-s1",
    title: "Prinsip Agung Syariat",
    type: "TEXT",
    narration:
      "Selamat datang ke Modul Kedua. Allah Subhanahu wa Taala ialah Pencipta manusia dan seluruh alam, maka Dia Maha Mengetahui perkara baik dan perkara buruk bagi ciptaan-Nya. Ulama besar seperti Imam Asy-Syatibi dan Ibnu Asyur menjelaskan bahawa hukum syariat dibina selari dengan fitrah manusia yang sihat demi memelihara lima perkara asas iaitu agama, nyawa, akal, keturunan, dan harta.",
    body: [
      "Allah SWT ialah Pencipta manusia dan seluruh alam, maka Dia Maha Mengetahui perkara baik dan buruk bagi ciptaan-Nya.",
      "Syariat Islam tidak menindas naluri manusia, tetapi memelihara lima Maqasid Syariah: agama, nyawa, akal, keturunan dan harta.",
      "Ibnu Al-Qayyim menegaskan bahawa Allah tidak mengharamkan sesuatu melainkan Dia telah menggantikannya dengan jalan keluar yang halal, lebih suci dan mencukupi keperluan manusia.",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.1",
  },
  {
    id: "iaf-m2-s2",
    title: "Menjaga Keturunan (Hifz al-Nasl)",
    type: "TEXT",
    body: [
      "Allah melarang perbuatan mendekati zina dalam Surah Al-Isra' ayat 32.",
      "Gantian halal: Allah mensyariatkan perkahwinan yang sah menerusi Surah An-Nisa' ayat 3 dan hadis Nabi yang menggalakkan golongan pemuda berkahwin.",
      "Tujuannya memelihara nasab keturunan, maruah dan kehormatan diri.",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.2",
  },
  {
    id: "iaf-m2-s3",
    title: "Menjaga Harta (Hifz al-Mal)",
    type: "TEXT",
    body: [
      "Allah mengharamkan riba kerana ia menindas dan menzalimi pihak yang berhutang.",
      "Gantian halal: Allah menghalalkan jual beli, pinjaman dan gadaian sebagaimana firman-Nya dalam Surah Al-Baqarah ayat 275.",
      "Konsep al-Badil al-Halal memastikan keperluan ekonomi manusia tetap dipenuhi secara adil.",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.2",
  },
  {
    id: "iaf-m2-s4",
    title: "Menjaga Akal (Hifz al-'Aql)",
    type: "TEXT",
    body: [
      "Allah mengharamkan minuman yang memabukkan seperti arak dalam Surah Al-Maidah ayat 90 kerana ia merosakkan akal.",
      "Gantian halal: Allah menghalalkan minuman yang bersih, lazat dan berkhasiat seperti jus buah-buahan (Surah Al-Maidah ayat 4).",
      "Islam menjaga kewarasan akal supaya manusia dapat berfikir dan membuat keputusan dengan baik.",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.2",
  },
  {
    id: "iaf-m2-s5",
    title: "Keadilan Sosio-Ekonomi",
    type: "TEXT",
    body: [
      "Allah melarang judi (al-Maysir), rasuah dan mencuri kerana ia menzalimi pihak lain dan mencetuskan permusuhan.",
      "Gantian halal: Allah mewajibkan zakat untuk membersihkan harta dan jiwa (Surah At-Taubah ayat 103).",
      "Allah juga menyuburkan amalan sedekah, hadiah, wakaf dan infak (Surah Al-Baqarah ayat 276).",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.3",
  },
  {
    id: "iaf-m2-s6",
    title: "Dalil Surah Ar-Rum 30:30",
    type: "QUOTE",
    body: [
      "Firman Allah SWT: “Maka hadapkanlah dirimu ke arah agama yang jauh dari kesesatan; (turutlah terus) agama Allah, iaitu agama yang Allah menciptakan manusia dalam keadaan bersedia secara semula jadi untuk menerimanya.”",
      "Imam Ibnu Kathir dan Imam At-Tabari mentafsirkan bahawa Fitrah Allah dalam ayat ini bermaksud agama Islam dan tauhid yang ditanamkan ke dalam jiwa hamba-Nya.",
      "Ayat ini menegaskan bahawa Islam ialah agama yang selari dengan kejadian asal manusia.",
    ],
    sourcePage: "Nota Modul 2",
    standard: "2.4",
  },
  {
    id: "iaf-m2-s7",
    title: "Rumusan Modul 2",
    type: "SUMMARY",
    body: [
      "Syariat Islam dibina selari dengan fitrah manusia yang sihat.",
      "Setiap larangan Allah digantikan dengan jalan keluar halal yang lebih baik dan suci.",
      "Lima Maqasid Syariah dipelihara: agama, nyawa, akal, keturunan dan harta.",
    ],
    sourcePage: "Rumusan Modul 2",
    standard: "2.5",
  },
];

const MODULE_2_QUIZ: Quiz = {
  id: "iaf-kuiz-modul-2",
  title: "Pengukuhan Modul 2 — Padanan",
  passingScore: 80,
  questions: [
    matching(
      "iaf-m2-q1-5",
      "Padankan konsep atau dalil di Ruang A dengan huraian yang tepat di Ruang B.",
      [
        {
          key: "1",
          text: "Tujuan pengharaman zina dalam Surah Al-Isra' ayat 32 dan pensyariatan perkahwinan.",
        },
        {
          key: "2",
          text: "Firman Allah SWT dalam Surah Al-Baqarah ayat 275 bagi menghindarkan penindasan ekonomi.",
        },
        {
          key: "3",
          text: "Tujuan pengharaman arak (Surah Al-Maidah: 90) dan penghalalan minuman berkhasiat (Tayyibat).",
        },
        {
          key: "4",
          text: "Gantian halal bagi menggantikan perbuatan judi, rasuah dan mencuri.",
        },
        {
          key: "5",
          text: "Tafsiran Imam At-Tabari dan Ibnu Kathir mengenai ungkapan Fitrah Allah dalam Surah Ar-Rum ayat 30.",
        },
      ],
      [
        { key: "A", text: "Menghalalkan jual beli dan mengharamkan riba." },
        { key: "B", text: "Agama Islam dan tauhid yang ditanamkan ke dalam jiwa manusia." },
        { key: "C", text: "Memelihara nasab keturunan dan maruah (Hifz al-Nasl)." },
        { key: "D", text: "Mewajibkan zakat serta menggalakkan sedekah, hadiah, wakaf dan infak." },
        { key: "E", text: "Memelihara kewarasan akal manusia (Hifz al-'Aql)." },
      ],
      { "1": "C", "2": "A", "3": "E", "4": "D", "5": "B" },
      "1-C: menjaga keturunan; 2-A: jual beli halal, riba haram; 3-E: menjaga akal; 4-D: zakat dan sedekah; 5-B: fitrah Allah ialah Islam dan tauhid.",
    ),
  ],
};

/* ------------------------------------------------------------------ */
/* Modul 3                                                             */
/* ------------------------------------------------------------------ */

const MODULE_3_SLIDES: Slide[] = [
  {
    id: "iaf-m3-s1",
    title: "Surah Ali 'Imran 3:19",
    type: "QUOTE",
    narration:
      "Selamat kembali ke Modul Ketiga. Dalam modul ini, kita akan menghayati gabungan dalil naqli dan dalil aqli yang membuktikan bahawa hanya Islam satu-satunya agama yang benar, sempurna, dan diterima di sisi Allah Subhanahu wa Taala.",
    body: [
      "Firman Allah SWT: “Sesungguhnya agama (yang benar dan diredhai) di sisi Allah ialah Islam.”",
      "Ayat ini menegaskan bahawa hanya Islam agama yang benar dan diterima di sisi Allah.",
      "Kebenaran Islam bukan sekadar dakwaan, tetapi disokong oleh dalil naqli dan dalil aqli.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.1",
  },
  {
    id: "iaf-m3-s2",
    title: "Surah Al-Maidah 5:3",
    type: "QUOTE",
    body: [
      "Firman Allah SWT: “Pada hari ini, Aku telah sempurnakan bagi kamu agama kamu, dan Aku telah cukupkan nikmat-Ku kepada kamu, dan Aku telah redha Islam itu sebagai agama kamu.”",
      "Imam Ibnu Kathir dan Imam Al-Baghawi menjelaskan bahawa kerana agama ini telah disempurnakan, manusia tidak lagi memerlukan nabi atau kitab lain selepas Al-Quran.",
      "Kesempurnaan Islam mencakupi seluruh aspek kehidupan manusia.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.1",
  },
  {
    id: "iaf-m3-s3",
    title: "Surah Ali 'Imran 3:85",
    type: "QUOTE",
    body: [
      "Firman Allah SWT: “Dan sesiapa yang mencari agama selain agama Islam, maka tidak akan diterima daripadanya, dan dia pada hari akhirat kelak daripada orang-orang yang rugi.”",
      "Imam At-Tabari menegaskan bahawa tiada sebarang amalan daripada agama lain akan diterima sekiranya seseorang itu menolak Islam.",
      "Ayat ini menjadi peringatan supaya manusia berpegang teguh dengan agama Allah.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.1",
  },
  {
    id: "iaf-m3-s4",
    title: "Hadis Kerasulan Sejagat",
    type: "QUOTE",
    body: [
      "Rasulullah SAW bersabda: “Sesiapa yang mendengar tentang perutusan Nabi Muhammad SAW tetapi mati tanpa beriman dengannya, pasti menjadi penghuni neraka.” (Riwayat Muslim)",
      "Hadis ini menunjukkan kerasulan Nabi Muhammad SAW bersifat sejagat untuk seluruh umat manusia.",
      "Kedatangan baginda memansuhkan syariat terdahulu dan mewajibkan manusia mengikut perundangan Ilahi yang paling sempurna.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.2",
  },
  {
    id: "iaf-m3-s5",
    title: "Dalil Aqli: Kemurnian Tauhid (Tanzih)",
    type: "TEXT",
    body: [
      "Tanzih bermaksud menyucikan Allah daripada sebarang sekutu, anak atau sifat kekurangan makhluk.",
      "Konsep tauhid yang murni membuktikan kebenaran Islam kerana ia tidak menyamakan Allah dengan makhluk.",
      "Kemurnian akidah ini membebaskan manusia daripada penyembahan kepada selain Allah.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.3",
  },
  {
    id: "iaf-m3-s6",
    title: "Dalil Aqli: Mukjizat Al-Quran",
    type: "TEXT",
    body: [
      "Al-Quran kekal terpelihara perkataan demi perkataan sejak lebih 1400 tahun lalu.",
      "Ia bebas daripada sebarang perubahan tangan manusia (tahrif), berbeza dengan kitab-kitab terdahulu.",
      "Kemukjizatan Al-Quran menjadi hujah akal yang kuat tentang kebenaran Islam.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.3",
  },
  {
    id: "iaf-m3-s7",
    title: "Dalil Aqli: Syariat Komprehensif",
    type: "TEXT",
    body: [
      "Syariat Islam sesuai diamalkan oleh semua bangsa, di semua tempat dan zaman.",
      "Ia memenuhi keperluan dunia dan akhirat serta memansuhkan syariat terdahulu melalui kedatangan nabi terakhir.",
      "Kesempurnaan dan keluasan syariat membuktikan Islam agama yang benar.",
    ],
    sourcePage: "Nota Modul 3",
    standard: "3.3",
  },
  {
    id: "iaf-m3-s8",
    title: "Rumusan Modul 3",
    type: "SUMMARY",
    body: [
      "Hanya Islam agama yang benar, sempurna dan diredhai Allah.",
      "Dalil naqli: Ali 'Imran 3:19, Al-Maidah 5:3, Ali 'Imran 3:85 dan hadis riwayat Muslim.",
      "Dalil aqli: Tanzih, kemukjizatan Al-Quran dan syariat yang komprehensif.",
    ],
    sourcePage: "Rumusan Modul 3",
    standard: "3.4",
  },
];

const MODULE_3_QUIZ: Quiz = {
  id: "iaf-kuiz-modul-3",
  title: "Pengukuhan Modul 3 — Betul atau Salah",
  passingScore: 80,
  questions: [
    trueFalse(
      "iaf-m3-q1",
      "Berdasarkan tafsir Imam Ibnu Kathir terhadap Surah Al-Maidah ayat 3, kesempurnaan Islam bermaksud umat manusia tidak lagi memerlukan nabi atau kitab baharu selepas Al-Quran.",
      "BETUL",
      "Islam telah disempurnakan, maka tidak ada nabi atau kitab baharu selepas Al-Quran.",
    ),
    trueFalse(
      "iaf-m3-q2",
      "Surah Ali 'Imran ayat 85 menjelaskan bahawa amalan kebajikan orang yang menolak Islam tetap diterima untuk menyelamatkannya di akhirat.",
      "SALAH",
      "Amalan orang yang menolak Islam tertolak dan mereka tergolong dalam kalangan orang yang rugi.",
    ),
    trueFalse(
      "iaf-m3-q3",
      "Menurut Imam An-Nawawi berdasarkan hadis riwayat Muslim, seruan kerasulan Nabi Muhammad SAW bersifat sejagat untuk seluruh umat manusia dan telah memansuhkan syariat terdahulu.",
      "BETUL",
      "Kerasulan Nabi Muhammad SAW bersifat sejagat dan memansuhkan syariat terdahulu.",
    ),
    trueFalse(
      "iaf-m3-q4",
      "Salah satu hujah akal kebenaran Islam ialah mukjizat Al-Quran yang kekal terpelihara daripada sebarang perubahan tangan manusia (tahrif).",
      "BETUL",
      "Al-Quran terpelihara daripada tahrif dan menjadi hujah akal kebenaran Islam.",
    ),
    trueFalse(
      "iaf-m3-q5",
      "Konsep Tanzih dalam akidah Islam bermaksud menyamakan sifat Allah SWT dengan sifat kelemahan jasmani makhluk.",
      "SALAH",
      "Tanzih bermaksud menyucikan Allah daripada sebarang sifat kekurangan, anak, sekutu atau kelemahan makhluk.",
    ),
  ],
};

/* ------------------------------------------------------------------ */
/* Modul 4                                                             */
/* ------------------------------------------------------------------ */

const MODULE_4_SLIDES: Slide[] = [
  {
    id: "iaf-m4-s1",
    title: "Rabbaniyyah (Ketuhanan)",
    type: "TEXT",
    narration:
      "Tahniah kerana telah tiba ke Modul Keempat, iaitu modul terakhir bagi kursus ini. Dalam modul ini, kita akan mendalami lima ciri utama keistimewaan Islam sebagai agama fitrah sebagaimana dihuraikan dalam buku teks serta kupasan ulama kontemporari seperti Doktor Yusuf Al-Qaradawi dalam karyanya Al-Khasais Al-Ammah li Al-Islam.",
    body: [
      "Islam bersumberkan wahyu Allah SWT iaitu Al-Quran dan hadis (Surah As-Sajdah: 2).",
      "Matlamat akhir seluruh ibadah dan kehidupan manusia ialah keredhaan Allah semata-mata (Surah Al-An'am: 162).",
      "Sifat ini memelihara syariat daripada kecacatan rekaan hawa nafsu manusia.",
    ],
    sourcePage: "Nota Modul 4",
    standard: "4.1",
  },
  {
    id: "iaf-m4-s2",
    title: "Syumuliyyah (Lengkap)",
    type: "TEXT",
    body: [
      "Islam ialah sistem hidup menyeluruh (Nizam Kamil) yang memenuhi semua keperluan manusia.",
      "Ia merangkumi hubungan dengan Allah, sesama manusia dan alam (Surah An-Nahl: 89).",
      "Islam bukan sekadar ritual di masjid, tetapi mengatur adab peribadi, ekonomi, perundangan dan pentadbiran negara.",
    ],
    sourcePage: "Nota Modul 4",
    standard: "4.1",
  },
  {
    id: "iaf-m4-s3",
    title: "Waqi'iyyah (Realistik)",
    type: "TEXT",
    body: [
      "Islam praktikal dan sesuai diamalkan di semua tempat dan zaman.",
      "Ia mengiktiraf kekuatan dan kelemahan manusia serta menyediakan keringanan (rukhsah) ketika kesempitan (Surah Al-Baqarah: 185 & 286).",
      "Allah menghendaki kemudahan bagi manusia dan tidak menghendaki kesukaran.",
    ],
    sourcePage: "Nota Modul 4",
    standard: "4.1",
  },
  {
    id: "iaf-m4-s4",
    title: "'Alamiyyah (Sejagat)",
    type: "TEXT",
    body: [
      "Islam sesuai diamalkan oleh semua bangsa, warna kulit dan budaya tanpa diskriminasi perkauman.",
      "Perutusan Nabi Muhammad SAW ialah rahmat bagi sekalian alam (Surah Al-Anbiya': 107 & Surah Saba': 28).",
      "Ukuran kemuliaan manusia di sisi Allah ialah ketakwaan, bukan bangsa atau warna kulit.",
    ],
    sourcePage: "Nota Modul 4",
    standard: "4.1",
  },
  {
    id: "iaf-m4-s5",
    title: "Ukhrawiyyah (Akhirat)",
    type: "TEXT",
    body: [
      "Islam menuntut umatnya mencari kebahagiaan negeri akhirat tanpa melupakan bahagian kenikmatan di dunia (Surah Al-Qasas: 77).",
      "Islam menjaga kesejahteraan jasmani di dunia dan membina kesedaran rohani untuk kebahagiaan abadi di akhirat.",
      "Keseimbangan dunia dan akhirat menjamin kejujuran dan kebahagiaan hidup.",
    ],
    sourcePage: "Nota Modul 4",
    standard: "4.1",
  },
  {
    id: "iaf-m4-s6",
    title: "Rumusan Modul 4",
    type: "SUMMARY",
    body: [
      "Lima ciri keistimewaan Islam: Rabbaniyyah, Syumuliyyah, Waqi'iyyah, 'Alamiyyah dan Ukhrawiyyah.",
      "Setiap ciri menunjukkan Islam selari dengan fitrah manusia dan sesuai sepanjang zaman.",
      "Islam ialah agama yang lengkap, realistik, sejagat dan berorientasikan akhirat.",
    ],
    sourcePage: "Rumusan Modul 4",
    standard: "4.2",
  },
];

const MODULE_4_QUIZ: Quiz = {
  id: "iaf-kuiz-modul-4",
  title: "Pengukuhan Modul 4 — Objektif",
  passingScore: 80,
  questions: [
    mcq(
      "iaf-m4-q1",
      "Apakah ciri Islam yang disokong oleh Surah Al-An'am ayat 162 bahawa sumber hukum dan matlamat hidup manusia hanyalah berpaksikan wahyu serta keredhaan Allah SWT?",
      [
        "Rabbaniyyah (Ketuhanan)",
        "Syumuliyyah (Lengkap)",
        "Waqi'iyyah (Realistik)",
        "'Alamiyyah (Sejagat)",
      ],
      "A",
      "Rabbaniyyah bermaksud Islam bersumberkan wahyu dan matlamatnya keredhaan Allah.",
    ),
    mcq(
      "iaf-m4-q2",
      "Apakah ciri Islam yang menghapuskan diskriminasi perkauman selari dengan perutusan Rasulullah SAW sebagai Rahmatan lil 'Alamin (Surah Al-Anbiya': 107)?",
      [
        "Rabbaniyyah (Ketuhanan)",
        "'Alamiyyah (Sejagat)",
        "Syumuliyyah (Lengkap)",
        "Ukhrawiyyah (Akhirat)",
      ],
      "B",
      "'Alamiyyah menunjukkan Islam sesuai untuk semua bangsa tanpa diskriminasi.",
    ),
    mcq(
      "iaf-m4-q3",
      "Apakah ciri Islam yang membuktikan syariat ini ialah satu sistem hidup menyeluruh (Nizam Kamil) merangkumi adab peribadi hingga pentadbiran negara (Surah An-Nahl: 89)?",
      [
        "Waqi'iyyah (Realistik)",
        "Ukhrawiyyah (Akhirat)",
        "Syumuliyyah (Lengkap)",
        "Rabbaniyyah (Ketuhanan)",
      ],
      "C",
      "Syumuliyyah bermaksud Islam lengkap dan menyeluruh dalam semua aspek kehidupan.",
    ),
    mcq(
      "iaf-m4-q4",
      "Apakah ciri Islam yang menghubungkan amalan dunia dengan pembalasan akhirat sebagaimana firman Allah dalam Surah Al-Qasas ayat 77?",
      [
        "Ukhrawiyyah (Akhirat)",
        "Rabbaniyyah (Ketuhanan)",
        "'Alamiyyah (Sejagat)",
        "Waqi'iyyah (Realistik)",
      ],
      "A",
      "Ukhrawiyyah menekankan keseimbangan dunia dan akhirat serta pembalasan akhirat.",
    ),
    mcq(
      "iaf-m4-q5",
      "Apakah ciri Islam yang mengiktiraf kelemahan manusia dengan menyediakan prinsip kemudahan dan keringanan (rukhsah) berdasarkan Surah Al-Baqarah ayat 185?",
      [
        "Syumuliyyah (Lengkap)",
        "Waqi'iyyah (Realistik)",
        "Rabbaniyyah (Ketuhanan)",
        "Ukhrawiyyah (Akhirat)",
      ],
      "B",
      "Waqi'iyyah bersifat realistik dan menyediakan rukhsah ketika kesempitan.",
    ),
  ],
};

/* ------------------------------------------------------------------ */
/* Modul                                                               */
/* ------------------------------------------------------------------ */

export const IAF_MODULES: Module[] = [
  {
    id: "iaf-modul-1",
    num: "Modul 1",
    title: "Maksud Islam Agama Fitrah dan Keperluan Beragama",
    description:
      "Memahami maksud Islam sebagai agama fitrah, perjanjian asali, hadis kelahiran fitrah dan bukti keperluan manusia terhadap agama.",
    order: 1,
    estimatedMinutes: 25,
    slides: MODULE_1_SLIDES,
    quiz: MODULE_1_QUIZ,
  },
  {
    id: "iaf-modul-2",
    num: "Modul 2",
    title: "Islam Agama yang Benar dan Sesuai dengan Fitrah",
    description:
      "Meneliti lima Maqasid Syariah dan konsep al-Badil al-Halal dalam menjaga keturunan, harta, akal serta keadilan sosio-ekonomi.",
    order: 2,
    estimatedMinutes: 30,
    slides: MODULE_2_SLIDES,
    quiz: MODULE_2_QUIZ,
  },
  {
    id: "iaf-modul-3",
    num: "Modul 3",
    title: "Islam Agama yang Benar dan Diredhai Allah SWT",
    description:
      "Menghayati dalil naqli dan dalil aqli yang membuktikan hanya Islam agama yang benar, sempurna dan diredhai Allah.",
    order: 3,
    estimatedMinutes: 30,
    slides: MODULE_3_SLIDES,
    quiz: MODULE_3_QUIZ,
  },
  {
    id: "iaf-modul-4",
    num: "Modul 4",
    title: "Ciri-Ciri Islam sebagai Agama Fitrah",
    description:
      "Mendalami lima ciri keistimewaan Islam: Rabbaniyyah, Syumuliyyah, Waqi'iyyah, 'Alamiyyah dan Ukhrawiyyah.",
    order: 4,
    estimatedMinutes: 25,
    slides: MODULE_4_SLIDES,
    quiz: MODULE_4_QUIZ,
  },
];

/* ------------------------------------------------------------------ */
/* Pentaksiran akhir                                                   */
/* ------------------------------------------------------------------ */

export const IAF_FINAL_QUIZ: Quiz = {
  id: "iaf-pentaksiran-akhir",
  title: "Pentaksiran Akhir — Islam Agama Fitrah",
  passingScore: 0,
  questions: [
    mcq(
      "iaf-final-q1",
      "Berdasarkan Surah Al-A'raf ayat 172, bilakah roh manusia telah membuat perjanjian asali (Misaq) mengakui Allah SWT sebagai Tuhan?",
      [
        "Selepas mencapai umur baligh di dunia",
        "Sejak berada di alam arwah",
        "Ketika berlakunya peristiwa Hijrah",
        "Semasa berada di padang Mahsyar",
      ],
      "B",
      "Perjanjian asali berlaku di alam arwah sebelum manusia dilahirkan ke dunia.",
    ),
    mcq(
      "iaf-final-q2",
      "Apakah maksud perumpamaan “anak binatang yang lahir sempurna tanpa telinga yang terpotong” dalam hadis riwayat Bukhari dan Muslim mengenai fitrah kelahiran?",
      [
        "Manusia dilahirkan tanpa sebarang kecenderungan kepada kebenaran",
        "Fitrah asal manusia lahir dalam keadaan suci mentauhidkan Allah sebelum diubah oleh pengaruh ibu bapa dan persekitaran",
        "Agama seseorang manusia tidak boleh berubah walaupun dididik dengan ajaran syirik",
        "Hanya haiwan ternakan yang kekal berada di atas landasan fitrah",
      ],
      "B",
      "Fitrah asal manusia ialah suci dan mentauhidkan Allah; pengaruh ibu bapa dan persekitaran boleh mengubahnya.",
    ),
    mcq(
      "iaf-final-q3",
      "Seorang musafir diberikan kelonggaran (rukhsah) untuk memendekkan solat dan berbuka puasa ketika menghadapi kesukaran perjalanan berdasarkan prinsip “Allah menghendaki kemudahan bagi kamu” (Surah Al-Baqarah: 185). Situasi ini mempraktikkan ciri Islam yang bersifat:",
      [
        "Waqi'iyyah (Realistik)",
        "'Alamiyyah (Sejagat)",
        "Rabbaniyyah (Ketuhanan)",
        "Ukhrawiyyah (Akhirat)",
      ],
      "A",
      "Waqi'iyyah menunjukkan Islam realistik dan menyediakan rukhsah ketika kesempitan.",
    ),
    mcq(
      "iaf-final-q4",
      "Analisiskan kaitan antara pengharaman judi (al-Maysir) dalam Surah Al-Maidah ayat 90 dengan pensyariatan zakat dalam Surah At-Taubah ayat 103 dari sudut Maqasid Syariah.",
      [
        "Judi mengayakan semua pihak secara adil, manakala zakat mengurangkan harta perniagaan",
        "Judi menzalimi pihak yang kalah dan mencetuskan permusuhan, manakala zakat menyucikan jiwa daripada sifat tamak serta membina jaringan bantuan sosial yang harmoni",
        "Kedua-duanya bertujuan menjaga nasab keturunan (Hifz al-Nasl) semata-mata",
        "Pengharaman judi tidak mempunyai sebarang gantian halal dalam sistem ekonomi Islam",
      ],
      "B",
      "Judi menzalimi dan mencetuskan permusuhan; zakat menyucikan jiwa dan membina keadilan sosial.",
    ),
    mcq(
      "iaf-final-q5",
      "Seseorang berpendapat bahawa semua agama di dunia hari ini adalah sama rata kebenarannya di sisi Tuhan selagi penganutnya berbuat baik sesama manusia. Nilaikan pendapat ini berdasarkan Surah Ali 'Imran ayat 85 dan huraian Imam At-Tabari.",
      [
        "Pendapat itu tepat kerana Allah menerima semua bentuk ibadah tanpa mengira akidah",
        "Pendapat itu tertolak kerana sesiapa yang mencari agama selain Islam selepas perutusan Nabi Muhammad SAW tidak akan diterima amalannya dan tergolong dalam kalangan orang yang rugi di akhirat",
        "Pendapat itu boleh diterima sekiranya individu tersebut tidak pernah melakukan jenayah",
        "Pendapat itu selari dengan konsep Rabbaniyyah dalam syariat Islam",
      ],
      "B",
      "Surah Ali 'Imran 3:85 menegaskan agama selain Islam tidak diterima selepas perutusan Nabi Muhammad SAW.",
    ),
    mcq(
      "iaf-final-q6",
      "Anda diminta merangka satu modul bimbingan remaja bertemakan “Keseimbangan Dunia dan Akhirat” berpandukan Surah Al-Qasas ayat 77 (Ukhrawiyyah). Manakah antara rumusan aktiviti berikut yang paling menepati kehendak ayat tersebut?",
      [
        "Meninggalkan pelajaran akademik dan pekerjaan dunia sepenuhnya untuk berzikir sepanjang masa di dalam bilik",
        "Mengejar kekayaan dunia dengan apa-apa cara sekalipun dan hanya bertaubat apabila sudah tua",
        "Berusaha cemerlang dalam pelajaran dan kesihatan jasmani di dunia sambil menjaga ibadah, akhlak, serta keikhlasan demi meraih ganjaran akhirat",
        "Mengasingkan urusan agama daripada urusan pergaulan harian di sekolah",
      ],
      "C",
      "Ukhrawiyyah menuntut keseimbangan usaha dunia dan akhirat, bukan meninggalkan salah satu.",
    ),
    trueFalse(
      "iaf-final-q7",
      "Dalam karya Al-Khasa'is al-'Ammah li al-Islam, Dr. Yusuf Al-Qaradawi menghuraikan bahawa Rabbaniyyah merangkumi sumber wahyu daripada Allah (Rabbaniyyat al-Masdar) dan matlamat mencari keredhaan-Nya (Rabbaniyyat al-Ghayah).",
      "BETUL",
      "Rabbaniyyah merangkumi sumber wahyu dan matlamat keredhaan Allah.",
    ),
    trueFalse(
      "iaf-final-q8",
      "Syariat Islam diturunkan untuk mematikan terus naluri semula jadi manusia seperti keinginan berkahwin dan mencari harta kekayaan.",
      "SALAH",
      "Syariat tidak mematikan fitrah, sebaliknya mengatur, menyucikan dan menyediakan saluran alternatif yang halal.",
    ),
    trueFalse(
      "iaf-final-q9",
      "Berbeza dengan kitab-kitab terdahulu yang terdedah kepada pengubahan tangan manusia (tahrif), mukjizat Al-Quran kekal terpelihara secara autentik menjadi hujah akal kebenaran Islam.",
      "BETUL",
      "Al-Quran terpelihara daripada tahrif dan menjadi hujah akal kebenaran Islam.",
    ),
    trueFalse(
      "iaf-final-q10",
      "Sikap taksub perkauman yang merendahkan bangsa lain adalah bercanggah sama sekali dengan ciri 'Alamiyyah dalam ajaran Islam.",
      "BETUL",
      "'Alamiyyah menghapuskan diskriminasi perkauman dan menjadikan ketakwaan sebagai ukuran kemuliaan.",
    ),
    matching(
      "iaf-final-q11-14",
      "Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.",
      [
        {
          key: "11",
          text: "Konsep akidah Islam yang menyucikan Allah SWT daripada sebarang sekutu, anak atau sifat kekurangan makhluk.",
        },
        {
          key: "12",
          text: "Istilah bagi saluran alternatif yang baik dan suci yang disediakan oleh Allah bagi menggantikan perkara yang diharamkan.",
        },
        {
          key: "13",
          text: "Prinsip Maqasid Syariah yang dipelihara apabila seseorang Muslim menjauhi minuman beralkohol dan memilih jus buah-buahan yang halal.",
        },
        {
          key: "14",
          text: "Ciri keistimewaan Islam apabila Al-Quran menjelaskan panduan menyeluruh merangkumi ibadah, muamalat, kekeluargaan dan kenegaraan (Surah An-Nahl: 89).",
        },
      ],
      [
        { key: "P", text: "Hifz al-'Aql (Memelihara Akal)" },
        { key: "Q", text: "Syumuliyyah (Lengkap dan Menyeluruh)" },
        { key: "R", text: "Tanzih" },
        { key: "S", text: "Al-Badil al-Halal (Gantian Halal)" },
      ],
      { "11": "R", "12": "S", "13": "P", "14": "Q" },
      "11-R: Tanzih; 12-S: al-Badil al-Halal; 13-P: Hifz al-'Aql; 14-Q: Syumuliyyah.",
    ),
    fillBlank(
      "iaf-final-q15",
      "Dalil Al-Quran yang mengisytiharkan bahawa Allah SWT telah menyempurnakan agama Islam, mencukupkan nikmat-Nya dan meredhai Islam sebagai agama umat manusia ialah {{blank}}.",
      "Surah Al-Maidah ayat 3",
      [
        "Surah Al-Maidah ayat 3",
        "sedekah",
        "ketakwaan",
        "Surah Ar-Rum ayat 30",
        "riba",
        "keturunan",
      ],
      "Surah Al-Maidah ayat 3 menyatakan kesempurnaan agama dan keredhaan Islam sebagai agama.",
    ),
    fillBlank(
      "iaf-final-q16",
      "Dalam Surah Al-Baqarah ayat 276, Allah SWT menegaskan bahawa Dia melenyapkan keberkatan harta hasil {{blank}} dan menyuburkan keberkatan amalan sedekah.",
      "riba",
      [
        "Surah Al-Maidah ayat 3",
        "sedekah",
        "ketakwaan",
        "Surah Ar-Rum ayat 30",
        "riba",
        "keturunan",
      ],
      "Allah melenyapkan keberkatan riba dan menyuburkan keberkatan sedekah.",
    ),
    fillBlank(
      "iaf-final-q17",
      "Selari dengan prinsip 'Alamiyyah yang menghapuskan diskriminasi warna kulit dan bangsa, ukuran kemuliaan seseorang manusia di sisi Allah SWT hanyalah berasaskan {{blank}}.",
      "ketakwaan",
      [
        "Surah Al-Maidah ayat 3",
        "sedekah",
        "ketakwaan",
        "Surah Ar-Rum ayat 30",
        "riba",
        "keturunan",
      ],
      "'Alamiyyah menjadikan ketakwaan sebagai ukuran kemuliaan, bukan bangsa atau warna kulit.",
    ),
    mcq(
      "iaf-final-q18",
      "Bandingkan bagaimana hujah fitrah dalaman manusia (pandangan Ibnu Taymiyyah) dan bukti sejarah tamadun membuktikan bahawa manusia tidak boleh hidup tanpa agama. Pilih huraian yang paling tepat.",
      [
        "Fitrah manusia pada asalnya membenci sebarang peraturan Tuhan, manakala sejarah membuktikan rumah ibadat hanya dibina untuk tujuan pelancongan semata-mata.",
        "Fitrah jiwa manusia bersifat aktif memerlukan tempat bergantung dan memohon perlindungan Tuhan terutamanya ketika ditimpa musibah, manakala bukti sejarah pula menunjukkan kewujudan binaan rumah ibadat dalam setiap kota tamadun manusia.",
        "Fitrah manusia dilahirkan sebagai kertas kosong yang neutral tanpa sebarang pengakuan roh, manakala sejarah membuktikan agama hanya diperlukan oleh masyarakat kuno.",
        "Fitrah manusia hanya memerlukan agama ketika usia tua, manakala rumah ibadat dibina semata-mata untuk tujuan politik dan pentadbiran negara.",
      ],
      "B",
      "Fitrah manusia mencari Tuhan terutamanya ketika musibah, dan sejarah menunjukkan rumah ibadat dibina dalam setiap tamadun.",
    ),
    mcq(
      "iaf-final-q19",
      "“Allah tidak mengharamkan ke atas hamba-Nya sesuatu perkara melainkan Dia telah menggantikannya dengan perkara halal yang lebih baik, lebih suci, dan mencukupi keperluan fitrah mereka.” (Ibnu Al-Qayyim). Pilih penilaian hujah yang paling tepat bagi membuktikan kebenaran kaedah di atas dalam kehidupan masyarakat hari ini.",
      [
        "Benar, kerana setiap kali syariat menutup pintu kemudaratan seperti pengharaman zina dan riba demi menjaga keturunan serta mengelakkan penindasan, Islam membuka pintu kebaikan yang bermaruah dan adil iaitu perkahwinan yang sah serta urusan jual beli patuh syariah.",
        "Kurang tepat, kerana pengharaman arak dan judi menyebabkan manusia kehilangan sumber hiburan dan cara cepat menjadi kaya tanpa sebarang alternatif lain.",
        "Benar, kerana umat Islam dibenarkan menghalalkan perkara haram pada bila-bila masa mengikut kehendak hawa nafsu masyarakat moden.",
        "Benar, kerana setiap larangan dalam Islam hanya bersifat sementara dan boleh dikecualikan mengikut keselesaan individu tanpa syarat.",
      ],
      "A",
      "Setiap larangan syariat disertai gantian halal yang lebih baik, seperti perkahwinan dan jual beli patuh syariah.",
    ),
    mcq(
      "iaf-final-q20",
      "Sebagai seorang pemimpin pelajar di sekolah yang berbilang kaum, pilih satu pelan tindakan dakwah bil-hal (melalui contoh teladan) yang paling berkesan untuk menonjolkan keindahan ciri Syumuliyyah, 'Alamiyyah dan Ukhrawiyyah Islam kepada rakan-rakan.",
      [
        "Hanya bergaul dan membantu rakan sebangsa sahaja serta mengabaikan kebersihan kelas kerana menganggap Islam hanya tertumpu kepada ibadah solat di surau.",
        "Menunjukkan akhlak mulia, jujur dalam peperiksaan kerana yakin dengan pembalasan akhirat (Ukhrawiyyah), menjaga kebersihan dan disiplin diri secara menyeluruh (Syumuliyyah), serta menghormati dan menyantuni semua rakan tanpa mengira bangsa dengan penuh kebajikan ('Alamiyyah).",
        "Memaksa rakan bukan Islam mengikuti kelas ibadah secara keras tanpa menunjukkan sebarang contoh tingkah laku yang baik dalam pergaulan seharian.",
        "Mengadakan ceramah agama secara paksa kepada semua rakan tanpa mengira agama dan mengabaikan contoh teladan dalam kehidupan harian.",
      ],
      "B",
      "Dakwah bil-hal menonjolkan akhlak, kejujuran, kebersihan dan penghormatan kepada semua rakan tanpa paksaan.",
    ),
  ],
};
