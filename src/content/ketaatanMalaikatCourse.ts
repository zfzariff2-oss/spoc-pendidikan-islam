/**
 * Kandungan kursus SPOC Ketaatan Malaikat (Pendidikan Islam Tingkatan 2).
 *
 * Nota/slaid diambil daripada KETAATAN_MALAIKAT_MODULES (imej 2:3), manakala
 * kuiz di bawah mengekalkan format asal:
 *   - Modul 1: isi tempat kosong berpandu
 *   - Modul 2: padanan
 *   - Modul 3: betul / salah
 *   - Modul 4: subjektif pendek (disemak guru)
 *   - Pentaksiran akhir: MCQ, betul/salah, padanan, isi tempat kosong dan
 *     soalan struktur/KBAT (disemak guru)
 */

import type { Module, Question, Quiz, Slide } from "./course.ts";
import {
  KETAATAN_MALAIKAT_MODULES,
  type VisualCardData,
  type VisualModuleData,
} from "./ketaatanMalaikat.ts";

export const T2_COURSE = {
  id: "ketaatan-malaikat",
  title: "Ketaatan Malaikat",
  subtitle: "Pendidikan Islam Tingkatan 2",
  description:
    "Kursus SPOC interaktif tentang ketaatan malaikat: pengertian dan dalil, nama dan tugas, perbezaan dengan manusia, serta hikmah beriman kepada malaikat.",
  classPrefix: "2",
  certificateTemplate: "sijil-template-ketaatan-malaikat.png",
  certificateMode: "FIELDS",
} as const;

function toSlide(card: VisualCardData): Slide {
  return {
    id: card.id,
    title: card.title,
    type:
      card.kind === "QUOTE"
        ? "QUOTE"
        : card.kind === "SUMMARY"
          ? "SUMMARY"
          : card.kind === "ACTIVITY"
            ? "ACTIVITY"
            : "TEXT",
    body: [card.sentence],
    arabic: card.arabic,
    sourcePage: card.source,
    image: card.image,
    imageAlt: card.imageAlt,
    narration: card.transcript ?? card.sentence,
  };
}

function toModule(data: VisualModuleData, quiz: Quiz): Module {
  return {
    id: data.id,
    num: data.num,
    title: data.title,
    description: data.description,
    order: Number(data.id.match(/(\d+)$/)?.[1] ?? 1),
    estimatedMinutes: 25,
    slides: data.cards.map(toSlide),
    quiz,
    coverImage: data.coverImage,
    coverAlt: data.coverAlt,
  };
}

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

function subjective(
  id: string,
  question: string,
  maxPoints: number,
  rubric: string[],
  modelAnswer: string,
): Question {
  return {
    id,
    type: "SUBJECTIVE",
    question,
    optionA: "",
    optionB: "",
    optionC: "",
    optionD: "",
    maxPoints,
    points: maxPoints,
    subQuestionCount: 1,
    rubric,
    modelAnswer,
    explanation: "Jawapan ini akan disemak oleh guru.",
  };
}

/* ------------------------------------------------------------------ */
/* Kuiz modul                                                          */
/* ------------------------------------------------------------------ */

