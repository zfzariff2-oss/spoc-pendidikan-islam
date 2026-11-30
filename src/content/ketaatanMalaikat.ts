/**
 * Kandungan visual SPOC Ketaatan Malaikat (Pendidikan Islam Tingkatan 2).
 *
 * Setiap kad dipaparkan sebagai satu imej 2:3 yang telah siap dengan teks.
 * `sentence` disimpan untuk audio TTS, transkrip dan alt text — bukan untuk
 * dipaparkan semula di atas imej.
 *
 * Ayat Al-Quran dan hadis di bawah telah disemak dengan sumber sahih:
 * - Al-Baqarah 2:177, 2:285; An-Nisa 4:136; At-Tahrim 66:6; Qaf 50:17-18;
 *   Al-Infitar 82:10-12; Ghafir 40:7; Al-Haqqah 69:17; Az-Zumar 39:75;
 *   As-Saffat 37:166 — AlQuran Cloud (Uthmani)
 * - Sahih Muslim 8, 7283, 432-433 — hadis Jibril dan asal kejadian malaikat
 * - Sahih Bukhari 4851, 6491 — 600 sayap dan catatan niat/amalan
 * - Sunan Al-Tirmizi 1072, 2685 — Munkar/Nakir dan hadis Abu Umamah Al-Bahili
 * - Sunan Ibn Majah 226, Sunan Abu Daud 3507 — malaikat dan penuntut ilmu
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
          "Assalamualaikum warahmatullahi wabarakatuh dan selamat datang ke Modul Pertama bagi tajuk Ketaatan Malaikat. Dalam modul ini, kita akan mempelajari pengertian beriman kepada malaikat, dalil kewajipannya, asal kejadian mereka, serta kehebatan rupa bentuk Malaikat Jibril Alaihissalam. Beriman kepada malaikat bermaksud kita yakin bahawa malaikat merupakan makhluk Allah Subhanahu wa Taala yang dijadikan daripada cahaya. Para malaikat sentiasa mentaati segala perintah Allah Subhanahu wa Taala dan tidak pernah sekali-kali melanggar larangan-Nya. Keimanan kepada malaikat merupakan salah satu daripada rukun iman yang wajib diyakini oleh setiap individu Muslim. Seterusnya, mengenai asal kejadian malaikat, mereka diciptakan daripada cahaya, berbeza daripada jin yang diciptakan daripada api dan manusia yang diciptakan daripada tanah. Hal ini berdasarkan hadis sahih riwayat Muslim daripada Ummul Mukminin Aisyah Radiallahuanha bahawa Rasulullah Sallallahu Alaihi Wasallam bersabda yang bermaksud, malaikat dijadikan daripada cahaya, jin dijadikan daripada lidah api, dan Nabi Adam dijadikan daripada apa yang telah disifatkan kepada kalian, iaitu tanah.",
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
          "Kewajipan beriman kepada malaikat ini dibuktikan melalui beberapa dalil daripada Al-Quran dan hadis sahih. Dalam Surah Al-Baqarah ayat 177, Allah Subhanahu wa Taala berfirman yang bermaksud, bukanlah perkara kebajikan itu hanya kamu menghadapkan muka ke pihak timur dan barat, tetapi kebajikan itu ialah berimannya seseorang kepada Allah, hari akhirat, malaikat, dan kitab. Selain itu, dalam Surah Al-Baqarah ayat 285, Allah menegaskan bahawa Rasulullah Sallallahu Alaihi Wasallam dan orang-orang yang beriman meyakini kesemua rukun iman termasuklah para malaikat. Manakala dalam Surah An-Nisa ayat 136 pula, Allah memerintahkan orang beriman supaya teguh beriman serta memberikan ancaman kesesatan yang jauh bagi sesiapa yang mengingkari kewujudan malaikat.",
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
          "Dari sudut hadis pula, Umar bin Al-Khattab Radiallahuanhu meriwayatkan bahawa ketika Malaikat Jibril Alaihissalam bertanya kepada Rasulullah Sallallahu Alaihi Wasallam tentang iman, baginda bersabda yang bermaksud, hendaklah kamu beriman kepada Allah, malaikat, kitab, para rasul dan hari akhirat, serta beriman dengan ketentuan Allah yang baik dan yang buruk.",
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
          "Sebagai ilmu tambahan yang menarik, para ulama tafsir dan pensyarah hadis seperti Imam Ibnu Kathir dan Al-Hafiz Ibnu Hajar Al-Asqalani menjelaskan bahawa Rasulullah Sallallahu Alaihi Wasallam pernah melihat Malaikat Jibril Alaihissalam dalam rupa bentuk asalnya. Menurut hadis riwayat Bukhari dan Muslim daripada Abdullah bin Masud Radiallahuanhu ketika mentafsirkan Surah An-Najm ayat 11, Nabi Muhammad Sallallahu Alaihi Wasallam melihat Malaikat Jibril mempunyai sebanyak 600 sayap. Berdasarkan penafsiran Surah At-Takwir ayat 23 dan Surah An-Najm ayat 18 pula, saiz fizikal Malaikat Jibril dalam rupa asalnya adalah sangat besar sehingga mampu menutup seluruh ufuk langit dari timur ke barat.",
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
          "Demikianlah penerangan bagi Modul Pertama. Sila lengkapkan soalan pengukuhan yang disediakan sebelum meneruskan pembelajaran ke modul seterusnya.",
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
          "Selamat datang ke Modul Kedua. Dalam modul ini, kita akan mengenali sepuluh orang malaikat utama yang wajib diketahui beserta tugas khusus masing-masing, di samping tugas-tugas tambahan para malaikat yang lain berdasarkan dalil Al-Quran, hadis sahih, serta rujukan kitab muktabar seperti kitab Al-Habaik fi Akhbar Al-Malaik karangan Imam Jalaluddin As-Suyuti. Malaikat pertama ialah Jibril Alaihissalam yang bertugas menyampaikan wahyu daripada Allah Subhanahu wa Taala kepada para nabi dan rasul, sebagaimana disebut dalam Surah Asy-Syuara ayat 193 hingga 194. Malaikat kedua ialah Mikail Alaihissalam yang ditugaskan menguruskan rezeki, menurunkan hujan, dan menumbuhkan tanaman dengan izin Allah. Malaikat ketiga ialah Israfil Alaihissalam yang bertanggungjawab meniup sangkakala pada hari kiamat dan hari kebangkitan. Malaikat keempat ialah Malakul Maut, atau masyhur dikenali sebagai Izrail dalam kitab-kitab turath, yang bertugas mencabut nyawa semua makhluk yang bernyawa apabila tiba ajalnya, seperti yang dinyatakan dalam Surah As-Sajdah ayat 11.",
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
          "Seterusnya, malaikat kelima ialah Raqib yang bertugas mencatat amalan baik manusia di sebelah kanan, manakala malaikat keenam ialah Atid yang bertugas mencatat amalan jahat manusia di sebelah kiri, sebagaimana dirakamkan dalam Surah Qaf ayat 17 hingga 18.",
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
          "Malaikat ketujuh dan kelapan ialah Munkar dan Nakir yang bertugas menyoal orang yang telah meninggal dunia di dalam kubur mengenai Tuhannya, agamanya, dan Nabinya berdasarkan hadis hasan riwayat At-Tirmizi. Malaikat kesembilan ialah Ridhwan yang ditugaskan menjaga pintu syurga dan menyambut para penghuninya. Manakala malaikat kesepuluh ialah Malik, iaitu ketua malaikat penjaga neraka sebagaimana disebut dalam Surah Az-Zukhruf ayat 77.",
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
          "Selain sepuluh tugas khusus tersebut, para malaikat juga melaksanakan pelbagai tugas tambahan yang mulia. Pertama, terdapat malaikat penanggung Arasy yang dikenali sebagai Hamalatul Arsy. Berdasarkan Surah Ghafir ayat 7, mereka menanggung Arasy Allah sambil bertasbih dan memohon keampunan bagi orang-orang yang beriman. Pada hari kiamat kelak, bilangan malaikat yang menanggung Arasy adalah seramai lapan orang, seperti yang dinyatakan dalam Surah Al-Haqqah ayat 17. Kedua, para malaikat sentiasa mengelilingi Arasy dan memenuhi langit dengan bertasbih serta memuji Allah tanpa rasa letih atau jemu, sebagaimana dijelaskan dalam Surah Az-Zumar ayat 75 dan Surah As-Saffat ayat 166. Ketiga, berdasarkan hadis riwayat Ibnu Majah dan Abu Dawud, para malaikat akan merendahkan dan menghamparkan sayap-sayap mereka kerana reda terhadap orang yang keluar menuntut ilmu, serta sentiasa memohon keampunan buat orang yang berilmu dan penuntut ilmu.",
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
          "Keempat, para malaikat juga membisikkan kebaikan ke dalam hati manusia serta mendoakan kesejahteraan dan keampunan kepada orang Islam yang taat. Hal ini selari dengan sabda Rasulullah Sallallahu Alaihi Wasallam dalam hadis riwayat At-Tirmizi daripada Abu Umamah Al-Bahili Radiallahuanhu yang bermaksud, sesungguhnya Allah, para malaikat, penduduk langit dan bumi, sehingga semut di dalam sarang dan ikan di lautan, semuanya mendoakan kebaikan bagi orang yang mengajarkan kebaikan kepada manusia. Sekarang, sila uji kefahaman anda dengan menjawab soalan pengukuhan bagi Modul Kedua.",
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
          "Selamat datang ke Modul Ketiga. Walaupun malaikat dan manusia kedua-duanya merupakan makhluk ciptaan Allah Subhanahu wa Taala, terdapat perbezaan yang sangat ketara antara kedua-duanya. Berdasarkan dalil Al-Quran, hadis sahih, serta huraian kitab akidah muktabar seperti Al-Aqidah At-Tahawiyyah dan Lumaat Al-Itiqad, kita dapat melihat perbezaan ini daripada aspek fizikal, sifat, tanggungjawab, dan kedudukan. Pertama, dari aspek fizikal dan tabiat kejadian. Malaikat diciptakan daripada cahaya sebagai makhluk ghaib yang halus, tidak berjantina iaitu bukan lelaki mahupun perempuan, memiliki sayap, serta tidak memerlukan makan, minum, atau tidur. Bukti bahawa malaikat tidak makan dan minum dapat dilihat dalam Surah Adz-Dzariyat ayat 26 hingga 28, apabila para malaikat yang mendatangi Nabi Ibrahim Alaihissalam dalam rupa manusia langsung tidak menyentuh hidangan daging anak lembu yang disediakan. Sebaliknya, manusia diciptakan daripada tanah bagi Nabi Adam Alaihissalam dan daripada air mani bagi keturunannya. Manusia memiliki jasad yang kasar, berjantina lelaki dan perempuan, tidak mempunyai sayap, serta memerlukan makanan, minuman, dan rehat untuk meneruskan kehidupan.",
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
          "Kedua, dari aspek sifat, nafsu, dan ketaatan. Malaikat tidak dibekalkan dengan hawa nafsu dan tidak berkahwin. Mereka juga tidak akan mati sehinggalah tiba hari kiamat. Selain itu, malaikat bersifat taat secara mutlak tanpa pernah menderhaka walau sekelip mata, serta sentiasa bertasbih siang dan malam tanpa rasa letih sebagaimana disebut dalam Surah Al-Tahrim ayat 6, Surah An-Nahl ayat 49 hingga 50, dan Surah Al-Anbiya ayat 19 hingga 20. Berbeza dengan manusia, kita dibekalkan dengan akal dan hawa nafsu seperti keinginan untuk berkahwin, makan, dan minum. Manusia akan merasai kematian serta diberikan kebebasan memilih antara jalan ketakwaan atau jalan kefasikan. Oleh itu, dalam kalangan manusia ada yang taat dan ada yang ingkar kepada perintah Allah, namun manusia yang berdosa sentiasa diberi peluang untuk bertaubat dan memohon keampunan.",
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
          "Ketiga, dari aspek tanggungjawab. Malaikat melaksanakan tugas-tugas ketuhanan di alam semesta secara patuh mutlak tanpa mendapat balasan pahala. Manusia pula diangkat sebagai khalifah di muka bumi berdasarkan Surah Al-Baqarah ayat 30, memikul amanah syariat berasaskan ujian, dan akan mendapat balasan pahala bagi setiap kebaikan serta dosa bagi setiap kejahatan yang dilakukan. Sebagai panduan tambahan mengenai perbandingan kedudukan antara malaikat dan manusia, majoriti ulama Ahli Sunnah Wal Jamaah seperti Imam At-Tahawi dan Ibnu Taymiyyah merumuskan tiga perkara penting. Pertama, para nabi, rasul, dan orang mukmin yang soleh adalah lebih mulia pada kesudahannya di syurga kelak berbanding para malaikat, kerana manusia beribadah dalam keadaan menentang hawa nafsu serta menghadapi pelbagai ujian kesabaran. Kedua, para malaikat lebih utama pada permulaannya kerana keadaan asal mereka yang sentiasa suci, dekat dengan Allah, dan bersih daripada dosa. Ketiga, manusia yang ingkar dan menuruti hawa nafsu pula boleh jatuh ke darjat yang lebih hina daripada haiwan ternakan, sebagaimana peringatan Allah dalam Surah Al-Araf ayat 179.",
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
          "Begitulah perincian bagi Modul Ketiga. Sila jawab soalan pengukuhan yang disediakan sebelum beralih ke modul terakhir.",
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
          "Tahniah kerana telah tiba ke Modul Keempat, iaitu modul terakhir bagi kursus ini yang membincangkan hikmah beriman kepada malaikat. Keimanan yang teguh terhadap kewujudan dan tugas para malaikat memberikan kesan yang amat mendalam terhadap pembentukan akhlak dan kesedaran diri seorang Muslim. Kesedaran terhadap semua hakikat ini melahirkan lima hikmah utama dalam kehidupan kita. Pertama, ia meningkatkan keimanan kepada Allah Subhanahu wa Taala kerana kita menyedari betapa hebatnya kekuasaan Allah menciptakan para malaikat. Kedua, ia melahirkan sikap muraqabatullah, iaitu sentiasa berwaspada dan merasa diawasi oleh Allah meskipun berada di tempat yang tersembunyi daripada pandangan manusia. Hikmah ketiga hingga kelima pula menggalakkan amal soleh dan keikhlasan, menambahkan rasa gerun untuk melakukan keburukan serta memelihara lidah, dan mendorong segera bertaubat, beristighfar, serta memiliki rasa malu kepada para malaikat.",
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
          "Dalam Al-Quran, Allah Subhanahu wa Taala menegaskan bahawa setiap gerak-geri, percakapan, dan perlakuan manusia sentiasa diawasi serta dicatat oleh para malaikat yang mulia dan akan dihisab di padang Mahsyar kelak. Firman Allah dalam Surah Qaf ayat 17 hingga 18 bermaksud, ketika dua malaikat mencatat perbuatannya, satu duduk di sebelah kanan dan yang lain di sebelah kiri, tidak ada sebarang perkataan yang dilafazkan melainkan ada di sisinya malaikat pengawas yang sentiasa hadir untuk menerima dan menulisnya. Imam Ibnu Kathir dalam tafsirnya menjelaskan bahawa Raqib bermaksud malaikat yang sentiasa mengawasi dan memerhati, manakala Atid bermaksud malaikat yang sentiasa hadir dan bersiap sedia mencatat tanpa terlepas walau satu patah perkataan sekalipun. Dalam Surah Al-Infitar ayat 10 hingga 12 pula, para malaikat pencatat ini digelar sebagai Kiramun Katibin, iaitu malaikat penjaga yang mulia dan mengetahui segala apa yang kita lakukan. Menariknya, tatacara catatan amalan oleh para malaikat ini penuh dengan keadilan dan rahmat Allah Subhanahu wa Taala. Berdasarkan hadis sahih riwayat Bukhari daripada Ibnu Abbas Radiallahuanhuma, sesiapa yang berniat melakukan satu kebaikan lalu tidak sempat melakukannya, Allah tetap mencatat baginya satu kebaikan yang sempurna. Jika dia berniat dan melaksanakannya, Allah mencatat baginya antara sepuluh hingga tujuh ratus kali ganda kebaikan, bahkan berlipat ganda lagi. Sebaliknya, sesiapa yang berniat melakukan satu kejahatan lalu membatalkannya kerana Allah, dicatat baginya satu kebaikan yang sempurna, dan jika dia melaksanakannya, Allah hanya mencatat satu kejahatan sahaja. Selain itu, hadis daripada Abu Hurairah Radiallahuanhu turut menyatakan bahawa malaikat malam dan malaikat siang saling berganti menjaga manusia dan mereka berkumpul pada waktu solat Subuh dan solat Asar.",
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
          "Sebagai amalan harian untuk menghayati keimanan ini, marilah kita sama-sama mengamalkan doa berikut: Ya Allah, berikanlah kitab amalanku di tangan kananku, dan jauhilah aku daripada menerima kitab amalanku dengan tangan kiriku, Ya Arhamar Rahimin.",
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
          "Ketiga, ia menggalakkan kita supaya sentiasa memperbanyakkan amal soleh serta memurnikan keikhlasan hati kerana yakin bahawa niat dan segala kebaikan kita dicatat serta digandakan pahalanya. Keempat, ia menambahkan rasa gerun untuk melakukan keburukan serta mendorong kita memelihara lidah agar hanya bercakap perkara yang baik atau memilih untuk diam, kerana setiap ucapan akan dihisab pada hari kiamat. Kelima, ia mendorong kita supaya segera bertaubat, beristighfar, dan memiliki rasa malu kepada para malaikat yang sentiasa mendampingi kita, seterusnya membentuk peribadi Muslim yang sejati dengan melakukan suruhan Allah dan meninggalkan segala larangan-Nya.",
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
          "Sila lengkapkan soalan pengukuhan bagi Modul Keempat, dan seterusnya jawab 20 soalan penilaian akhir untuk menamatkan kursus ini. Selamat maju jaya.",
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
