/**
 * Menjana audio Google Cloud TTS untuk tajuk slaid, setiap kad slaid dan soalan
 * bagi SEMUA kursus (T1 + T2).
 *
 * Key TIDAK disimpan dalam repo. Jalankan:
 *   GOOGLE_TTS_API_KEY="..." node scripts/generate-google-tts.mjs
 *   GOOGLE_TTS_API_KEY="..." node scripts/generate-google-tts.mjs --course=t2
 *
 * Guna --force untuk jana semula fail sedia ada.
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { normalizeTtsText } from "../src/lib/ttsText.ts";
import { narrationForCard, slideCardVariant } from "../src/lib/cardText.ts";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(here, "..");
const { MODULES: T1_MODULES, FINAL_QUIZ: T1_FINAL } = await import(
  "../src/content/course.ts"
);
const { T2_MODULES, T2_FINAL_QUIZ } = await import(
  "../src/content/ketaatanMalaikatCourse.ts"
);
const {
  IAF_MODULES,
  IAF_FINAL_QUIZ,
} = await import("../src/content/islamAgamaFitrahCourse.ts");

const API_KEY = process.env.GOOGLE_TTS_API_KEY;
if (!API_KEY) {
  console.error("RALAT: set GOOGLE_TTS_API_KEY dahulu.");
  process.exit(1);
}

const force = process.argv.includes("--force");
const courseArg = process.argv.find((arg) => arg.startsWith("--course="));
const courseFilter = courseArg ? courseArg.split("=")[1] : null;

const outRoot = path.join(root, "public", "audio", "tts");
const titlesDir = path.join(outRoot, "titles");
const cardsDir = path.join(outRoot, "cards");
const questionsDir = path.join(outRoot, "questions");
fs.mkdirSync(titlesDir, { recursive: true });
fs.mkdirSync(cardsDir, { recursive: true });
fs.mkdirSync(questionsDir, { recursive: true });

const VOICE = "ms-MY-Wavenet-A";
/** Suara selang-seli lelaki/perempuan mengikut modul. */
const MODULE_VOICES = [
  "ms-MY-Wavenet-A", // Modul 1 — perempuan
  "ms-MY-Wavenet-B", // Modul 2 — lelaki
  "ms-MY-Wavenet-C", // Modul 3 — perempuan
  "ms-MY-Wavenet-D", // Modul 4 — lelaki
];
/** Kursus yang menggunakan suara bergilir mengikut modul. */
const ALTERNATING_COURSES = new Set(["iaf", "t2"]);

function moduleVoice(courseKey, moduleOrder) {
  if (!ALTERNATING_COURSES.has(courseKey)) return VOICE;
  return MODULE_VOICES[(moduleOrder - 1) % MODULE_VOICES.length];
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function synthesize(text, outPath, label, voice = VOICE, attempt = 1) {
  if (!force && fs.existsSync(outPath) && fs.statSync(outPath).size > 1000) {
    console.log(`↷ skip ${label}`);
    return;
  }

  const body = {
    input: { text },
    voice: { languageCode: "ms-MY", name: voice },
    audioConfig: { audioEncoding: "MP3", speakingRate: 0.95, pitch: 0 },
  };

  const res = await fetch(
    `https://texttospeech.googleapis.com/v1/text:synthesize?key=${encodeURIComponent(API_KEY)}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    },
  );

  if (!res.ok) {
    const detail = await res.text();
    if ((res.status === 429 || res.status >= 500) && attempt < 3) {
      console.warn(`… retry ${label} (${res.status})`);
      await sleep(2000 * attempt);
      return synthesize(text, outPath, label, voice, attempt + 1);
    }
    throw new Error(`Gagal ${label}: HTTP ${res.status} ${detail.slice(0, 300)}`);
  }

  const json = await res.json();
  if (!json.audioContent) {
    throw new Error(`Gagal ${label}: audioContent tiada.`);
  }
  const buffer = Buffer.from(json.audioContent, "base64");
  fs.writeFileSync(outPath, buffer);
  console.log(`✓ ${label} (${Math.round(buffer.length / 1024)} KB)`);
  await sleep(160);
}

function questionNarration(question) {
  const type = question.type ?? "MCQ";
  let text = question.question.replace(/\{\{blank\}\}/g, "kosong");

  if (type === "MCQ") {
    const options = [question.optionA, question.optionB, question.optionC, question.optionD]
      .map((option, index) => ({ option, key: "ABCD"[index] }))
      .filter(({ option }) => option && option.trim())
      .map(({ option, key }) => `Pilihan ${key}. ${option}`)
      .join(". ");
    text += `. ${options}.`;
  } else if (type === "TRUE_FALSE") {
    text += ". Pilih betul atau salah.";
  } else if (type === "FILL_BLANK") {
    text += `. Pilihan jawapan: ${(question.wordBank ?? []).join(", ")}.`;
  } else if (type === "MATCHING") {
    const left = (question.leftItems ?? [])
      .map((item) => `${item.key}. ${item.text}`)
      .join(". ");
    const right = (question.rightItems ?? [])
      .map((item) => `${item.key}. ${item.text}`)
      .join(". ");
    text += `. Ruang A: ${left}. Ruang B: ${right}.`;
  }

  return normalizeTtsText(text);
}

const courses = [
  {
    key: "iaf",
    label: "Islam Agama Fitrah",
    modules: IAF_MODULES,
    finalQuiz: IAF_FINAL_QUIZ,
  },
  {
    key: "t1",
    label: "Solat Mercu Kejayaan",
    modules: T1_MODULES,
    finalQuiz: T1_FINAL,
  },
  {
    key: "t2",
    label: "Ketaatan Malaikat",
    modules: T2_MODULES,
    finalQuiz: T2_FINAL_QUIZ,
  },
].filter((course) => !courseFilter || course.key === courseFilter);

for (const course of courses) {
  const slideCount = course.modules.reduce((total, module) => total + module.slides.length, 0);
  const cardCount = course.modules.reduce(
    (total, module) => total + module.slides.reduce((sum, slide) => sum + slide.body.length, 0),
    0,
  );
  console.log(`\n=== ${course.label}: ${slideCount} tajuk, ${cardCount} kad ===`);

  for (const module of course.modules) {
    const voice = moduleVoice(course.key, module.order);
    for (const slide of module.slides) {
      await synthesize(
        normalizeTtsText(`${slide.title}.`),
        path.join(titlesDir, `${slide.id}.mp3`),
        `${slide.id}-title`,
        voice,
      );

      const variant = slideCardVariant(module.order, slide.type);
      for (let index = 0; index < slide.body.length; index++) {
        const text =
          index === 0 && slide.narration
            ? slide.narration
            : narrationForCard(slide.body[index], index, variant);
        await synthesize(
          normalizeTtsText(text),
          path.join(cardsDir, `${slide.id}-${index}.mp3`),
          `${slide.id}-${index}`,
          voice,
        );
      }
    }
  }

  const questions = [
    ...course.modules.flatMap((module) =>
      module.quiz.questions.map((question) => ({
        question,
        voice: moduleVoice(course.key, module.order),
      })),
    ),
    ...course.finalQuiz.questions.map((question) => ({
      question,
      voice: ALTERNATING_COURSES.has(course.key)
        ? moduleVoice(course.key, course.modules.length)
        : VOICE,
    })),
  ];
  console.log(`--- ${questions.length} soalan ---`);
  for (const { question, voice } of questions) {
    await synthesize(
      questionNarration(question),
      path.join(questionsDir, `${question.id}.mp3`),
      question.id,
      voice,
    );
  }
}

console.log("\nSelesai.");