const MODULE_1_QUIZ: Quiz = {
  id: "t2-kuiz-modul-1",
  title: "Pengukuhan Modul 1 — Isi Tempat Kosong",
  passingScore: 80,
  questions: [
    fillBlank(
      "t2-m1-q1",
      "Beriman kepada malaikat bermaksud yakin bahawa malaikat merupakan makhluk Allah SWT yang dijadikan daripada {{blank}}.",
      "cahaya",
      ["600", "perintah", "cahaya", "Umar bin Al-Khattab RA", "malaikat", "tanah", "400"],
      "Malaikat diciptakan daripada cahaya.",
    ),
    fillBlank(
      "t2-m1-q2",
      "Para malaikat sentiasa mentaati segala {{blank}} Allah SWT dan tidak pernah melanggar larangan-Nya.",
      "perintah",
      ["600", "perintah", "cahaya", "Umar bin Al-Khattab RA", "malaikat", "tanah", "400"],
      "Para malaikat sentiasa mentaati perintah Allah SWT.",
    ),
    fillBlank(
      "t2-m1-q3",
      "Dalam Surah Al-Baqarah ayat 177, Allah SWT menegaskan bahawa kebajikan yang sebenar ialah beriman kepada Allah, hari akhirat, {{blank}}, dan kitab.",
      "malaikat",
      ["600", "perintah", "cahaya", "Umar bin Al-Khattab RA", "malaikat", "tanah", "400"],
      "Surah Al-Baqarah 2:177 menyebut iman kepada Allah, hari akhirat, malaikat dan kitab.",
    ),
    fillBlank(
      "t2-m1-q4",
      "Hadis mengenai rukun iman yang ditanya oleh Malaikat Jibril AS kepada Rasulullah SAW diriwayatkan oleh sahabat baginda iaitu {{blank}}.",
      "Umar bin Al-Khattab RA",
      ["600", "perintah", "cahaya", "Umar bin Al-Khattab RA", "malaikat", "tanah", "400"],
      "Hadis Jibril diriwayatkan daripada Umar bin Al-Khattab RA.",
    ),
    fillBlank(
      "t2-m1-q5",
      "Menurut riwayat Ibnu Mas'ud RA, Rasulullah SAW pernah melihat Malaikat Jibril AS memiliki sebanyak {{blank}} sayap.",
      "600",
      ["600", "perintah", "cahaya", "Umar bin Al-Khattab RA", "malaikat", "tanah", "400"],
      "Nabi SAW melihat Jibril AS dengan 600 sayap.",
    ),
  ],
};

const MODULE_2_QUIZ: Quiz = {
  id: "t2-kuiz-modul-2",
  title: "Pengukuhan Modul 2 — Padanan",
  passingScore: 80,
  questions: [
    matching(
      "t2-m2-q1",
      "Padankan nama malaikat di Ruang A dengan tugasnya yang tepat di Ruang B.",
      [
        { key: "1", text: "Mikail" },
        { key: "2", text: "Atid" },
        { key: "3", text: "Israfil" },
        { key: "4", text: "Munkar dan Nakir" },
        { key: "5", text: "Malik" },
      ],
      [
        { key: "A", text: "Meniup sangkakala" },
        { key: "B", text: "Menjaga neraka" },
        { key: "C", text: "Mengurus rezeki, menurunkan hujan dan menumbuhkan tanaman" },
        { key: "D", text: "Menyoal orang yang telah meninggal dunia" },
        { key: "E", text: "Mencatat amalan jahat manusia" },
      ],
      { "1": "C", "2": "E", "3": "A", "4": "D", "5": "B" },
      "Mikail mengurus rezeki; Atid mencatat amalan jahat; Israfil meniup sangkakala; Munkar dan Nakir menyoal di alam barzakh; Malik menjaga neraka.",
    ),
  ],
};

const MODULE_3_QUIZ: Quiz = {
  id: "t2-kuiz-modul-3",
  title: "Pengukuhan Modul 3 — Betul atau Salah",
  passingScore: 80,
  questions: [
    trueFalse(
      "t2-m3-q1",
      "Malaikat dicipta daripada cahaya manakala manusia dicipta daripada tanah dan air mani.",
      "BETUL",
      "Malaikat dicipta daripada cahaya; manusia daripada tanah dan air mani.",
    ),
    trueFalse(
      "t2-m3-q2",
      "Para malaikat mempunyai jantina tertentu dan saling berkahwin seperti manusia.",
      "SALAH",
      "Malaikat tidak berjantina dan tidak bernafsu untuk berkahwin.",
    ),
    trueFalse(
      "t2-m3-q3",
      "Malaikat tidak makan, tidak minum dan tidak akan mati sehinggalah tiba hari kiamat.",
      "BETUL",
      "Malaikat tidak makan, tidak minum dan tidak mati sehingga hari kiamat.",
    ),
    trueFalse(
      "t2-m3-q4",
      "Setiap kali malaikat melaksanakan tugas yang diperintahkan oleh Allah SWT, mereka akan dikurniakan ganjaran pahala yang berlipat ganda.",
      "SALAH",
      "Malaikat menjalankan tanggungjawab tanpa mendapat balasan pahala.",
    ),
    trueFalse(
      "t2-m3-q5",
      "Berdasarkan Surah Al-Tahrim ayat 6, malaikat penjaga neraka bersifat keras kasar layanannya dan tidak pernah menderhaka kepada perintah Allah SWT.",
      "BETUL",
      "Surah Al-Tahrim 66:6 menyatakan malaikat penjaga neraka tidak menderhaka kepada Allah.",
    ),
  ],
};

