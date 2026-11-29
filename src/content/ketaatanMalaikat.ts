/**
 * Kandungan visual SPOC Ketaatan Malaikat (Pendidikan Islam Tingkatan 2).
 *
 * Setiap kad dipaparkan sebagai satu imej 2:3 yang telah siap dengan teks.
 * `sentence` disimpan untuk audio TTS, transkrip dan alt text — bukan untuk
 * dipaparkan semula di atas imej.
 *
 * Ayat Al-Quran dan hadis di bawah telah disemak dengan sumber sahih:
 * - Al-Baqarah 2:177, Al-Tahrim 66:6, Qaf 50:18 — AlQuran Cloud (Uthmani)
 * - Sahih Muslim 8 — hadis Jibril
 * - Sunan Al-Tirmizi 2685 — hadis Abu Umamah Al-Bahili
 */

export type VisualCardKind = "TEXT" | "QUOTE" | "SUMMARY" | "ACTIVITY";

export interface VisualCardData {
  id: string;
  title: string;
  sentence: string;
  image: string;
  imageAlt: string;
  kind: VisualCardKind;
  source?: string;
  arabic?: string;
  translation?: string;
  /** Teks penuh untuk transkrip / pembaca skrin. */
  transcript?: string;
}

export interface VisualModuleData {
  id: string;
  num: string;
  title: string;
  description: string;
  coverImage: string;
  coverAlt: string;
  cards: VisualCardData[];
}

const IMAGE_ROOT = "images/courses/ketaatan-malaikat";

