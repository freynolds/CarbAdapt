/**
 * Writes JSON catalogs the iOS app loads at runtime.
 * Sentences stay in packages/i18n and packages/contracts. This script copies them.
 */
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "../../..");
const outDir = join(root, "apps/ios/CarbAdapt/Resources");
mkdirSync(outDir, { recursive: true });

function parseMessages(source) {
  const start = source.indexOf("export const messages = {");
  if (start < 0) throw new Error("messages object missing");
  const body = source.slice(start);
  const catalogs = { en: {}, es: {}, pt: {} };
  const entry =
    /"([^"]+)":\s*\{\s*en:\s*"((?:\\.|[^"\\])*)"\s*,\s*es:\s*"((?:\\.|[^"\\])*)"\s*,\s*pt:\s*"((?:\\.|[^"\\])*)"\s*,?\s*\}/gs;
  let match;
  while ((match = entry.exec(body))) {
    const [, id, en, es, pt] = match;
    catalogs.en[id] = unescape(en);
    catalogs.es[id] = unescape(es);
    catalogs.pt[id] = unescape(pt);
  }
  if (Object.keys(catalogs.en).length < 100) {
    throw new Error(`parsed only ${Object.keys(catalogs.en).length} messages`);
  }
  return catalogs;
}

function unescape(value) {
  return value.replace(/\\"/g, '"').replace(/\\n/g, "\n").replace(/\\\\/g, "\\");
}

function parseHttpErrors(source) {
  const codes = {};
  const enumBlock = source.slice(
    source.indexOf("export enum HttpErrorCode"),
    source.indexOf("export const HTTP_STATUS_BY_CODE"),
  );
  for (const match of enumBlock.matchAll(/(\w+)\s*=\s*"([^"]+)"/g)) {
    codes[match[1]] = match[2];
  }
  const messages = {};
  const msgBlock = source.slice(
    source.indexOf("export const HTTP_ERROR_MESSAGE"),
    source.indexOf("export interface HttpErrorBody"),
  );
  for (const match of msgBlock.matchAll(/\[HttpErrorCode\.(\w+)\]:\s*"((?:\\.|[^"\\])*)"/g)) {
    messages[codes[match[1]]] = unescape(match[2]);
  }
  return { codes, messages };
}

function parseContractMessages(source) {
  const breakfast = {};
  const block = source.slice(
    source.indexOf("export const BreakfastNote"),
    source.indexOf("export const SWEAT_RATE_FORMULA"),
  );
  for (const match of block.matchAll(/(\w+):\s*\n?\s*"((?:\\.|[^"\\])*)"/g)) {
    breakfast[match[1]] = unescape(match[2]);
  }
  const formula = source.match(/SWEAT_RATE_FORMULA = "((?:\\.|[^"\\])*)"/);
  const fixture = source.match(/FIXTURE_ENGINE_VERSION = "((?:\\.|[^"\\])*)"/);
  return {
    breakfastNote: breakfast,
    sweatRateFormula: formula ? unescape(formula[1]) : "",
    fixtureEngineVersion: fixture ? unescape(fixture[1]) : "fixture",
    connectionProviderOrder: ["GARMIN", "TRAININGPEAKS", "STRAVA"],
    connectionStatus: { Connected: "CONNECTED", Disconnected: "DISCONNECTED", Revoked: "REVOKED" },
    dataProvider: { TrainingPeaks: "TRAININGPEAKS", Garmin: "GARMIN", Strava: "STRAVA" },
  };
}

const messages = parseMessages(readFileSync(join(root, "packages/i18n/src/messages.ts"), "utf8"));
const http = parseHttpErrors(readFileSync(join(root, "packages/contracts/src/http-errors.ts"), "utf8"));
const contract = parseContractMessages(
  readFileSync(join(root, "packages/contracts/src/messages.ts"), "utf8"),
);

writeFileSync(join(outDir, "Copy.json"), JSON.stringify(messages, null, 2) + "\n");
writeFileSync(join(outDir, "HttpErrors.json"), JSON.stringify(http, null, 2) + "\n");
writeFileSync(join(outDir, "ContractMessages.json"), JSON.stringify(contract, null, 2) + "\n");
console.log(
  `wrote ${Object.keys(messages.en).length} messages, ${Object.keys(http.messages).length} error strings`,
);