const MODULE_4_QUIZ: Quiz = {
  id: "t2-kuiz-modul-4",
  title: "Pengukuhan Modul 4 — Soalan Objektif",
  passingScore: 80,
  questions: [
    mcq(
      "t2-m4-q1",
      "Mengapakah beriman kepada malaikat dapat meningkatkan keimanan seseorang kepada Allah SWT?",
      [
        "Kerana malaikat boleh dilihat dengan mata kasar setiap hari.",
        "Kerana malaikat ialah makhluk Allah yang diciptakan daripada cahaya, menunjukkan kekuasaan Allah mencipta makhluk ghaib.",
        "Kerana malaikat menjadikan manusia lebih hebat daripada Allah.",
        "Kerana malaikat hanya wujud dalam cerita dongeng.",
      ],
      "B",
      "Menyedari kehebatan kekuasaan Allah yang menciptakan makhluk ghaib seperti malaikat.",
    ),
    mcq(
      "t2-m4-q2",
      "Bagaimanakah keyakinan terhadap tugas Malaikat Raqib dan Atid dapat membentuk sikap berwaspada dalam diri seorang pelajar?",
      [
        "Pelajar akan berani melakukan kesalahan kerana malaikat tidak mencatat.",
        "Pelajar hanya perlu berhati-hati ketika berada di hadapan guru.",
        "Pelajar akan berhati-hati dalam percakapan dan perbuatan kerana yakin setiap amalan dicatat dan akan dihisab.",
        "Pelajar akan mengabaikan amalan baik kerana tiada ganjaran.",
      ],
      "C",
      "Raqib mencatat kebaikan dan Atid mencatat keburukan; semua akan dihisab.",
    ),
    mcq(
      "t2-m4-q3",
      "Pilih terjemahan Surah Qaf ayat 18 yang menjelaskan tentang pengawasan malaikat.",
      [
        "Malaikat hanya mengawasi perbuatan yang dilakukan di tempat terbuka.",
        "Setiap manusia bebas berkata apa sahaja tanpa sebarang catatan.",
        "Malaikat pengawas hanya mencatat amalan pada bulan Ramadan.",
        "Tidak ada sebarang perkataan yang dilafazkan melainkan ada di sisinya malaikat pengawas yang sentiasa sedia.",
      ],
      "D",
      "Surah Qaf 50:18 menegaskan setiap perkataan dicatat oleh malaikat pengawas.",
    ),
    mcq(
      "t2-m4-q4",
      "Pilih dua hikmah beriman kepada malaikat yang berkait rapat dengan pembentukan akhlak dan peribadi Muslim.",
      [
        "Menjadikan seseorang berani melakukan maksiat dan meninggalkan solat.",
        "Menggalakkan amal soleh dan menambahkan rasa gerun untuk melakukan keburukan.",
        "Menyebabkan seseorang hanya mementingkan diri sendiri.",
        "Menjadikan seseorang percaya bahawa amalan tidak akan dihisab.",
      ],
      "B",
      "Hikmah beriman kepada malaikat termasuk menggalakkan amal soleh dan menambahkan rasa gerun untuk berbuat jahat.",
    ),
    mcq(
      "t2-m4-q5",
      "Pilih doa yang digalakkan untuk diamalkan oleh umat Islam berkaitan buku catatan amalan pada hari akhirat.",
      [
        "Ya Allah, jadikanlah kitab amalanku di tangan kiriku.",
        "Ya Allah, janganlah Engkau mencatat amalanku.",
        "Ya Allah, berikanlah kitab amalanku di tangan kananku, dan jauhilah aku daripada menerima kitab amalanku dengan tangan kiriku. Ya Arhamar Rahimin.",
        "Ya Allah, berikanlah kitab amalanku kepada orang lain.",
      ],
      "C",
      "Doa memohon kitab amalan di tangan kanan dan dijauhkan daripada tangan kiri.",
    ),
  ],
};

