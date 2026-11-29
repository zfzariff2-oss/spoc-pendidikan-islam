/**
 * Menjana audio TTS menggunakan Edge TTS (percuma, tanpa API key).
 *
 * Prasyarat:
 *   python -m pip install --user edge-tts
 *
 * Jalankan:
 *   npm run generate:tts:edge
 *   npm run generate:tts:edge -- --force
 *
 * Fail yang sudah wujud akan dilangkau kecuali --force.
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { execFile } from "node:child_process";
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

const force = process.argv.includes("--force");
const outRoot = path.join(root, "public", "audio", "tts");
const titlesDir = path.join(outRoot, "titles");
const cardsDir = path.join(outRoot, "cards");
const questionsDir = path.join(outRoot, "questions");
fs.mkdirSync(titlesDir, { recursive: true });
fs.mkdirSync(cardsDir, { recursive: true });
fs.mkdirSync(questionsDir, { recursive: true });

const VOICE = "ms-MY-YasminNeural";
const RATE = "-5%";

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function existsNonEmpty(filePath) {
  return fs.existsSync(filePath) && fs.statSync(filePath).size > 1000;
}

function runEdge(text, outPath, label, attempt = 1) {
  if (!force && existsNonEmpty(outPath)) {
    console.log(`↷ skip ${label}`);
    return Promise.resolve();
  }

  return new Promise((resolve, reject) => {
    execFile(
      "python",
      [
        "-m",
        "edge_tts",
        "--voice",
        VOICE,
        `--rate=${RATE}`,
        "--text",
        text,
        "--write-media",
        outPath,
      ],
      { maxBuffer: 4 * 1024 * 1024 },
      async (error, _stdout, stderr) => {
        if (error) {
          if (attempt < 2) {
            console.warn(`… retry ${label}`);
            await sleep(1500);
            try {
              await runEdge(text, outPath, label, attempt + 1);
              resolve();
            } catch (retryError) {
              reject(retryError);
            }
            return;
          }
          reject(new Error(`Gagal ${label}: ${stderr || error.message}`));
          return;
        }
        if (!existsNonEmpty(outPath)) {
          reject(new Error(`Gagal ${label}: fail audio kosong.`));
          return;
        }
        console.log(`✓ ${label} (${Math.round(fs.statSync(outPath).size / 1024)} KB)`);
        await sleep(120);
        resolve();
      },
    );
  });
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
    label: "Solat Mercu Kejayaan",
    modules: T1_MODULES,
    finalQuiz: T1_FINAL,
  },
  {
    label: "Ketaatan Malaikat",
    modules: T2_MODULES,
    finalQuiz: T2_FINAL_QUIZ,
  },
];

for (const course of courses) {
  const slideCount = course.modules.reduce((total, module) => total + module.slides.length, 0);
  const cardCount = course.modules.reduce(
    (total, module) => total + module.slides.reduce((sum, slide) => sum + slide.body.length, 0),
    0,
  );
  console.log(`\n=== ${course.label}: ${slideCount} tajuk, ${cardCount} kad ===`);

  for (const module of course.modules) {
    for (const slide of module.slides) {
      await runEdge(
        normalizeTtsText(`${slide.title}.`),
        path.join(titlesDir, `${slide.id}.mp3`),
        `${slide.id}-title`,
      );

      const variant = slideCardVariant(module.order, slide.type);
      for (let index = 0; index < slide.body.length; index++) {
        const text =
          index === 0 && slide.narration
            ? slide.narration
            : narrationForCard(slide.body[index], index, variant);
        await runEdge(
          normalizeTtsText(text),
          path.join(cardsDir, `${slide.id}-${index}.mp3`),
          `${slide.id}-${index}`,
        );
      }
    }
  }

  const questions = [
    ...course.modules.flatMap((module) => module.quiz.questions),
    ...course.finalQuiz.questions,
  ];
  console.log(`--- ${questions.length} soalan ---`);
  for (const question of questions) {
    await runEdge(
      questionNarration(question),
      path.join(questionsDir, `${question.id}.mp3`),
      question.id,
    );
  }
}

console.log("\nSelesai.");