export const KETAATAN_MALAIKAT_MODULES: VisualModuleData[] = [
  {
    id: "t2-modul-1",
    num: "Modul 1",
    title: "Pengertian & Dalil Kewajipan Beriman kepada Malaikat",
    description:
      "Mengenali maksud beriman kepada malaikat serta dalil naqli daripada Al-Quran dan hadis.",
    coverImage: `${IMAGE_ROOT}/m1-cover.webp`,
    coverAlt:
      "Kad muka Modul 1: gerbang zamrud yang terbuka kepada cahaya fajar dan tanglung tembaga.",
    cards: [
      {
        id: "m1-k1",
        title: "Makhluk daripada Cahaya",
        sentence: "Malaikat diciptakan daripada cahaya dan sentiasa taat kepada Allah.",
        image: `${IMAGE_ROOT}/m1-k1.webp`,
        imageAlt:
          "Kad visual Modul 1: prisma kaca dan tanglung tembaga memancarkan corak bintang lapan penjuru. Malaikat diciptakan daripada cahaya dan sentiasa taat kepada Allah.",
        kind: "TEXT",
        source: "Nota Modul 1",
        transcript:
          "Beriman kepada malaikat bermaksud yakin bahawa malaikat ialah makhluk Allah yang dijadikan daripada cahaya. Mereka sentiasa mentaati perintah Allah dan tidak pernah melanggar larangan-Nya. Keimanan kepada malaikat ialah salah satu daripada rukun iman.",
      },
      {
        id: "m1-k2",
        title: "Dalil Al-Quran",
        sentence: "Surah Al-Baqarah 2:177 menegaskan iman kepada malaikat.",
        image: `${IMAGE_ROOT}/m1-k2.webp`,
        imageAlt:
          "Kad visual Modul 1: manuskrip terbuka di atas rehal kayu, pena tembaga dan gerbang zamrud. Surah Al-Baqarah 2:177 menegaskan iman kepada malaikat.",
        kind: "QUOTE",
        source: "Surah Al-Baqarah 2:177",
        arabic:
          "لَّيْسَ ٱلْبِرَّ أَن تُوَلُّوا۟ وُجُوهَكُمْ قِبَلَ ٱلْمَشْرِقِ وَٱلْمَغْرِبِ وَلَٰكِنَّ ٱلْبِرَّ مَنْ ءَامَنَ بِٱللَّهِ وَٱلْيَوْمِ ٱلْءَاخِرِ وَٱلْمَلَٰٓئِكَةِ وَٱلْكِتَٰبِ",
        translation:
          "Bukanlah kebajikan itu sekadar menghadapkan muka ke timur dan barat, tetapi kebajikan ialah beriman kepada Allah, hari akhirat, malaikat dan kitab.",
        transcript:
          "Firman Allah dalam Surah Al-Baqarah ayat 177 menegaskan bahawa kebajikan yang sebenar termasuk beriman kepada Allah, hari akhirat, malaikat dan kitab.",
      },
      {
        id: "m1-k3",
        title: "Dalil Hadis",
        sentence: "Hadis riwayat Muslim menegaskan rukun iman kepada malaikat.",
        image: `${IMAGE_ROOT}/m1-k3.webp`,
        imageAlt:
          "Kad visual Modul 1: manuskrip hadis berkulit kulit dengan lampu minyak tembaga. Hadis riwayat Muslim menegaskan rukun iman kepada malaikat.",
        kind: "QUOTE",
        source: "Sahih Muslim 8",
        arabic:
          "أَنْ تُؤْمِنَ بِاللَّهِ، وَمَلَائِكَتِهِ، وَكُتُبِهِ، وَرُسُلِهِ، وَالْيَوْمِ الْآخِرِ، وَتُؤْمِنَ بِالْقَدَرِ خَيْرِهِ وَشَرِّهِ.",
        translation:
          "Hendaklah kamu beriman kepada Allah, malaikat, kitab, para rasul dan hari akhirat, serta beriman dengan ketentuan Allah yang baik dan buruk.",
        transcript:
          "Dalam hadis riwayat Muslim daripada Umar bin Al-Khattab RA, Rasulullah SAW menjelaskan bahawa iman ialah beriman kepada Allah, malaikat, kitab, para rasul, hari akhirat, serta ketentuan Allah yang baik dan buruk.",
      },
      {
        id: "m1-k4",
        title: "600 Sayap",
        sentence: "Nabi SAW melihat Jibril AS dengan 600 sayap.",
        image: `${IMAGE_ROOT}/m1-k4.webp`,
        imageAlt:
          "Kad visual Modul 1: langit malam dengan bintang terang dan ratusan jalur cahaya seperti sayap. Nabi SAW melihat Jibril AS dengan 600 sayap.",
        kind: "TEXT",
        source: "Muttafaqun 'Alaih",
        transcript:
          "Ibnu Mas'ud RA meriwayatkan bahawa Nabi Muhammad SAW pernah melihat Malaikat Jibril AS dalam rupa bentuknya yang asal dengan 600 sayap.",
      },
      {
        id: "m1-k5",
        title: "Uji Kefahaman",
        sentence: "Selesaikan pengukuhan Modul 1 sebelum meneruskan.",
        image: `${IMAGE_ROOT}/m1-k5.webp`,
        imageAlt:
          "Kad visual Modul 1: laluan batu melalui taman Islam menuju gerbang bercahaya. Selesaikan pengukuhan Modul 1 sebelum meneruskan.",
        kind: "SUMMARY",
        source: "Pengukuhan Modul 1",
        transcript:
          "Anda telah mempelajari maksud beriman kepada malaikat serta dalil Al-Quran dan hadis. Selesaikan latihan pengukuhan Modul 1 sebelum meneruskan ke Modul 2.",
      },
    ],
  },
  {
    id: "t2-modul-2",
    num: "Modul 2",
    title: "Nama & Tugas Malaikat",
    description:
      "Mengenali sepuluh malaikat utama, tugas khusus mereka dan tugas-tugas lain para malaikat.",
    coverImage: `${IMAGE_ROOT}/m2-cover.webp`,
    coverAlt:
      "Kad muka Modul 2: sepuluh tanglung tembaga tergantung di langit zamrud dengan siluet masjid.",
    cards: [
      {
        id: "m2-k1",
        title: "Empat Malaikat Utama",
        sentence: "Jibril, Mikail, Israfil dan Izrail.",
        image: `${IMAGE_ROOT}/m2-k1.webp`,
        imageAlt:
          "Kad visual Modul 2: empat panel simbolik untuk Jibril, Mikail, Israfil dan Izrail.",
        kind: "TEXT",
        source: "Nota Modul 2",
        transcript:
          "Jibril menyampaikan wahyu kepada para rasul. Mikail mengurus rezeki, menurunkan hujan dan menumbuhkan tanaman. Israfil meniup sangkakala. Malakul Maut atau Izrail mencabut nyawa semua makhluk yang bernyawa.",
      },
      {
        id: "m2-k2",
        title: "Pencatat Amalan",
        sentence: "Raqib mencatat kebaikan, Atid mencatat keburukan.",
        image: `${IMAGE_ROOT}/m2-k2.webp`,
        imageAlt:
          "Kad visual Modul 2: dua buku catatan, pena emas dan pena gelap serta neraca tembaga. Raqib mencatat kebaikan, Atid mencatat keburukan.",
        kind: "TEXT",
        source: "Nota Modul 2",
        transcript:
          "Malaikat Raqib mencatat amalan baik manusia, manakala Malaikat Atid mencatat amalan jahat manusia.",
      },
      {
        id: "m2-k3",
        title: "Penjaga & Penyoal",
        sentence: "Munkar, Nakir, Ridhwan dan Malik.",
        image: `${IMAGE_ROOT}/m2-k3.webp`,
        imageAlt:
          "Kad visual Modul 2: tiga gerbang simbolik — gerbang barzakh, gerbang taman dan gerbang besi.",
        kind: "TEXT",
        source: "Nota Modul 2",
        transcript:
          "Malaikat Munkar dan Nakir menyoal orang yang telah meninggal dunia di alam barzakh. Malaikat Ridhwan menjaga syurga dan Malaikat Malik menjaga neraka.",
      },
      {
        id: "m2-k4",
        title: "Tugas-Tugas Lain",
        sentence: "Bertasbih, menanggung Arasy dan mendoakan kebaikan.",
        image: `${IMAGE_ROOT}/m2-k4.webp`,
        imageAlt:
          "Kad visual Modul 2: tasbih kayu, cahaya berbentuk Arasy, tanglung hati dan sayap cahaya di atas buku.",
        kind: "TEXT",
        source: "Nota Modul 2",
        transcript:
          "Para malaikat juga sentiasa bertasbih kepada Allah, menanggung Arasy, membisikkan kebaikan ke dalam hati manusia, menghamparkan sayap kepada orang yang menuntut ilmu, serta mendoakan kesejahteraan dan keampunan kepada orang Islam yang taat.",
      },
      {
        id: "m2-k5",
        title: "Dalil Al-Tirmizi",
        sentence: "Seluruh makhluk mendoakan pengajar kebaikan.",
        image: `${IMAGE_ROOT}/m2-k5.webp`,
        imageAlt:
          "Kad visual Modul 2: guru di hadapan kelas, semut di sarang dan ikan di lautan dihubungkan cahaya emas.",
        kind: "QUOTE",
        source: "Sunan Al-Tirmizi 2685",
        arabic:
          "إِنَّ اللَّهَ وَمَلَائِكَتَهُ وَأَهْلَ السَّمَاوَاتِ وَالْأَرَضِينَ حَتَّى النَّمْلَةَ فِي جُحْرِهَا وَحَتَّى الْحُوتَ لَيُصَلُّونَ عَلَى مُعَلِّمِ النَّاسِ الْخَيْرَ.",
        translation:
          "Sesungguhnya Allah, para malaikat-Nya dan penduduk langit dan bumi, sehingga semut di dalam sarang dan ikan di lautan, semuanya mendoakan kebaikan bagi orang yang mengajarkan kebaikan kepada manusia.",
        transcript:
          "Hadis riwayat Al-Tirmizi daripada Abu Umamah Al-Bahili RA menjelaskan bahawa Allah, para malaikat dan seluruh penduduk langit dan bumi mendoakan kebaikan kepada orang yang mengajarkan kebaikan kepada manusia.",
      },
    ],
  },
  {
    id: "t2-modul-3",
    num: "Modul 3",
    title: "Perbezaan antara Malaikat dengan Manusia",
    description:
      "Membandingkan malaikat dan manusia dari aspek fizikal, sifat dan tanggungjawab.",
    coverImage: `${IMAGE_ROOT}/m3-cover.webp`,
    coverAlt:
      "Kad muka Modul 3: komposisi terbelah antara cahaya zamrud dan tanah liat, dengan garisan emas.",
    cards: [
      {
        id: "m3-k1",
        title: "Aspek Fizikal",
        sentence: "Cahaya dan sayap berbanding tanah, air mani dan jantina.",
        image: `${IMAGE_ROOT}/m3-k1.webp`,
        imageAlt:
          "Kad visual Modul 3: cahaya dan zarah berkilau di kiri, tanah liat dan siluet manusia di kanan.",
        kind: "TEXT",
        source: "Nota Modul 3",
        transcript:
          "Malaikat diciptakan daripada cahaya, tidak berjantina dan memiliki sayap. Manusia diciptakan daripada tanah dan air mani, berjantina serta tidak mempunyai sayap.",
      },
      {
        id: "m3-k2",
        title: "Aspek Sifat",
        sentence: "Tidak bernafsu, tidak makan dan tidak mati.",
        image: `${IMAGE_ROOT}/m3-k2.webp`,
        imageAlt:
          "Kad visual Modul 3: cawan dan kurma yang tidak disentuh di kiri, roti dan air di kanan.",
        kind: "TEXT",
        source: "Nota Modul 3",
        transcript:
          "Malaikat tidak bernafsu, tidak makan dan minum, tidak mati sehingga hari kiamat serta sentiasa taat kepada Allah. Manusia mempunyai nafsu, makan dan minum, akan merasai kematian, serta ada yang taat dan ada yang ingkar.",
      },
      {
        id: "m3-k3",
        title: "Aspek Tanggungjawab",
        sentence: "Malaikat tanpa pahala, manusia menerima pahala dan dosa.",
        image: `${IMAGE_ROOT}/m3-k3.webp`,
        imageAlt:
          "Kad visual Modul 3: dua buku catatan, satu dengan bulu putih dan satu dengan syiling emas serta batu gelap.",
        kind: "TEXT",
        source: "Nota Modul 3",
        transcript:
          "Malaikat menjalankan tanggungjawab yang diperintahkan Allah tanpa mendapat balasan pahala. Manusia pula menerima balasan pahala bagi setiap kebaikan dan dosa bagi setiap kejahatan.",
      },
      {
        id: "m3-k4",
        title: "Dalil Al-Tahrim",
        sentence: "Malaikat penjaga neraka tidak menderhaka kepada Allah.",
        image: `${IMAGE_ROOT}/m3-k4.webp`,
        imageAlt:
          "Kad visual Modul 3: gerbang besi dengan bara api dan bentuk perisai geometri, manuskrip Al-Quran di hadapan.",
        kind: "QUOTE",
        source: "Surah Al-Tahrim 66:6",
        arabic:
          "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ قُوٓا۟ أَنفُسَكُمْ وَأَهْلِيكُمْ نَارًۭا وَقُودُهَا ٱلنَّاسُ وَٱلْحِجَارَةُ عَلَيْهَا مَلَٰٓئِكَةٌ غِلَاظٌۭ شِدَادٌۭ لَّا يَعْصُونَ ٱللَّهَ مَآ أَمَرَهُمْ وَيَفْعَلُونَ مَا يُؤْمَرُونَ",
        translation:
          "Wahai orang yang beriman, peliharalah diri dan keluarga kamu daripada api neraka yang bahan bakarnya manusia dan batu. Neraka itu dijaga oleh malaikat yang keras dan kasar, mereka tidak menderhaka kepada Allah dalam segala yang diperintahkan dan tetap melakukan segala yang diperintahkan.",
        transcript:
          "Surah Al-Tahrim ayat 6 menjelaskan bahawa malaikat penjaga neraka bersifat keras dan kasar serta tidak pernah menderhaka kepada Allah. Mereka sentiasa melaksanakan segala yang diperintahkan.",
      },
      {
        id: "m3-k5",
        title: "Ketaatan Mutlak",
        sentence: "Segala perintah Allah dilaksanakan tanpa bantahan.",
        image: `${IMAGE_ROOT}/m3-k5.webp`,
        imageAlt:
          "Kad visual Modul 3: corak geometri Islam sempurna yang memancar daripada satu titik cahaya emas.",
        kind: "SUMMARY",
        source: "Rumusan Modul 3",
        transcript:
          "Ketaatan malaikat kepada Allah bersifat mutlak. Segala perintah dilaksanakan tanpa bantahan, berbeza dengan manusia yang diberi pilihan dan akan dihisab.",
      },
    ],
  },
  {
    id: "t2-modul-4",
    num: "Modul 4",
    title: "Hikmah Beriman kepada Malaikat",
    description:
      "Menghayati lima hikmah beriman kepada malaikat dan mengamalkannya dalam kehidupan harian.",
    coverImage: `${IMAGE_ROOT}/m4-cover.webp`,
    coverAlt:
      "Kad muka Modul 4: taman berbentuk hati dengan lima pancaran cahaya emas di bawah gerbang ukiran.",
    cards: [
      {
        id: "m4-k1",
        title: "Lima Hikmah",
        sentence: "Iman, amal soleh, gerun, waspada dan peribadi sejati.",
        image: `${IMAGE_ROOT}/m4-k1.webp`,
        imageAlt:
          "Kad visual Modul 4: lima medali bercahaya mengelilingi hati di tengah — bintang, anak benih, perisai, mata dan siluet.",
        kind: "TEXT",
        source: "Nota Modul 4",
        transcript:
          "Lima hikmah beriman kepada malaikat ialah meningkatkan keimanan kepada Allah, menggalakkan amal soleh, menambahkan rasa gerun untuk melakukan keburukan, menjadikan seseorang sentiasa berwaspada, dan membentuk peribadi Muslim yang sejati.",
      },
      {
        id: "m4-k2",
        title: "Dalil Surah Qaf",
        sentence: "Setiap perkataan dicatat oleh malaikat pengawas.",
        image: `${IMAGE_ROOT}/m4-k2.webp`,
        imageAlt:
          "Kad visual Modul 4: meja pelajar dari atas dengan buku, telefon dan pena bercahaya yang menulis di udara.",
        kind: "QUOTE",
        source: "Surah Qaf 50:18",
        arabic: "مَّا يَلْفِظُ مِن قَوْلٍ إِلَّا لَدَيْهِ رَقِيبٌ عَتِيدٌۭ",
        translation:
          "Tidak ada sebarang perkataan yang dilafazkan melainkan ada di sisinya malaikat pengawas yang sentiasa sedia menerima dan menulisnya.",
        transcript:
          "Surah Qaf ayat 18 menegaskan bahawa setiap perkataan yang dilafazkan dicatat oleh malaikat pengawas yang sentiasa sedia.",
      },
      {
        id: "m4-k3",
        title: "Doa Kitab Amalan",
        sentence: "Memohon kitab amalan di tangan kanan.",
        image: `${IMAGE_ROOT}/m4-k3.webp`,
        imageAlt:
          "Kad visual Modul 4: siluet seseorang berdoa di atas sejadah, kitab amalan bercahaya di tangan kanan dan tingkap gerbang fajar.",
        kind: "TEXT",
        source: "Doa harian",
        transcript:
          "Doa yang digalakkan: Ya Allah, berikanlah kitab amalanku di tangan kananku, dan jauhilah aku daripada menerima kitab amalanku dengan tangan kiriku. Ya Arhamar Rahimin.",
      },
      {
        id: "m4-k4",
        title: "Amalan Harian",
        sentence: "Jaga lisan, lakukan kebaikan dan berwaspada.",
        image: `${IMAGE_ROOT}/m4-k4.webp`,
        imageAlt:
          "Kad visual Modul 4: pelajar dari belakang berjalan di koridor sekolah menuju pintu bercahaya.",
        kind: "TEXT",
        source: "Penghayatan",
        transcript:
          "Penghayatan terhadap keimanan kepada malaikat boleh dilakukan dengan menjaga lisan, melakukan kebaikan, membantu rakan, jujur dalam ujian dan sentiasa berwaspada dalam setiap tindakan.",
      },
      {
        id: "m4-k5",
        title: "Tamat Kursus",
        sentence: "Selesaikan pentaksiran akhir dan dapatkan sijil.",
        image: `${IMAGE_ROOT}/m4-k5.webp`,
        imageAlt:
          "Kad visual Modul 4: gerbang Islam terbuka kepada ufuk cerah, sijil dan pena tembaga di atas pelantar.",
        kind: "SUMMARY",
        source: "Pentaksiran Akhir",
        transcript:
          "Anda telah menamatkan empat modul Ketaatan Malaikat. Selesaikan pentaksiran akhir untuk melengkapkan kursus dan mendapatkan sijil.",
      },
    ],
  },
];

export function getVisualModule(id: string): VisualModuleData | undefined {
  return KETAATAN_MALAIKAT_MODULES.find((m) => m.id === id);
}

export function getVisualCard(moduleId: string, cardId: string): VisualCardData | undefined {
  return getVisualModule(moduleId)?.cards.find((c) => c.id === cardId);
}