export const T2_MODULES: Module[] = [
  toModule(KETAATAN_MALAIKAT_MODULES[0], MODULE_1_QUIZ),
  toModule(KETAATAN_MALAIKAT_MODULES[1], MODULE_2_QUIZ),
  toModule(KETAATAN_MALAIKAT_MODULES[2], MODULE_3_QUIZ),
  toModule(KETAATAN_MALAIKAT_MODULES[3], MODULE_4_QUIZ),
];

/* ------------------------------------------------------------------ */
/* Pentaksiran akhir                                                   */
/* ------------------------------------------------------------------ */

export const T2_FINAL_QUIZ: Quiz = {
  id: "t2-pentaksiran-akhir",
  title: "Pentaksiran Akhir — Ketaatan Malaikat",
  passingScore: 0,
  questions: [
    mcq(
      "t2-final-q1",
      "Apakah bahan kejadian malaikat yang wajib diyakini oleh setiap Muslim?",
      ["Api yang menyala-nyala", "Tanah liat yang kering", "Cahaya", "Air yang mengalir"],
      "C",
      "Malaikat diciptakan daripada cahaya.",
    ),
    mcq(
      "t2-final-q2",
      "Pilih pernyataan yang tepat mengenai tugas Malaikat Mikail.",
      [
        "Menyampaikan wahyu daripada Allah SWT kepada para nabi dan rasul",
        "Mengurus rezeki, menurunkan hujan dan menumbuhkan tanaman",
        "Meniup sangkakala apabila diperintahkan oleh Allah SWT",
        "Mencabut nyawa semua makhluk yang bernyawa apabila tiba ajalnya",
      ],
      "B",
      "Mikail bertugas mengurus rezeki, menurunkan hujan dan menumbuhkan tanaman.",
    ),
    mcq(
      "t2-final-q3",
      "Ahmad sedang tekun mengulang kaji pelajaran di perpustakaan untuk menghadapi peperiksaan. Berdasarkan nota mengenai tugas-tugas lain malaikat, apakah penghormatan yang diberikan oleh para malaikat kepada Ahmad?",
      [
        "Malaikat menghamparkan sayap kepada Ahmad yang sedang menuntut ilmu",
        "Malaikat menurunkan hujan lebat di kawasan sekolah Ahmad",
        "Malaikat mencatat perbuatan Ahmad sebagai dosa kecil",
        "Malaikat menyoal Ahmad tentang tujuan beliau belajar",
      ],
      "A",
      "Para malaikat menghamparkan sayap kepada orang yang menuntut ilmu.",
    ),
    mcq(
      "t2-final-q4",
      "Perhatikan situasi berikut. Situasi P: Ali menyebarkan berita palsu tentang rakan sekelasnya di kumpulan sembang media sosial. Situasi Q: Aminah membantu gurunya mengangkat buku-buku latihan ke bilik guru dengan ikhlas. Berdasarkan tugas malaikat, analisiskan malaikat manakah yang bertanggungjawab mencatat tindakan bagi kedua-dua situasi tersebut.",
      [
        "Situasi P dicatat oleh Raqib, manakala Situasi Q dicatat oleh Atid",
        "Situasi P dicatat oleh Atid, manakala Situasi Q dicatat oleh Raqib",
        "Kedua-dua situasi dicatat oleh Malaikat Munkar dan Nakir",
        "Kedua-dua situasi dicatat oleh Malaikat Ridhwan",
      ],
      "B",
      "Atid mencatat amalan jahat (Situasi P) dan Raqib mencatat amalan baik (Situasi Q).",
    ),
    mcq(
      "t2-final-q5",
      "Seseorang yang benar-benar beriman kepada malaikat tidak akan berani melakukan rasuah atau menipu walaupun ketika berada di dalam bilik yang tertutup seorang diri. Nilaikan kebenaran pernyataan di atas berdasarkan hikmah beriman kepada malaikat.",
      [
        "Tidak tepat kerana malaikat hanya mencatat amalan yang dilakukan di tempat terbuka",
        "Tepat kerana dia yakin setiap perbuatannya sentiasa diawasi dan dicatat oleh malaikat untuk dihisab di akhirat",
        "Tidak tepat kerana malaikat tidak dapat melihat perbuatan di dalam bilik yang tertutup",
        "Tepat kerana dia takut malaikat akan terus mencabut nyawanya pada waktu itu juga",
      ],
      "B",
      "Keimanan kepada malaikat menimbulkan kesedaran bahawa setiap perbuatan diawasi dan akan dihisab.",
    ),
    mcq(
      "t2-final-q6",
      "Anda diminta menghasilkan satu kempen kesedaran di sekolah bertemakan “Lisan Terpelihara, Catatan Sejahtera” berpandukan Surah Qaf ayat 18. Apakah intipati mesej utama yang paling sesuai dijadikan slogan kempen tersebut?",
      [
        "“Bercakaplah sesuka hati selagi tiada manusia yang mendengarnya”",
        "“Setiap lafaz diperhatikan Raqib dan Atid, pilihlah kata yang mengundang pahala”",
        "“Malaikat hanya menulis perbuatan fizikal dan mengabaikan percakapan”",
        "“Gunakan media sosial untuk mengkritik sesiapa sahaja tanpa batasan”",
      ],
      "B",
      "Surah Qaf 50:18 menegaskan setiap perkataan dicatat oleh malaikat pengawas.",
    ),
    trueFalse(
      "t2-final-q7",
      "Berdasarkan hadis riwayat Ibnu Mas'ud RA, Nabi Muhammad SAW pernah melihat Malaikat Jibril AS mempunyai sebanyak 600 sayap.",
      "BETUL",
      "Hadis riwayat Ibnu Mas'ud RA menyebut 600 sayap.",
    ),
    trueFalse(
      "t2-final-q8",
      "Malaikat Malik bertugas menjaga pintu syurga manakala Malaikat Ridhwan bertugas menjaga pintu neraka.",
      "SALAH",
      "Malaikat Ridhwan menjaga syurga, manakala Malaikat Malik menjaga neraka.",
    ),
    trueFalse(
      "t2-final-q9",
      "Persamaan antara malaikat dan manusia ialah kedua-duanya merupakan makhluk ciptaan Allah SWT, namun perbezaannya ialah malaikat tidak mempunyai nafsu makan dan minum manakala manusia memilikinya.",
      "BETUL",
      "Kedua-duanya makhluk Allah; malaikat tidak bernafsu, manusia bernafsu.",
    ),
    trueFalse(
      "t2-final-q10",
      "Seorang pendakwah atau guru yang mengajarkan ilmu kebaikan kepada masyarakat akan didoakan oleh Allah SWT, para malaikat serta seluruh makhluk di langit dan di bumi.",
      "BETUL",
      "Hadis Al-Tirmizi 2685 menyatakan seluruh makhluk mendoakan pengajar kebaikan.",
    ),
    matching(
      "t2-final-q11-14",
      "Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.",
      [
        {
          key: "11",
          text: "Malaikat yang bertanggungjawab mencabut nyawa semua makhluk yang bernyawa.",
        },
        {
          key: "12",
          text: "Dalil Al-Quran yang menyatakan bahawa neraka dijaga oleh malaikat yang keras kasar dan tidak pernah menderhaka kepada Allah SWT.",
        },
        {
          key: "13",
          text: "Tindakan malaikat yang mendorong hati seseorang pelajar untuk bersedekah kepada rakannya yang kesusahan.",
        },
        {
          key: "14",
          text: "Aspek perbezaan antara malaikat yang menjalankan tugas tanpa pahala dengan manusia yang mendapat pahala dan dosa.",
        },
      ],
      [
        { key: "W", text: "Aspek Tanggungjawab" },
        { key: "X", text: "Malakul Maut (Izrail)" },
        { key: "Y", text: "Membisikkan kebaikan ke hati manusia" },
        { key: "Z", text: "Surah Al-Tahrim ayat 6" },
      ],
      { "11": "X", "12": "Z", "13": "Y", "14": "W" },
      "11-X: Izrail mencabut nyawa; 12-Z: Surah Al-Tahrim 66:6; 13-Y: malaikat membisikkan kebaikan; 14-W: aspek tanggungjawab.",
    ),
    fillBlank(
      "t2-final-q15",
      "Malaikat yang bertugas menyoal orang yang telah meninggal dunia di dalam kubur ialah {{blank}}.",
      "Munkar dan Nakir",
      ["Munkar dan Nakir", "mati", "kanan", "Raqib dan Atid", "kiri", "tidur"],
      "Munkar dan Nakir menyoal di alam barzakh.",
    ),
    fillBlank(
      "t2-final-q16",
      "Dari segi sifat, para malaikat tidak akan {{blank}} sehinggalah berlakunya hari kiamat kelak.",
      "mati",
      ["Munkar dan Nakir", "mati", "kanan", "Raqib dan Atid", "kiri", "tidur"],
      "Malaikat tidak mati sehingga hari kiamat.",
    ),
    fillBlank(
      "t2-final-q17",
      "Apabila kita mengamalkan doa berkaitan catatan amalan, kita memohon agar Allah SWT memberikan kitab amalan kita di tangan {{blank}} dan menjauhkan kita daripada menerimanya dengan tangan kiri.",
      "kanan",
      ["Munkar dan Nakir", "mati", "kanan", "Raqib dan Atid", "kiri", "tidur"],
      "Doa memohon kitab amalan di tangan kanan.",
    ),
    mcq(
      "t2-final-q18",
      "Pilih pernyataan yang paling tepat tentang perbezaan antara Malaikat dengan Manusia dari aspek Fizikal dan Sifat.",
      [
        "Malaikat dicipta daripada tanah dan air mani, berjantina serta mempunyai nafsu; manusia dicipta daripada cahaya dan tidak berjantina.",
        "Malaikat dan manusia kedua-duanya dicipta daripada cahaya, tidak berjantina dan tidak makan.",
        "Malaikat mempunyai nafsu makan dan minum; manusia tidak makan dan tidak minum.",
        "Malaikat dicipta daripada cahaya, tidak berjantina dan tidak bernafsu; manusia dicipta daripada tanah dan air mani, berjantina serta mempunyai nafsu.",
      ],
      "D",
      "Malaikat: cahaya, tidak berjantina, tidak bernafsu. Manusia: tanah/air mani, berjantina, bernafsu.",
    ),
    mcq(
      "t2-final-q19",
      "“Keimanan yang teguh terhadap kewujudan malaikat mampu menjadi benteng utama dalam membendung gejala buli siber dan penyebaran fitnah dalam kalangan remaja hari ini.” Pilih hujah yang paling tepat menyokong pernyataan di atas.",
      [
        "Remaja bebas menyebarkan fitnah kerana malaikat hanya mencatat amalan di tempat terbuka.",
        "Remaja akan berasa gerun melakukan keburukan kerana yakin setiap perbuatan dicatat Atid dan akan dihisab, serta berwaspada dalam penulisan media sosial kerana malaikat pengawas sentiasa ada (Surah Qaf 18).",
        "Remaja tidak perlu bimbang tentang catatan amalan kerana semua kesalahan akan diampunkan tanpa syarat.",
        "Remaja hanya perlu menjaga lisan ketika berada di sekolah, bukan di media sosial.",
      ],
      "B",
      "Keimanan kepada malaikat menimbulkan rasa gerun dan berwaspada dalam setiap percakapan, termasuk di media sosial.",
    ),
    mcq(
      "t2-final-q20",
      "Sebagai murid yang menghayati peranan Malaikat Raqib dan Atid, pilih pelan tindakan harian yang paling tepat untuk memastikan catatan amalan dipenuhi kebaikan.",
      [
        "Pagi: tidur semula selepas azan; sekolah: membuli rakan agar disegani; malam: bermain telefon sehingga lewat malam.",
        "Pagi: meninggalkan solat; sekolah: meniru jawapan ujian; malam: menyebarkan berita palsu.",
        "Pagi: solat Subuh dan mendoakan ibu bapa serta guru; sekolah: menjaga tutur kata, membantu rakan dan jujur semasa ujian; malam: mengulang kaji, menghormati keluarga dan berdoa memohon kitab amalan di tangan kanan.",
        "Pagi: hanya berdoa tanpa berusaha; sekolah: mengabaikan pelajaran; malam: tidak menghormati ibu bapa.",
      ],
      "C",
      "Pelan terbaik merangkumi ibadah, akhlak di sekolah dan amalan baik pada waktu malam.",
    ),
  ],
};
