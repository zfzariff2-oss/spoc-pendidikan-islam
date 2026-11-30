/**
 * AUTO-GENERATED oleh scripts/generate-answer-keys.mjs.
 * JANGAN edit fail ini secara manual — ubah kandungan kursus dan jalankan
 * npm run generate:keys.
 *
 * Fail ini TIDAK mengandungi jawapan betul, rubrik atau model jawapan.
 */

import type {
  CourseInfo,
  Module,
  Quiz,
  Slide,
  Question,
  MatchingItem,
  QuestionType,
  SlideType,
} from "./publicTypes";

export type {
  CourseInfo,
  Module,
  Quiz,
  Slide,
  Question,
  MatchingItem,
  QuestionType,
  SlideType,
} from "./publicTypes";

const DATA = {
  "COURSE": {
    "id": "islam-agama-fitrah",
    "title": "Islam Agama Fitrah",
    "subtitle": "Pendidikan Islam Tingkatan 1",
    "description": "Kursus SPOC interaktif tentang Islam sebagai agama fitrah: maksud dan keperluan beragama, kesesuaian syariat dengan fitrah, kebenaran Islam, serta ciri-ciri agama fitrah.",
    "classPrefix": "1",
    "certificateTemplate": "sijil-template.png",
    "certificateMode": "FULL"
  },
  "MODULES": [
    {
      "id": "iaf-modul-1",
      "num": "Modul 1",
      "title": "Maksud Islam Agama Fitrah dan Keperluan Beragama",
      "description": "Memahami maksud Islam sebagai agama fitrah, perjanjian asali, hadis kelahiran fitrah dan bukti keperluan manusia terhadap agama.",
      "order": 1,
      "estimatedMinutes": 25,
      "slides": [
        {
          "id": "iaf-m1-s1",
          "title": "Maksud Islam Agama Fitrah",
          "type": "TEXT",
          "narration": "Assalamualaikum dan selamat datang ke Modul Pertama, Islam Agama Fitrah. Agama Islam amat sesuai dengan naluri fitrah beragama manusia yang ingin menyembah dan berdoa kepada Allah Subhanahu wa Taala, iaitu Tuhan Yang Maha Esa, Maha Berkuasa, serta pelindung kepada manusia.",
          "body": [
            "Islam ialah agama yang selari dengan naluri semula jadi manusia yang ingin menyembah dan berdoa kepada Allah SWT.",
            "Fitrah beragama ialah kecenderungan asal manusia untuk mengenal, menyembah dan bergantung kepada Tuhan Yang Maha Esa.",
            "Islam bukan sesuatu yang asing daripada diri manusia, bahkan ia menyempurnakan keperluan fitrah tersebut."
          ],
          "sourcePage": "Nota Modul 1",
          "standard": "1.1"
        },
        {
          "id": "iaf-m1-s2",
          "title": "Perjanjian Asali (Misaq)",
          "type": "QUOTE",
          "narration": "Para ulama tafsir seperti Ibnu Abbas dan Imam Ibnu Kathir menerangkan berdasarkan Surah Al-A'raf ayat 172 bahawa pengakuan tauhid sebenarnya telah tertanam kukuh dalam roh setiap insan sejak di alam arwah lagi, apabila Allah bertanya, bukankah Aku ini Tuhan kamu, lalu semua roh menjawab, benar, Engkaulah Tuhan kami.",
          "body": [
            "Firman Allah SWT dalam Surah Al-A'raf ayat 172: “Bukankah Aku ini Tuhan kamu? Mereka menjawab: Benar, Engkaulah Tuhan kami.”",
            "Perjanjian ini menunjukkan pengakuan tauhid telah tertanam dalam roh setiap insan sejak di alam arwah.",
            "Para ulama tafsir seperti Ibnu Abbas dan Imam Ibnu Kathir menerangkan bahawa pengakuan tauhid ini telah tertanam kukuh dalam roh manusia."
          ],
          "sourcePage": "Nota Modul 1",
          "standard": "1.1"
        },
        {
          "id": "iaf-m1-s3",
          "title": "Hadis Kelahiran Fitrah",
          "type": "QUOTE",
          "body": [
            "Rasulullah SAW bersabda: “Setiap anak dilahirkan di atas fitrah, maka kedua-dua ibu bapanyalah yang menjadikannya Yahudi, Nasrani, atau Majusi.” (Riwayat Bukhari & Muslim)",
            "Imam An-Nawawi dan Al-Hafiz Ibnu Hajar Al-Asqalani menjelaskan bahawa fitrah dalam hadis ini bermaksud agama Islam.",
            "Didikan ibu bapa dan pengaruh persekitaran boleh mengubah seseorang daripada fitrah asalnya."
          ],
          "sourcePage": "Nota Modul 1",
          "standard": "1.1"
        },
        {
          "id": "iaf-m1-s4",
          "title": "Bukti Manusia Memerlukan Agama",
          "type": "TEXT",
          "body": [
            "Bukti diri manusia: jiwa manusia bersifat aktif mencari tempat bergantung. Apabila ditimpa kesusahan, manusia segera mencari Tuhan.",
            "Syeikhul Islam Ibnu Taymiyyah menegaskan bahawa jiwa manusia sentiasa memerlukan tempat bergantung dan bertuhan.",
            "Bukti sejarah: rumah ibadat pasti dibina dalam setiap kota tamadun manusia."
          ],
          "sourcePage": "Nota Modul 1",
          "standard": "1.2"
        },
        {
          "id": "iaf-m1-s5",
          "title": "Allah SWT Tuhan Yang Sebenar",
          "type": "TEXT",
          "body": [
            "Hanya Allah SWT yang mencipta seluruh makhluk dan mentadbir seluruh alam.",
            "Semangat dan berhala yang disembah selain Allah hanyalah rekaan manusia dan juga makhluk ciptaan Allah.",
            "Manusia tidak dicipta sebagai kertas kosong tanpa arah; setiap bayi dilahirkan dalam keadaan fitrah yang mengakui kebenaran tauhid."
          ],
          "sourcePage": "Nota Modul 1",
          "standard": "1.2"
        },
        {
          "id": "iaf-m1-s6",
          "title": "Rumusan Modul 1",
          "type": "SUMMARY",
          "body": [
            "Islam selari dengan fitrah semula jadi manusia untuk menyembah dan berdoa kepada Allah SWT.",
            "Perjanjian asali dan hadis kelahiran fitrah membuktikan tauhid telah tertanam dalam diri manusia sejak awal.",
            "Manusia memerlukan agama kerana fitrahnya mencari tempat bergantung, dan hanya Allah Tuhan yang sebenar."
          ],
          "sourcePage": "Rumusan Modul 1",
          "standard": "1.3"
        }
      ],
      "quiz": {
        "id": "iaf-kuiz-modul-1",
        "title": "Pengukuhan Modul 1 — Isi Tempat Kosong",
        "passingScore": 80,
        "questions": [
          {
            "id": "iaf-m1-q1",
            "type": "FILL_BLANK",
            "question": "Berdasarkan Surah Al-A'raf ayat 172, pengakuan tauhid terhadap keesaan Allah SWT telah tertanam dalam roh setiap insan sejak di {{blank}}.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "wordBank": [
              "alam arwah",
              "Imam An-Nawawi",
              "rumah ibadat",
              "kesusahan",
              "rekaan manusia",
              "kertas kosong",
              "kekayaan"
            ],
            "points": 1
          },
          {
            "id": "iaf-m1-q2",
            "type": "FILL_BLANK",
            "question": "Dalam mensyarahkan hadis kelahiran bayi di atas fitrah, {{blank}} menjelaskan bahawa jumhur ulama berpendapat maksud al-Fitrah ialah agama Islam.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "wordBank": [
              "alam arwah",
              "Imam An-Nawawi",
              "rumah ibadat",
              "kesusahan",
              "rekaan manusia",
              "kertas kosong",
              "kekayaan"
            ],
            "points": 1
          },
          {
            "id": "iaf-m1-q3",
            "type": "FILL_BLANK",
            "question": "Apabila manusia berada dalam {{blank}} dan penderitaan, mereka pasti akan segera mencari Tuhan untuk memohon perlindungan.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "wordBank": [
              "alam arwah",
              "Imam An-Nawawi",
              "rumah ibadat",
              "kesusahan",
              "rekaan manusia",
              "kertas kosong",
              "kekayaan"
            ],
            "points": 1
          },
          {
            "id": "iaf-m1-q4",
            "type": "FILL_BLANK",
            "question": "Bukti sejarah menunjukkan keperluan manusia kepada agama apabila {{blank}} pasti dibina dalam setiap kota.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "wordBank": [
              "alam arwah",
              "Imam An-Nawawi",
              "rumah ibadat",
              "kesusahan",
              "rekaan manusia",
              "kertas kosong",
              "kekayaan"
            ],
            "points": 1
          },
          {
            "id": "iaf-m1-q5",
            "type": "FILL_BLANK",
            "question": "Semangat dan berhala yang disembah selain Allah SWT hanyalah {{blank}} semata-mata.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "wordBank": [
              "alam arwah",
              "Imam An-Nawawi",
              "rumah ibadat",
              "kesusahan",
              "rekaan manusia",
              "kertas kosong",
              "kekayaan"
            ],
            "points": 1
          }
        ]
      }
    },
    {
      "id": "iaf-modul-2",
      "num": "Modul 2",
      "title": "Islam Agama yang Benar dan Sesuai dengan Fitrah",
      "description": "Meneliti lima Maqasid Syariah dan konsep al-Badil al-Halal dalam menjaga keturunan, harta, akal serta keadilan sosio-ekonomi.",
      "order": 2,
      "estimatedMinutes": 30,
      "slides": [
        {
          "id": "iaf-m2-s1",
          "title": "Prinsip Agung Syariat",
          "type": "TEXT",
          "narration": "Selamat datang ke Modul Kedua. Allah Subhanahu wa Taala ialah Pencipta manusia dan seluruh alam, maka Dia Maha Mengetahui perkara baik dan perkara buruk bagi ciptaan-Nya. Ulama besar seperti Imam Asy-Syatibi dan Ibnu Asyur menjelaskan bahawa hukum syariat dibina selari dengan fitrah manusia yang sihat demi memelihara lima perkara asas iaitu agama, nyawa, akal, keturunan, dan harta.",
          "body": [
            "Allah SWT ialah Pencipta manusia dan seluruh alam, maka Dia Maha Mengetahui perkara baik dan buruk bagi ciptaan-Nya.",
            "Syariat Islam tidak menindas naluri manusia, tetapi memelihara lima Maqasid Syariah: agama, nyawa, akal, keturunan dan harta.",
            "Ibnu Al-Qayyim menegaskan bahawa Allah tidak mengharamkan sesuatu melainkan Dia telah menggantikannya dengan jalan keluar yang halal, lebih suci dan mencukupi keperluan manusia."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.1"
        },
        {
          "id": "iaf-m2-s2",
          "title": "Menjaga Keturunan (Hifz al-Nasl)",
          "type": "TEXT",
          "body": [
            "Allah melarang perbuatan mendekati zina dalam Surah Al-Isra' ayat 32.",
            "Gantian halal: Allah mensyariatkan perkahwinan yang sah menerusi Surah An-Nisa' ayat 3 dan hadis Nabi yang menggalakkan golongan pemuda berkahwin.",
            "Tujuannya memelihara nasab keturunan, maruah dan kehormatan diri."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.2"
        },
        {
          "id": "iaf-m2-s3",
          "title": "Menjaga Harta (Hifz al-Mal)",
          "type": "TEXT",
          "body": [
            "Allah mengharamkan riba kerana ia menindas dan menzalimi pihak yang berhutang.",
            "Gantian halal: Allah menghalalkan jual beli, pinjaman dan gadaian sebagaimana firman-Nya dalam Surah Al-Baqarah ayat 275.",
            "Konsep al-Badil al-Halal memastikan keperluan ekonomi manusia tetap dipenuhi secara adil."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.2"
        },
        {
          "id": "iaf-m2-s4",
          "title": "Menjaga Akal (Hifz al-'Aql)",
          "type": "TEXT",
          "body": [
            "Allah mengharamkan minuman yang memabukkan seperti arak dalam Surah Al-Maidah ayat 90 kerana ia merosakkan akal.",
            "Gantian halal: Allah menghalalkan minuman yang bersih, lazat dan berkhasiat seperti jus buah-buahan (Surah Al-Maidah ayat 4).",
            "Islam menjaga kewarasan akal supaya manusia dapat berfikir dan membuat keputusan dengan baik."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.2"
        },
        {
          "id": "iaf-m2-s5",
          "title": "Keadilan Sosio-Ekonomi",
          "type": "TEXT",
          "body": [
            "Allah melarang judi (al-Maysir), rasuah dan mencuri kerana ia menzalimi pihak lain dan mencetuskan permusuhan.",
            "Gantian halal: Allah mewajibkan zakat untuk membersihkan harta dan jiwa (Surah At-Taubah ayat 103).",
            "Allah juga menyuburkan amalan sedekah, hadiah, wakaf dan infak (Surah Al-Baqarah ayat 276)."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.3"
        },
        {
          "id": "iaf-m2-s6",
          "title": "Dalil Surah Ar-Rum 30:30",
          "type": "QUOTE",
          "body": [
            "Firman Allah SWT: “Maka hadapkanlah dirimu ke arah agama yang jauh dari kesesatan; (turutlah terus) agama Allah, iaitu agama yang Allah menciptakan manusia dalam keadaan bersedia secara semula jadi untuk menerimanya.”",
            "Imam Ibnu Kathir dan Imam At-Tabari mentafsirkan bahawa Fitrah Allah dalam ayat ini bermaksud agama Islam dan tauhid yang ditanamkan ke dalam jiwa hamba-Nya.",
            "Ayat ini menegaskan bahawa Islam ialah agama yang selari dengan kejadian asal manusia."
          ],
          "sourcePage": "Nota Modul 2",
          "standard": "2.4"
        },
        {
          "id": "iaf-m2-s7",
          "title": "Rumusan Modul 2",
          "type": "SUMMARY",
          "body": [
            "Syariat Islam dibina selari dengan fitrah manusia yang sihat.",
            "Setiap larangan Allah digantikan dengan jalan keluar halal yang lebih baik dan suci.",
            "Lima Maqasid Syariah dipelihara: agama, nyawa, akal, keturunan dan harta."
          ],
          "sourcePage": "Rumusan Modul 2",
          "standard": "2.5"
        }
      ],
      "quiz": {
        "id": "iaf-kuiz-modul-2",
        "title": "Pengukuhan Modul 2 — Padanan",
        "passingScore": 80,
        "questions": [
          {
            "id": "iaf-m2-q1-5",
            "type": "MATCHING",
            "question": "Padankan konsep atau dalil di Ruang A dengan huraian yang tepat di Ruang B.",
            "optionA": "",
            "optionB": "",
            "optionC": "",
            "optionD": "",
            "leftItems": [
              {
                "key": "1",
                "text": "Tujuan pengharaman zina dalam Surah Al-Isra' ayat 32 dan pensyariatan perkahwinan."
              },
              {
                "key": "2",
                "text": "Firman Allah SWT dalam Surah Al-Baqarah ayat 275 bagi menghindarkan penindasan ekonomi."
              },
              {
                "key": "3",
                "text": "Tujuan pengharaman arak (Surah Al-Maidah: 90) dan penghalalan minuman berkhasiat (Tayyibat)."
              },
              {
                "key": "4",
                "text": "Gantian halal bagi menggantikan perbuatan judi, rasuah dan mencuri."
              },
              {
                "key": "5",
                "text": "Tafsiran Imam At-Tabari dan Ibnu Kathir mengenai ungkapan Fitrah Allah dalam Surah Ar-Rum ayat 30."
              }
            ],
            "rightItems": [
              {
                "key": "A",
                "text": "Menghalalkan jual beli dan mengharamkan riba."
              },
              {
                "key": "B",
                "text": "Agama Islam dan tauhid yang ditanamkan ke dalam jiwa manusia."
              },
              {
                "key": "C",
                "text": "Memelihara nasab keturunan dan maruah (Hifz al-Nasl)."
              },
              {
                "key": "D",
                "text": "Mewajibkan zakat serta menggalakkan sedekah, hadiah, wakaf dan infak."
              },
              {
                "key": "E",
                "text": "Memelihara kewarasan akal manusia (Hifz al-'Aql)."
              }
            ],
            "subQuestionCount": 5,
            "points": 5
          }
        ]
      }
    },
    {
      "id": "iaf-modul-3",
      "num": "Modul 3",
      "title": "Islam Agama yang Benar dan Diredhai Allah SWT",
      "description": "Menghayati dalil naqli dan dalil aqli yang membuktikan hanya Islam agama yang benar, sempurna dan diredhai Allah.",
      "order": 3,
      "estimatedMinutes": 30,
      "slides": [
        {
          "id": "iaf-m3-s1",
          "title": "Surah Ali 'Imran 3:19",
          "type": "QUOTE",
          "narration": "Selamat kembali ke Modul Ketiga. Dalam modul ini, kita akan menghayati gabungan dalil naqli dan dalil aqli yang membuktikan bahawa hanya Islam satu-satunya agama yang benar, sempurna, dan diterima di sisi Allah Subhanahu wa Taala.",
          "body": [
            "Firman Allah SWT: “Sesungguhnya agama (yang benar dan diredhai) di sisi Allah ialah Islam.”",
            "Ayat ini menegaskan bahawa hanya Islam agama yang benar dan diterima di sisi Allah.",
            "Kebenaran Islam bukan sekadar dakwaan, tetapi disokong oleh dalil naqli dan dalil aqli."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.1"
        },
        {
          "id": "iaf-m3-s2",
          "title": "Surah Al-Maidah 5:3",
          "type": "QUOTE",
          "body": [
            "Firman Allah SWT: “Pada hari ini, Aku telah sempurnakan bagi kamu agama kamu, dan Aku telah cukupkan nikmat-Ku kepada kamu, dan Aku telah redha Islam itu sebagai agama kamu.”",
            "Imam Ibnu Kathir dan Imam Al-Baghawi menjelaskan bahawa kerana agama ini telah disempurnakan, manusia tidak lagi memerlukan nabi atau kitab lain selepas Al-Quran.",
            "Kesempurnaan Islam mencakupi seluruh aspek kehidupan manusia."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.1"
        },
        {
          "id": "iaf-m3-s3",
          "title": "Surah Ali 'Imran 3:85",
          "type": "QUOTE",
          "body": [
            "Firman Allah SWT: “Dan sesiapa yang mencari agama selain agama Islam, maka tidak akan diterima daripadanya, dan dia pada hari akhirat kelak daripada orang-orang yang rugi.”",
            "Imam At-Tabari menegaskan bahawa tiada sebarang amalan daripada agama lain akan diterima sekiranya seseorang itu menolak Islam.",
            "Ayat ini menjadi peringatan supaya manusia berpegang teguh dengan agama Allah."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.1"
        },
        {
          "id": "iaf-m3-s4",
          "title": "Hadis Kerasulan Sejagat",
          "type": "QUOTE",
          "body": [
            "Rasulullah SAW bersabda: “Sesiapa yang mendengar tentang perutusan Nabi Muhammad SAW tetapi mati tanpa beriman dengannya, pasti menjadi penghuni neraka.” (Riwayat Muslim)",
            "Hadis ini menunjukkan kerasulan Nabi Muhammad SAW bersifat sejagat untuk seluruh umat manusia.",
            "Kedatangan baginda memansuhkan syariat terdahulu dan mewajibkan manusia mengikut perundangan Ilahi yang paling sempurna."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.2"
        },
        {
          "id": "iaf-m3-s5",
          "title": "Dalil Aqli: Kemurnian Tauhid (Tanzih)",
          "type": "TEXT",
          "body": [
            "Tanzih bermaksud menyucikan Allah daripada sebarang sekutu, anak atau sifat kekurangan makhluk.",
            "Konsep tauhid yang murni membuktikan kebenaran Islam kerana ia tidak menyamakan Allah dengan makhluk.",
            "Kemurnian akidah ini membebaskan manusia daripada penyembahan kepada selain Allah."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.3"
        },
        {
          "id": "iaf-m3-s6",
          "title": "Dalil Aqli: Mukjizat Al-Quran",
          "type": "TEXT",
          "body": [
            "Al-Quran kekal terpelihara perkataan demi perkataan sejak lebih 1400 tahun lalu.",
            "Ia bebas daripada sebarang perubahan tangan manusia (tahrif), berbeza dengan kitab-kitab terdahulu.",
            "Kemukjizatan Al-Quran menjadi hujah akal yang kuat tentang kebenaran Islam."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.3"
        },
        {
          "id": "iaf-m3-s7",
          "title": "Dalil Aqli: Syariat Komprehensif",
          "type": "TEXT",
          "body": [
            "Syariat Islam sesuai diamalkan oleh semua bangsa, di semua tempat dan zaman.",
            "Ia memenuhi keperluan dunia dan akhirat serta memansuhkan syariat terdahulu melalui kedatangan nabi terakhir.",
            "Kesempurnaan dan keluasan syariat membuktikan Islam agama yang benar."
          ],
          "sourcePage": "Nota Modul 3",
          "standard": "3.3"
        },
        {
          "id": "iaf-m3-s8",
          "title": "Rumusan Modul 3",
          "type": "SUMMARY",
          "body": [
            "Hanya Islam agama yang benar, sempurna dan diredhai Allah.",
            "Dalil naqli: Ali 'Imran 3:19, Al-Maidah 5:3, Ali 'Imran 3:85 dan hadis riwayat Muslim.",
            "Dalil aqli: Tanzih, kemukjizatan Al-Quran dan syariat yang komprehensif."
          ],
          "sourcePage": "Rumusan Modul 3",
          "standard": "3.4"
        }
      ],
      "quiz": {
        "id": "iaf-kuiz-modul-3",
        "title": "Pengukuhan Modul 3 — Betul atau Salah",
        "passingScore": 80,
        "questions": [
          {
            "id": "iaf-m3-q1",
            "type": "TRUE_FALSE",
            "question": "Berdasarkan tafsir Imam Ibnu Kathir terhadap Surah Al-Maidah ayat 3, kesempurnaan Islam bermaksud umat manusia tidak lagi memerlukan nabi atau kitab baharu selepas Al-Quran.",
            "optionA": "BETUL",
            "optionB": "SALAH",
            "optionC": "",
            "optionD": "",
            "points": 1
          },
          {
            "id": "iaf-m3-q2",
            "type": "TRUE_FALSE",
            "question": "Surah Ali 'Imran ayat 85 menjelaskan bahawa amalan kebajikan orang yang menolak Islam tetap diterima untuk menyelamatkannya di akhirat.",
            "optionA": "BETUL",
            "optionB": "SALAH",
            "optionC": "",
            "optionD": "",
            "points": 1
          },
          {
            "id": "iaf-m3-q3",
            "type": "TRUE_FALSE",
            "question": "Menurut Imam An-Nawawi berdasarkan hadis riwayat Muslim, seruan kerasulan Nabi Muhammad SAW bersifat sejagat untuk seluruh umat manusia dan telah memansuhkan syariat terdahulu.",
            "optionA": "BETUL",
            "optionB": "SALAH",
            "optionC": "",
            "optionD": "",
            "points": 1
          },
          {
            "id": "iaf-m3-q4",
            "type": "TRUE_FALSE",
            "question": "Salah satu hujah akal kebenaran Islam ialah mukjizat Al-Quran yang kekal terpelihara daripada sebarang perubahan tangan manusia (tahrif).",
            "optionA": "BETUL",
            "optionB": "SALAH",
            "optionC": "",
            "optionD": "",
            "points": 1
          },
          {
            "id": "iaf-m3-q5",
            "type": "TRUE_FALSE",
            "question": "Konsep Tanzih dalam akidah Islam bermaksud menyamakan sifat Allah SWT dengan sifat kelemahan jasmani makhluk.",
            "optionA": "BETUL",
            "optionB": "SALAH",
            "optionC": "",
            "optionD": "",
            "points": 1
          }
        ]
      }
    },
    {
      "id": "iaf-modul-4",
      "num": "Modul 4",
      "title": "Ciri-Ciri Islam sebagai Agama Fitrah",
      "description": "Mendalami lima ciri keistimewaan Islam: Rabbaniyyah, Syumuliyyah, Waqi'iyyah, 'Alamiyyah dan Ukhrawiyyah.",
      "order": 4,
      "estimatedMinutes": 25,
      "slides": [
        {
          "id": "iaf-m4-s1",
          "title": "Rabbaniyyah (Ketuhanan)",
          "type": "TEXT",
          "narration": "Tahniah kerana telah tiba ke Modul Keempat, iaitu modul terakhir bagi kursus ini. Dalam modul ini, kita akan mendalami lima ciri utama keistimewaan Islam sebagai agama fitrah sebagaimana dihuraikan dalam buku teks serta kupasan ulama kontemporari seperti Doktor Yusuf Al-Qaradawi dalam karyanya Al-Khasais Al-Ammah li Al-Islam.",
          "body": [
            "Islam bersumberkan wahyu Allah SWT iaitu Al-Quran dan hadis (Surah As-Sajdah: 2).",
            "Matlamat akhir seluruh ibadah dan kehidupan manusia ialah keredhaan Allah semata-mata (Surah Al-An'am: 162).",
            "Sifat ini memelihara syariat daripada kecacatan rekaan hawa nafsu manusia."
          ],
          "sourcePage": "Nota Modul 4",
          "standard": "4.1"
        },
        {
          "id": "iaf-m4-s2",
          "title": "Syumuliyyah (Lengkap)",
          "type": "TEXT",
          "body": [
            "Islam ialah sistem hidup menyeluruh (Nizam Kamil) yang memenuhi semua keperluan manusia.",
            "Ia merangkumi hubungan dengan Allah, sesama manusia dan alam (Surah An-Nahl: 89).",
            "Islam bukan sekadar ritual di masjid, tetapi mengatur adab peribadi, ekonomi, perundangan dan pentadbiran negara."
          ],
          "sourcePage": "Nota Modul 4",
          "standard": "4.1"
        },
        {
          "id": "iaf-m4-s3",
          "title": "Waqi'iyyah (Realistik)",
          "type": "TEXT",
          "body": [
            "Islam praktikal dan sesuai diamalkan di semua tempat dan zaman.",
            "Ia mengiktiraf kekuatan dan kelemahan manusia serta menyediakan keringanan (rukhsah) ketika kesempitan (Surah Al-Baqarah: 185 & 286).",
            "Allah menghendaki kemudahan bagi manusia dan tidak menghendaki kesukaran."
          ],
          "sourcePage": "Nota Modul 4",
          "standard": "4.1"
        },
        {
          "id": "iaf-m4-s4",
          "title": "'Alamiyyah (Sejagat)",
          "type": "TEXT",
          "body": [
            "Islam sesuai diamalkan oleh semua bangsa, warna kulit dan budaya tanpa diskriminasi perkauman.",
            "Perutusan Nabi Muhammad SAW ialah rahmat bagi sekalian alam (Surah Al-Anbiya': 107 & Surah Saba': 28).",
            "Ukuran kemuliaan manusia di sisi Allah ialah ketakwaan, bukan bangsa atau warna kulit."
          ],
          "sourcePage": "Nota Modul 4",
          "standard": "4.1"
        },
        {
          "id": "iaf-m4-s5",
          "title": "Ukhrawiyyah (Akhirat)",
          "type": "TEXT",
          "body": [
            "Islam menuntut umatnya mencari kebahagiaan negeri akhirat tanpa melupakan bahagian kenikmatan di dunia (Surah Al-Qasas: 77).",
            "Islam menjaga kesejahteraan jasmani di dunia dan membina kesedaran rohani untuk kebahagiaan abadi di akhirat.",
            "Keseimbangan dunia dan akhirat menjamin kejujuran dan kebahagiaan hidup."
          ],
          "sourcePage": "Nota Modul 4",
          "standard": "4.1"
        },
        {
          "id": "iaf-m4-s6",
          "title": "Rumusan Modul 4",
          "type": "SUMMARY",
          "body": [
            "Lima ciri keistimewaan Islam: Rabbaniyyah, Syumuliyyah, Waqi'iyyah, 'Alamiyyah dan Ukhrawiyyah.",
            "Setiap ciri menunjukkan Islam selari dengan fitrah manusia dan sesuai sepanjang zaman.",
            "Islam ialah agama yang lengkap, realistik, sejagat dan berorientasikan akhirat."
          ],
          "sourcePage": "Rumusan Modul 4",
          "standard": "4.2"
        }
      ],
      "quiz": {
        "id": "iaf-kuiz-modul-4",
        "title": "Pengukuhan Modul 4 — Objektif",
        "passingScore": 80,
        "questions": [
          {
            "id": "iaf-m4-q1",
            "type": "MCQ",
            "question": "Apakah ciri Islam yang disokong oleh Surah Al-An'am ayat 162 bahawa sumber hukum dan matlamat hidup manusia hanyalah berpaksikan wahyu serta keredhaan Allah SWT?",
            "optionA": "Rabbaniyyah (Ketuhanan)",
            "optionB": "Syumuliyyah (Lengkap)",
            "optionC": "Waqi'iyyah (Realistik)",
            "optionD": "'Alamiyyah (Sejagat)",
            "points": 1
          },
          {
            "id": "iaf-m4-q2",
            "type": "MCQ",
            "question": "Apakah ciri Islam yang menghapuskan diskriminasi perkauman selari dengan perutusan Rasulullah SAW sebagai Rahmatan lil 'Alamin (Surah Al-Anbiya': 107)?",
            "optionA": "Rabbaniyyah (Ketuhanan)",
            "optionB": "'Alamiyyah (Sejagat)",
            "optionC": "Syumuliyyah (Lengkap)",
            "optionD": "Ukhrawiyyah (Akhirat)",
            "points": 1
          },
          {
            "id": "iaf-m4-q3",
            "type": "MCQ",
            "question": "Apakah ciri Islam yang membuktikan syariat ini ialah satu sistem hidup menyeluruh (Nizam Kamil) merangkumi adab peribadi hingga pentadbiran negara (Surah An-Nahl: 89)?",
            "optionA": "Waqi'iyyah (Realistik)",
            "optionB": "Ukhrawiyyah (Akhirat)",
            "optionC": "Syumuliyyah (Lengkap)",
            "optionD": "Rabbaniyyah (Ketuhanan)",
            "points": 1
          },
          {
            "id": "iaf-m4-q4",
            "type": "MCQ",
            "question": "Apakah ciri Islam yang menghubungkan amalan dunia dengan pembalasan akhirat sebagaimana firman Allah dalam Surah Al-Qasas ayat 77?",
            "optionA": "Ukhrawiyyah (Akhirat)",
            "optionB": "Rabbaniyyah (Ketuhanan)",
            "optionC": "'Alamiyyah (Sejagat)",
            "optionD": "Waqi'iyyah (Realistik)",
            "points": 1
          },
          {
            "id": "iaf-m4-q5",
            "type": "MCQ",
            "question": "Apakah ciri Islam yang mengiktiraf kelemahan manusia dengan menyediakan prinsip kemudahan dan keringanan (rukhsah) berdasarkan Surah Al-Baqarah ayat 185?",
            "optionA": "Syumuliyyah (Lengkap)",
            "optionB": "Waqi'iyyah (Realistik)",
            "optionC": "Rabbaniyyah (Ketuhanan)",
            "optionD": "Ukhrawiyyah (Akhirat)",
            "points": 1
          }
        ]
      }
    }
  ],
  "FINAL_QUIZ": {
    "id": "iaf-pentaksiran-akhir",
    "title": "Pentaksiran Akhir — Islam Agama Fitrah",
    "passingScore": 0,
    "questions": [
      {
        "id": "iaf-final-q1",
        "type": "MCQ",
        "question": "Berdasarkan Surah Al-A'raf ayat 172, bilakah roh manusia telah membuat perjanjian asali (Misaq) mengakui Allah SWT sebagai Tuhan?",
        "optionA": "Selepas mencapai umur baligh di dunia",
        "optionB": "Sejak berada di alam arwah",
        "optionC": "Ketika berlakunya peristiwa Hijrah",
        "optionD": "Semasa berada di padang Mahsyar",
        "points": 1
      },
      {
        "id": "iaf-final-q2",
        "type": "MCQ",
        "question": "Apakah maksud perumpamaan “anak binatang yang lahir sempurna tanpa telinga yang terpotong” dalam hadis riwayat Bukhari dan Muslim mengenai fitrah kelahiran?",
        "optionA": "Manusia dilahirkan tanpa sebarang kecenderungan kepada kebenaran",
        "optionB": "Fitrah asal manusia lahir dalam keadaan suci mentauhidkan Allah sebelum diubah oleh pengaruh ibu bapa dan persekitaran",
        "optionC": "Agama seseorang manusia tidak boleh berubah walaupun dididik dengan ajaran syirik",
        "optionD": "Hanya haiwan ternakan yang kekal berada di atas landasan fitrah",
        "points": 1
      },
      {
        "id": "iaf-final-q3",
        "type": "MCQ",
        "question": "Seorang musafir diberikan kelonggaran (rukhsah) untuk memendekkan solat dan berbuka puasa ketika menghadapi kesukaran perjalanan berdasarkan prinsip “Allah menghendaki kemudahan bagi kamu” (Surah Al-Baqarah: 185). Situasi ini mempraktikkan ciri Islam yang bersifat:",
        "optionA": "Waqi'iyyah (Realistik)",
        "optionB": "'Alamiyyah (Sejagat)",
        "optionC": "Rabbaniyyah (Ketuhanan)",
        "optionD": "Ukhrawiyyah (Akhirat)",
        "points": 1
      },
      {
        "id": "iaf-final-q4",
        "type": "MCQ",
        "question": "Analisiskan kaitan antara pengharaman judi (al-Maysir) dalam Surah Al-Maidah ayat 90 dengan pensyariatan zakat dalam Surah At-Taubah ayat 103 dari sudut Maqasid Syariah.",
        "optionA": "Judi mengayakan semua pihak secara adil, manakala zakat mengurangkan harta perniagaan",
        "optionB": "Judi menzalimi pihak yang kalah dan mencetuskan permusuhan, manakala zakat menyucikan jiwa daripada sifat tamak serta membina jaringan bantuan sosial yang harmoni",
        "optionC": "Kedua-duanya bertujuan menjaga nasab keturunan (Hifz al-Nasl) semata-mata",
        "optionD": "Pengharaman judi tidak mempunyai sebarang gantian halal dalam sistem ekonomi Islam",
        "points": 1
      },
      {
        "id": "iaf-final-q5",
        "type": "MCQ",
        "question": "Seseorang berpendapat bahawa semua agama di dunia hari ini adalah sama rata kebenarannya di sisi Tuhan selagi penganutnya berbuat baik sesama manusia. Nilaikan pendapat ini berdasarkan Surah Ali 'Imran ayat 85 dan huraian Imam At-Tabari.",
        "optionA": "Pendapat itu tepat kerana Allah menerima semua bentuk ibadah tanpa mengira akidah",
        "optionB": "Pendapat itu tertolak kerana sesiapa yang mencari agama selain Islam selepas perutusan Nabi Muhammad SAW tidak akan diterima amalannya dan tergolong dalam kalangan orang yang rugi di akhirat",
        "optionC": "Pendapat itu boleh diterima sekiranya individu tersebut tidak pernah melakukan jenayah",
        "optionD": "Pendapat itu selari dengan konsep Rabbaniyyah dalam syariat Islam",
        "points": 1
      },
      {
        "id": "iaf-final-q6",
        "type": "MCQ",
        "question": "Anda diminta merangka satu modul bimbingan remaja bertemakan “Keseimbangan Dunia dan Akhirat” berpandukan Surah Al-Qasas ayat 77 (Ukhrawiyyah). Manakah antara rumusan aktiviti berikut yang paling menepati kehendak ayat tersebut?",
        "optionA": "Meninggalkan pelajaran akademik dan pekerjaan dunia sepenuhnya untuk berzikir sepanjang masa di dalam bilik",
        "optionB": "Mengejar kekayaan dunia dengan apa-apa cara sekalipun dan hanya bertaubat apabila sudah tua",
        "optionC": "Berusaha cemerlang dalam pelajaran dan kesihatan jasmani di dunia sambil menjaga ibadah, akhlak, serta keikhlasan demi meraih ganjaran akhirat",
        "optionD": "Mengasingkan urusan agama daripada urusan pergaulan harian di sekolah",
        "points": 1
      },
      {
        "id": "iaf-final-q7",
        "type": "TRUE_FALSE",
        "question": "Dalam karya Al-Khasa'is al-'Ammah li al-Islam, Dr. Yusuf Al-Qaradawi menghuraikan bahawa Rabbaniyyah merangkumi sumber wahyu daripada Allah (Rabbaniyyat al-Masdar) dan matlamat mencari keredhaan-Nya (Rabbaniyyat al-Ghayah).",
        "optionA": "BETUL",
        "optionB": "SALAH",
        "optionC": "",
        "optionD": "",
        "points": 1
      },
      {
        "id": "iaf-final-q8",
        "type": "TRUE_FALSE",
        "question": "Syariat Islam diturunkan untuk mematikan terus naluri semula jadi manusia seperti keinginan berkahwin dan mencari harta kekayaan.",
        "optionA": "BETUL",
        "optionB": "SALAH",
        "optionC": "",
        "optionD": "",
        "points": 1
      },
      {
        "id": "iaf-final-q9",
        "type": "TRUE_FALSE",
        "question": "Berbeza dengan kitab-kitab terdahulu yang terdedah kepada pengubahan tangan manusia (tahrif), mukjizat Al-Quran kekal terpelihara secara autentik menjadi hujah akal kebenaran Islam.",
        "optionA": "BETUL",
        "optionB": "SALAH",
        "optionC": "",
        "optionD": "",
        "points": 1
      },
      {
        "id": "iaf-final-q10",
        "type": "TRUE_FALSE",
        "question": "Sikap taksub perkauman yang merendahkan bangsa lain adalah bercanggah sama sekali dengan ciri 'Alamiyyah dalam ajaran Islam.",
        "optionA": "BETUL",
        "optionB": "SALAH",
        "optionC": "",
        "optionD": "",
        "points": 1
      },
      {
        "id": "iaf-final-q11-14",
        "type": "MATCHING",
        "question": "Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.",
        "optionA": "",
        "optionB": "",
        "optionC": "",
        "optionD": "",
        "leftItems": [
          {
            "key": "11",
            "text": "Konsep akidah Islam yang menyucikan Allah SWT daripada sebarang sekutu, anak atau sifat kekurangan makhluk."
          },
          {
            "key": "12",
            "text": "Istilah bagi saluran alternatif yang baik dan suci yang disediakan oleh Allah bagi menggantikan perkara yang diharamkan."
          },
          {
            "key": "13",
            "text": "Prinsip Maqasid Syariah yang dipelihara apabila seseorang Muslim menjauhi minuman beralkohol dan memilih jus buah-buahan yang halal."
          },
          {
            "key": "14",
            "text": "Ciri keistimewaan Islam apabila Al-Quran menjelaskan panduan menyeluruh merangkumi ibadah, muamalat, kekeluargaan dan kenegaraan (Surah An-Nahl: 89)."
          }
        ],
        "rightItems": [
          {
            "key": "P",
            "text": "Hifz al-'Aql (Memelihara Akal)"
          },
          {
            "key": "Q",
            "text": "Syumuliyyah (Lengkap dan Menyeluruh)"
          },
          {
            "key": "R",
            "text": "Tanzih"
          },
          {
            "key": "S",
            "text": "Al-Badil al-Halal (Gantian Halal)"
          }
        ],
        "subQuestionCount": 4,
        "points": 4
      },
      {
        "id": "iaf-final-q15",
        "type": "FILL_BLANK",
        "question": "Dalil Al-Quran yang mengisytiharkan bahawa Allah SWT telah menyempurnakan agama Islam, mencukupkan nikmat-Nya dan meredhai Islam sebagai agama umat manusia ialah {{blank}}.",
        "optionA": "",
        "optionB": "",
        "optionC": "",
        "optionD": "",
        "wordBank": [
          "Surah Al-Maidah ayat 3",
          "sedekah",
          "ketakwaan",
          "Surah Ar-Rum ayat 30",
          "riba",
          "keturunan"
        ],
        "points": 1
      },
      {
        "id": "iaf-final-q16",
        "type": "FILL_BLANK",
        "question": "Dalam Surah Al-Baqarah ayat 276, Allah SWT menegaskan bahawa Dia melenyapkan keberkatan harta hasil {{blank}} dan menyuburkan keberkatan amalan sedekah.",
        "optionA": "",
        "optionB": "",
        "optionC": "",
        "optionD": "",
        "wordBank": [
          "Surah Al-Maidah ayat 3",
          "sedekah",
          "ketakwaan",
          "Surah Ar-Rum ayat 30",
          "riba",
          "keturunan"
        ],
        "points": 1
      },
      {
        "id": "iaf-final-q17",
        "type": "FILL_BLANK",
        "question": "Selari dengan prinsip 'Alamiyyah yang menghapuskan diskriminasi warna kulit dan bangsa, ukuran kemuliaan seseorang manusia di sisi Allah SWT hanyalah berasaskan {{blank}}.",
        "optionA": "",
        "optionB": "",
        "optionC": "",
        "optionD": "",
        "wordBank": [
          "Surah Al-Maidah ayat 3",
          "sedekah",
          "ketakwaan",
          "Surah Ar-Rum ayat 30",
          "riba",
          "keturunan"
        ],
        "points": 1
      },
      {
        "id": "iaf-final-q18",
        "type": "MCQ",
        "question": "Bandingkan bagaimana hujah fitrah dalaman manusia (pandangan Ibnu Taymiyyah) dan bukti sejarah tamadun membuktikan bahawa manusia tidak boleh hidup tanpa agama. Pilih huraian yang paling tepat.",
        "optionA": "Fitrah manusia pada asalnya membenci sebarang peraturan Tuhan, manakala sejarah membuktikan rumah ibadat hanya dibina untuk tujuan pelancongan semata-mata.",
        "optionB": "Fitrah jiwa manusia bersifat aktif memerlukan tempat bergantung dan memohon perlindungan Tuhan terutamanya ketika ditimpa musibah, manakala bukti sejarah pula menunjukkan kewujudan binaan rumah ibadat dalam setiap kota tamadun manusia.",
        "optionC": "Fitrah manusia dilahirkan sebagai kertas kosong yang neutral tanpa sebarang pengakuan roh, manakala sejarah membuktikan agama hanya diperlukan oleh masyarakat kuno.",
        "optionD": "Fitrah manusia hanya memerlukan agama ketika usia tua, manakala rumah ibadat dibina semata-mata untuk tujuan politik dan pentadbiran negara.",
        "points": 1
      },
      {
        "id": "iaf-final-q19",
        "type": "MCQ",
        "question": "“Allah tidak mengharamkan ke atas hamba-Nya sesuatu perkara melainkan Dia telah menggantikannya dengan perkara halal yang lebih baik, lebih suci, dan mencukupi keperluan fitrah mereka.” (Ibnu Al-Qayyim). Pilih penilaian hujah yang paling tepat bagi membuktikan kebenaran kaedah di atas dalam kehidupan masyarakat hari ini.",
        "optionA": "Benar, kerana setiap kali syariat menutup pintu kemudaratan seperti pengharaman zina dan riba demi menjaga keturunan serta mengelakkan penindasan, Islam membuka pintu kebaikan yang bermaruah dan adil iaitu perkahwinan yang sah serta urusan jual beli patuh syariah.",
        "optionB": "Kurang tepat, kerana pengharaman arak dan judi menyebabkan manusia kehilangan sumber hiburan dan cara cepat menjadi kaya tanpa sebarang alternatif lain.",
        "optionC": "Benar, kerana umat Islam dibenarkan menghalalkan perkara haram pada bila-bila masa mengikut kehendak hawa nafsu masyarakat moden.",
        "optionD": "Benar, kerana setiap larangan dalam Islam hanya bersifat sementara dan boleh dikecualikan mengikut keselesaan individu tanpa syarat.",
        "points": 1
      },
      {
        "id": "iaf-final-q20",
        "type": "MCQ",
        "question": "Sebagai seorang pemimpin pelajar di sekolah yang berbilang kaum, pilih satu pelan tindakan dakwah bil-hal (melalui contoh teladan) yang paling berkesan untuk menonjolkan keindahan ciri Syumuliyyah, 'Alamiyyah dan Ukhrawiyyah Islam kepada rakan-rakan.",
        "optionA": "Hanya bergaul dan membantu rakan sebangsa sahaja serta mengabaikan kebersihan kelas kerana menganggap Islam hanya tertumpu kepada ibadah solat di surau.",
        "optionB": "Menunjukkan akhlak mulia, jujur dalam peperiksaan kerana yakin dengan pembalasan akhirat (Ukhrawiyyah), menjaga kebersihan dan disiplin diri secara menyeluruh (Syumuliyyah), serta menghormati dan menyantuni semua rakan tanpa mengira bangsa dengan penuh kebajikan ('Alamiyyah).",
        "optionC": "Memaksa rakan bukan Islam mengikuti kelas ibadah secara keras tanpa menunjukkan sebarang contoh tingkah laku yang baik dalam pergaulan seharian.",
        "optionD": "Mengadakan ceramah agama secara paksa kepada semua rakan tanpa mengira agama dan mengabaikan contoh teladan dalam kehidupan harian.",
        "points": 1
      }
    ]
  }
};

export const COURSE = DATA.COURSE as CourseInfo;
export const MODULES = DATA.MODULES as Module[];
export const FINAL_QUIZ = DATA.FINAL_QUIZ as Quiz;
export const FINAL_QUESTION_COUNT = FINAL_QUIZ.questions.reduce(
  (sum, question) => sum + (question.subQuestionCount ?? 1),
  0,
);

export function getModule(id: string): Module | undefined {
  return MODULES.find((m) => m.id === id);
}

export function getModuleByQuizId(quizId: string): Module | undefined {
  return MODULES.find((m) => m.quiz.id === quizId);
}

export function getSlide(moduleId: string, slideId: string): Slide | undefined {
  return getModule(moduleId)?.slides.find((s) => s.id === slideId);
}
