var __create = Object.create;
var __defProp = Object.defineProperty;
var __getOwnPropDesc = Object.getOwnPropertyDescriptor;
var __getOwnPropNames = Object.getOwnPropertyNames;
var __getProtoOf = Object.getPrototypeOf;
var __hasOwnProp = Object.prototype.hasOwnProperty;
var __copyProps = (to, from, except, desc) => {
  if (from && typeof from === "object" || typeof from === "function") {
    for (let key of __getOwnPropNames(from))
      if (!__hasOwnProp.call(to, key) && key !== except)
        __defProp(to, key, { get: () => from[key], enumerable: !(desc = __getOwnPropDesc(from, key)) || desc.enumerable });
  }
  return to;
};
var __toESM = (mod, isNodeMode, target) => (target = mod != null ? __create(__getProtoOf(mod)) : {}, __copyProps(
  // If the importer is in node compatibility mode or this is not an ESM
  // file that has been converted to a CommonJS file using a Babel-
  // compatible transform (i.e. "__esModule" has not been set), then set
  // "default" to the CommonJS "module.exports" for node compatibility.
  isNodeMode || !mod || !mod.__esModule ? __defProp(target, "default", { value: mod, enumerable: true }) : target,
  mod
));

// src/main/danmu/server.ts
var import_node_http2 = __toESM(require("node:http"));

// src/main/danmu/codec.ts
var import_node_zlib = require("node:zlib");

// src/shared/hash.ts
var encoder = new TextEncoder();
function toBytes(input) {
  return typeof input === "string" ? encoder.encode(input) : input;
}
function utf8ToBase64(input) {
  const bytes = encoder.encode(input);
  let binary = "";
  for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]);
  return btoa(binary);
}
var MD5_SHIFT = [
  7,
  12,
  17,
  22,
  7,
  12,
  17,
  22,
  7,
  12,
  17,
  22,
  7,
  12,
  17,
  22,
  5,
  9,
  14,
  20,
  5,
  9,
  14,
  20,
  5,
  9,
  14,
  20,
  5,
  9,
  14,
  20,
  4,
  11,
  16,
  23,
  4,
  11,
  16,
  23,
  4,
  11,
  16,
  23,
  4,
  11,
  16,
  23,
  6,
  10,
  15,
  21,
  6,
  10,
  15,
  21,
  6,
  10,
  15,
  21,
  6,
  10,
  15,
  21
];
var MD5_K = Array.from({ length: 64 }, (_, i) => Math.floor(Math.abs(Math.sin(i + 1)) * 4294967296) >>> 0);
function rotl(value, shift) {
  return (value << shift | value >>> 32 - shift) >>> 0;
}
function leHex(word) {
  let out = "";
  for (let i = 0; i < 4; i++) out += (word >>> i * 8 & 255).toString(16).padStart(2, "0");
  return out;
}
function md5Hex(input) {
  const src = toBytes(input);
  const bitLen = src.length * 8;
  const paddedLen = ((src.length + 8 >>> 6) + 1) * 64;
  const buf = new Uint8Array(paddedLen);
  buf.set(src);
  buf[src.length] = 128;
  const view = new DataView(buf.buffer);
  view.setUint32(paddedLen - 8, bitLen >>> 0, true);
  view.setUint32(paddedLen - 4, Math.floor(bitLen / 4294967296) >>> 0, true);
  let a0 = 1732584193;
  let b0 = 4023233417;
  let c0 = 2562383102;
  let d0 = 271733878;
  const m = new Uint32Array(16);
  for (let offset = 0; offset < paddedLen; offset += 64) {
    for (let j = 0; j < 16; j++) m[j] = view.getUint32(offset + j * 4, true);
    let a = a0, b = b0, c = c0, d = d0;
    for (let i = 0; i < 64; i++) {
      let f = 0, g = 0;
      if (i < 16) {
        f = b & c | ~b & d;
        g = i;
      } else if (i < 32) {
        f = d & b | ~d & c;
        g = 5 * i + 1 & 15;
      } else if (i < 48) {
        f = b ^ c ^ d;
        g = 3 * i + 5 & 15;
      } else {
        f = c ^ (b | ~d);
        g = 7 * i & 15;
      }
      const temp = d;
      d = c;
      c = b;
      b = b + rotl(a + f + MD5_K[i] + m[g] >>> 0, MD5_SHIFT[i]) >>> 0;
      a = temp;
    }
    a0 = a0 + a >>> 0;
    b0 = b0 + b >>> 0;
    c0 = c0 + c >>> 0;
    d0 = d0 + d >>> 0;
  }
  return leHex(a0) + leHex(b0) + leHex(c0) + leHex(d0);
}
function isPrime(n) {
  for (let d = 2; d * d <= n; d++) if (n % d === 0) return false;
  return n > 1;
}
var PRIMES = [];
for (let candidate = 2; PRIMES.length < 64; candidate++) if (isPrime(candidate)) PRIMES.push(candidate);
var SHA256_H = PRIMES.slice(0, 8).map((p) => Math.floor(Math.sqrt(p) % 1 * 4294967296) >>> 0);
var SHA256_K = PRIMES.map((p) => Math.floor(Math.cbrt(p) % 1 * 4294967296) >>> 0);

// src/main/danmu/types.ts
var PLATFORM_LABELS = {
  tencent: "\u817E\u8BAF\u89C6\u9891",
  iqiyi: "\u7231\u5947\u827A",
  youku: "\u4F18\u9177",
  mango: "\u8292\u679CTV",
  bilibili: "\u54D4\u54E9\u54D4\u54E9"
};
var MAX_COMMENTS_PER_EPISODE = 6e3;
var MAX_SEGMENTS_PER_EPISODE = 180;
var MAX_COMMENT_TEXT_LENGTH = 80;

// src/main/danmu/codec-pure.ts
function md5(input) {
  return md5Hex(input);
}
var HTML_ENTITY_MAP = {
  amp: "&",
  lt: "<",
  gt: ">",
  quot: '"',
  apos: "'",
  nbsp: " "
};
function decodeHtmlEntities(input) {
  if (!input || !input.includes("&")) return input;
  return input.replace(/&(#x?[0-9a-fA-F]+|[a-zA-Z]+);/g, (full, entity) => {
    if (entity[0] === "#") {
      const code = entity[1]?.toLowerCase() === "x" ? parseInt(entity.slice(2), 16) : parseInt(entity.slice(1), 10);
      if (Number.isFinite(code) && code > 0 && code <= 1114111) {
        try {
          return String.fromCodePoint(code);
        } catch {
          return full;
        }
      }
      return full;
    }
    return HTML_ENTITY_MAP[entity.toLowerCase()] ?? full;
  });
}
function rgbToInt(rgb) {
  if (!rgb || typeof rgb !== "object") return -1;
  const r = Number(rgb.r), g = Number(rgb.g), b = Number(rgb.b);
  if (!Number.isFinite(r) || !Number.isFinite(g) || !Number.isFinite(b)) return -1;
  return (Math.max(0, Math.min(255, Math.round(r))) << 16 | Math.max(0, Math.min(255, Math.round(g))) << 8 | Math.max(0, Math.min(255, Math.round(b)))) >>> 0;
}
function parseColorInt(value, fallback = 16777215) {
  if (typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= 16777215) {
    return Math.floor(value);
  }
  if (typeof value === "string") {
    const trimmed = value.trim();
    if (!trimmed) return fallback;
    if (trimmed.startsWith("#")) {
      const hex = trimmed.slice(1);
      if (/^[0-9a-f]{6}$/i.test(hex)) return parseInt(hex, 16);
      if (/^[0-9a-f]{8}$/i.test(hex)) return parseInt(hex.slice(2), 16);
      return fallback;
    }
    if (/^0x[0-9a-f]{6,8}$/i.test(trimmed)) {
      const hex = trimmed.slice(2);
      return parseInt(hex.length === 8 ? hex.slice(2) : hex, 16);
    }
    const rgbMatch = /^rgba?\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})(?:\s*,\s*[\d.]+)?\s*\)$/i.exec(trimmed);
    if (rgbMatch) {
      const rgb = rgbToInt({ r: Number(rgbMatch[1]), g: Number(rgbMatch[2]), b: Number(rgbMatch[3]) });
      return rgb >= 0 ? rgb : fallback;
    }
    if (/^[0-9a-f]{6}$/i.test(trimmed)) {
      const parsed2 = parseInt(trimmed, 16);
      return Number.isFinite(parsed2) ? parsed2 : fallback;
    }
    if (/^[0-9a-f]{8}$/i.test(trimmed)) {
      const parsed2 = parseInt(trimmed.slice(2), 16);
      return Number.isFinite(parsed2) ? parsed2 : fallback;
    }
    const parsed = parseInt(trimmed, 10);
    return Number.isFinite(parsed) && parsed >= 0 && parsed <= 16777215 ? parsed : fallback;
  }
  return fallback;
}
function normalizeMode(mode) {
  if (mode === 4) return 4;
  if (mode === 5) return 5;
  return 1;
}
function readVarint(bytes, offset) {
  let result = 0;
  let factor = 1;
  let pos = offset;
  while (pos < bytes.length && pos - offset < 10) {
    const b = bytes[pos++];
    result += (b & 127) * factor;
    if ((b & 128) === 0) break;
    factor *= 128;
  }
  return [result, pos];
}
function readLengthDelimited(bytes, offset) {
  const [length, start] = readVarint(bytes, offset);
  const end = Math.min(bytes.length, start + Math.max(0, length));
  return [bytes.subarray(start, end), end];
}
function skipField(bytes, offset, wireType) {
  switch (wireType) {
    case 0:
      return readVarint(bytes, offset)[1];
    case 1:
      return offset + 8;
    case 2:
      return readLengthDelimited(bytes, offset)[1];
    case 5:
      return offset + 4;
    default:
      return -1;
  }
}
var utf8Decoder = new TextDecoder("utf-8");
function parseBilibiliDanmakuBytes(bytes) {
  const out = [];
  let offset = 0;
  while (offset < bytes.length) {
    const [key, afterKey] = readVarint(bytes, offset);
    const fieldNumber = key >>> 3;
    const wireType = key & 7;
    offset = afterKey;
    if (fieldNumber !== 1 || wireType !== 2) {
      const skipped = skipField(bytes, offset, wireType);
      if (skipped <= offset || skipped > bytes.length) break;
      offset = skipped;
      continue;
    }
    const [msgBytes, nextOffset] = readLengthDelimited(bytes, offset);
    offset = nextOffset;
    let inner = 0;
    let progress = 0;
    let mode = 1;
    let color = 16777215;
    let content = "";
    let likes = 0;
    while (inner < msgBytes.length) {
      const [tag, afterTag] = readVarint(msgBytes, inner);
      const fn = tag >>> 3;
      const wt = tag & 7;
      inner = afterTag;
      if (wt === 0) {
        const [val, next] = readVarint(msgBytes, inner);
        inner = next;
        if (fn === 2) progress = val;
        else if (fn === 3) mode = val;
        else if (fn === 5) color = val;
        else if (fn === 15) likes = val;
      } else if (wt === 2) {
        const [valBytes, next] = readLengthDelimited(msgBytes, inner);
        inner = next;
        if (fn === 7) content = utf8Decoder.decode(valBytes);
      } else {
        const skipped = skipField(msgBytes, inner, wt);
        if (skipped <= inner || skipped > msgBytes.length) break;
        inner = skipped;
      }
    }
    if (content) {
      out.push({
        time: Math.max(0, progress / 1e3),
        mode: normalizeMode(mode),
        color: parseColorInt(color),
        text: content,
        likes
      });
    }
  }
  return out;
}
function parseIqiyiProtoFields(bytes) {
  const fields = [];
  let offset = 0;
  while (offset < bytes.length) {
    const [key, afterKey] = readVarint(bytes, offset);
    offset = afterKey;
    const number = key >>> 3;
    const wireType = key & 7;
    if (number === 0) break;
    if (wireType === 0) {
      const [val, next] = readVarint(bytes, offset);
      fields.push({ number, wireType, value: String(val) });
      offset = next;
    } else if (wireType === 1) {
      offset += 8;
    } else if (wireType === 2) {
      const [raw, next] = readLengthDelimited(bytes, offset);
      fields.push({ number, wireType, bytes: raw, value: utf8Decoder.decode(raw) });
      offset = next;
    } else if (wireType === 5) {
      offset += 4;
    } else {
      break;
    }
  }
  return fields;
}
function parseIqiyiProtoDanmu(bytes) {
  const out = [];
  const fields = parseIqiyiProtoFields(bytes);
  for (const field of fields) {
    if (field.number !== 6 || !field.bytes) continue;
    const block = parseIqiyiProtoFields(field.bytes);
    const blockShowTime = block.find((f) => f.number === 1)?.value ?? "0";
    for (const itemField of block) {
      if (itemField.number !== 2 || !itemField.bytes) continue;
      const item = parseIqiyiProtoFields(itemField.bytes);
      const content = item.find((f) => f.number === 2)?.value;
      if (!content) continue;
      const showTime = parseFloat(item.find((f) => f.number === 6)?.value || blockShowTime || "0");
      const colorHex = item.find((f) => f.number === 8)?.value || "ffffff";
      const likeCount = parseInt(item.find((f) => f.number === 14)?.value || "0", 10) || 0;
      out.push({
        time: Number.isFinite(showTime) && showTime >= 0 ? showTime : 0,
        mode: 1,
        color: parseColorInt(colorHex),
        text: decodeHtmlEntities(content),
        likes: likeCount
      });
    }
  }
  return out;
}
function parseIqiyiXmlDanmu(xml) {
  const extract = (tag) => {
    const reg = new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`, "g");
    const res = [];
    let match;
    while ((match = reg.exec(xml)) !== null) res.push(match[1] ?? "");
    return res;
  };
  const contents = extract("content");
  const showTimes = extract("showTime");
  const colors = extract("color");
  const likes = extract("likeCount");
  const out = [];
  for (let i = 0; i < contents.length; i++) {
    const text = decodeHtmlEntities(contents[i] ?? "").trim();
    if (!text) continue;
    const t = parseFloat(showTimes[i] ?? "0");
    out.push({
      time: Number.isFinite(t) && t >= 0 ? t : 0,
      mode: 1,
      color: parseColorInt(colors[i] ?? "ffffff"),
      text,
      likes: parseInt(likes[i] ?? "0", 10) || 0
    });
  }
  return out;
}
function parseIqiyiDecompressedPayload(payload) {
  if (!payload.length) return [];
  if (payload[0] === 60) return parseIqiyiXmlDanmu(utf8Decoder.decode(payload));
  return parseIqiyiProtoDanmu(payload);
}
function timeToSeconds(raw) {
  if (!raw) return 0;
  const parts = raw.trim().split(":").map(Number);
  if (parts.some((n) => !Number.isFinite(n) || n < 0)) return 0;
  if (parts.length === 3) return parts[0] * 3600 + parts[1] * 60 + parts[2];
  if (parts.length === 2) return parts[0] * 60 + parts[1];
  return parts[0] ?? 0;
}
function normalizeAndThinDanmu(raw, maxComments = MAX_COMMENTS_PER_EPISODE) {
  const totalRaw = raw.length;
  if (!totalRaw) return { comments: [], totalRaw: 0 };
  const bucketSeen = /* @__PURE__ */ new Map();
  for (const item of raw) {
    if (!Number.isFinite(item.time) || item.time < 0) continue;
    const cleanText = item.text.replace(/[\r\n\t]+/g, " ").trim();
    if (!cleanText) continue;
    const text = cleanText.length > MAX_COMMENT_TEXT_LENGTH ? cleanText.slice(0, MAX_COMMENT_TEXT_LENGTH) : cleanText;
    const bucket = Math.floor(item.time / 30);
    const key = `${bucket}:${text}`;
    const existing = bucketSeen.get(key);
    if (!existing) {
      bucketSeen.set(key, {
        time: Math.round(item.time * 100) / 100,
        mode: normalizeMode(item.mode),
        color: parseColorInt(item.color),
        text,
        likes: item.likes ?? 0
      });
    } else {
      if (item.time < existing.time) existing.time = Math.round(item.time * 100) / 100;
      if ((item.likes ?? 0) > (existing.likes ?? 0)) {
        existing.likes = item.likes;
        existing.color = parseColorInt(item.color);
      }
    }
  }
  const deduped = Array.from(bucketSeen.values()).sort((a, b) => a.time - b.time);
  let selected = deduped;
  if (maxComments > 0 && deduped.length > maxComments) {
    const interval = deduped.length / maxComments;
    selected = new Array(maxComments);
    for (let i = 0; i < maxComments; i++) {
      selected[i] = deduped[Math.floor(i * interval)];
    }
  }
  const comments = selected.map((c) => [c.time, c.mode, c.color, c.text]);
  return { comments, totalRaw };
}

// src/main/danmu/codec.ts
function decompressBrotli(bytes) {
  return (0, import_node_zlib.brotliDecompressSync)(bytes);
}
function decompressByEncoding(bytes, contentEncoding) {
  const enc = (contentEncoding ?? "").toLowerCase().trim();
  if (!enc || enc === "identity") return bytes;
  try {
    if (enc.includes("br")) return (0, import_node_zlib.brotliDecompressSync)(bytes);
    if (enc.includes("gzip")) return (0, import_node_zlib.gunzipSync)(bytes);
    if (enc.includes("deflate")) {
      try {
        return (0, import_node_zlib.inflateSync)(bytes);
      } catch {
        return (0, import_node_zlib.inflateRawSync)(bytes);
      }
    }
  } catch {
    return bytes;
  }
  return bytes;
}

// src/main/danmu/matcher.ts
var DIGITS = {
  \u96F6: 0,
  \u4E00: 1,
  \u4E8C: 2,
  \u4E24: 2,
  \u4E09: 3,
  \u56DB: 4,
  \u4E94: 5,
  \u516D: 6,
  \u4E03: 7,
  \u516B: 8,
  \u4E5D: 9,
  \u58F9: 1,
  \u8CB3: 2,
  \u53C3: 3,
  \u8086: 4,
  \u4F0D: 5,
  \u9678: 6,
  \u67D2: 7,
  \u634C: 8,
  \u7396: 9
};
var UNITS = { \u5341: 10, \u767E: 100, \u5343: 1e3, \u62FE: 10, \u4F70: 100, \u4EDF: 1e3 };
function convertChineseNumber(raw) {
  if (/^\d+$/.test(raw)) return Number(raw);
  let result = 0;
  let current = 0;
  let lastUnit = 1;
  for (const char of raw) {
    if (DIGITS[char] !== void 0) {
      current = DIGITS[char];
    } else if (UNITS[char] !== void 0) {
      const unit = UNITS[char];
      if (current === 0) current = 1;
      if (unit >= lastUnit) result = current * unit;
      else result += current * unit;
      lastUnit = unit;
      current = 0;
    }
  }
  if (current > 0) result += current;
  return result;
}
function sanitizeSearchKeyword(str) {
  return String(str || "").replace(/[\u200B-\u200F\uFEFF]/g, "").trim();
}
function stripNonTitleChars(str) {
  if (!str) return "";
  return str.normalize("NFKC").replace(/[^\u4e00-\u9fa5\u3400-\u4DBF\u3040-\u30ff\uAC00-\uD7AFa-zA-Z0-9]/g, "").toLowerCase();
}
function getExplicitSeasonNumber(text) {
  if (!text) return null;
  const match = text.match(/(?:第\s*([0-9一二两三四五六七八九十百千万]+)\s*[季期部])|(?:S(?:eason)?\s*(\d+))|(?:Part\s*(\d+))/i);
  if (!match) return null;
  const token = match[1] || match[2] || match[3];
  if (!token) return null;
  const num = convertChineseNumber(token);
  return num > 0 ? num : null;
}
function stripSeasonSuffix(text) {
  return text.replace(/(?:season|s|第)\s*[0-9一二两三四五六七八九十]+\s*(?:季|期|部(?!分))?/gi, "").trim();
}
function extractEpisodeNumberFromTitle(title) {
  if (!title) return null;
  const clean = title.trim();
  if (/^\d{1,4}$/.test(clean)) return parseInt(clean, 10);
  const cn = clean.match(/第\s*0*(\d{1,4})\s*[集话回期]/);
  if (cn) return parseInt(cn[1], 10);
  const en = clean.match(/(?:^|\b)(?:EP|E)\s*0*(\d{1,4})(?:\b|$)/i);
  if (en) return parseInt(en[1], 10);
  const trailing = clean.match(/_0*(\d{1,4})$/);
  if (trailing) return parseInt(trailing[1], 10);
  return null;
}
function titleMatches(title, query, parsedSeason = null, threshold = 0.8) {
  if (!title || !query) return false;
  const t = stripNonTitleChars(title);
  const q = stripNonTitleChars(query);
  if (!t || !q) return false;
  const querySeason = parsedSeason !== null ? parsedSeason : getExplicitSeasonNumber(query);
  if (querySeason !== null) {
    const titleSeason = getExplicitSeasonNumber(title);
    if (querySeason > 1 && titleSeason !== null && titleSeason !== querySeason) return false;
    if (querySeason === 1 && titleSeason !== null && titleSeason !== 1) return false;
  }
  const qList = [q];
  if (querySeason !== null && parsedSeason === null) {
    const stripped = stripNonTitleChars(stripSeasonSuffix(query));
    if (stripped && stripped !== q) qList.push(stripped);
  }
  if (qList.some((kw) => t.includes(kw) || kw.includes(t))) return true;
  return qList.some((kw) => {
    if (Math.abs(t.length - kw.length) > Math.max(t.length, kw.length) * 0.7 || /^[a-z0-9]+$/.test(kw)) {
      return false;
    }
    let matched = 0;
    let idx = 0;
    for (const ch of kw) {
      const found = t.indexOf(ch, idx);
      if (found !== -1) {
        matched++;
        idx = found + 1;
      }
    }
    return matched / kw.length >= threshold;
  });
}
function mapMediaTypeToChinese(type) {
  switch (type) {
    case "movie":
      return "\u7535\u5F71";
    case "tv":
      return "\u7535\u89C6\u5267";
    case "anime":
      return "\u52A8\u6F2B";
    case "variety":
      return "\u7EFC\u827A";
    case "doc":
      return "\u7EAA\u5F55\u7247";
    default:
      return void 0;
  }
}
function movieTitle(value) {
  return stripNonTitleChars(value).replace(/剧场版|劇場版|电影版|電影版/g, "").replace(/(?:普通话|普通話|国语|國語|日语|日語|原声|原聲|粤语|粵語|英语|英語)(?:配音)?版?$/, "");
}
function movieScore(candidate, title, aliases) {
  if (/电视剧|剧集|综艺|连续剧/.test(candidate.type ?? "")) return -1;
  if ((candidate.episodeCount ?? 0) > 1 && !candidate.type?.includes("\u7535\u5F71")) return -1;
  const main = movieTitle(title);
  const actual = movieTitle(candidate.title);
  if (!main || !actual) return -1;
  if (actual === main) return 100;
  if (main.startsWith(actual) || actual.startsWith(main)) return -1;
  const titles = aliases.map(movieTitle).filter((alias) => alias && !main.startsWith(alias));
  if (titles.includes(actual)) return 95;
  if (candidate.aliases?.some((alias) => movieTitle(alias) === main)) return 90;
  return -1;
}
function scoreCandidate(candidate, queryTitle, aliases, year, type, preferredPlatform) {
  const normCand = stripNonTitleChars(candidate.title);
  const normQuery = stripNonTitleChars(queryTitle);
  let score = 0;
  if (!normCand || !normQuery) return -1;
  if (type === "movie") {
    score = movieScore(candidate, queryTitle, aliases);
    if (score < 0) return -1;
  } else if (normCand === normQuery) score += 100;
  else if (normCand.startsWith(normQuery) || normQuery.startsWith(normCand)) score += 75;
  else if (titleMatches(candidate.title, queryTitle)) score += 55;
  else if (aliases.some((a) => titleMatches(candidate.title, a))) score += 45;
  else if (candidate.aliases?.some((a) => titleMatches(a, queryTitle))) score += 45;
  else return -1;
  const querySeason = getExplicitSeasonNumber(queryTitle);
  const candSeason = getExplicitSeasonNumber(candidate.title);
  if (querySeason !== null) {
    if (candSeason === querySeason) score += 25;
    else if (querySeason === 1 && candSeason === null) score += 15;
    else if (candSeason !== null && candSeason !== querySeason) {
      if (type === "variety") return -1;
      score -= 60;
    }
  } else if (candSeason !== null && candSeason > 1) {
    score -= 20;
  }
  if (year && candidate.year) {
    const diff = Math.abs(year - candidate.year);
    if (diff === 0) score += 30;
    else if (diff === 1) score += 10;
    else score -= Math.min(40, diff * 10);
  }
  const wantedType = mapMediaTypeToChinese(type);
  if (wantedType && candidate.type) {
    if (candidate.type.includes(wantedType)) score += 20;
    else if (type === "movie" && !candidate.type.includes("\u52A8\u6F2B")) score -= 35;
    else if (type !== "movie" && candidate.type.includes("\u7535\u5F71")) score -= 35;
  }
  if (preferredPlatform && candidate.platform === preferredPlatform) score += 12;
  return score;
}
function varietyEpisodeTitle(...fields) {
  const titles = fields.map((value) => String(value ?? "").trim()).filter(Boolean);
  return [...new Set(titles)].join(" ");
}
function issueLabel(title) {
  const text = sanitizeSearchKeyword(title).normalize("NFKC").replace(/(20\d{2})[-./年](\d{1,2})[-./月](\d{1,2})日?/, (_, year, month, day) => year + month.padStart(2, "0") + day.padStart(2, "0"));
  const date = /(?:^|\D)(20\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01]))(?!\d)/.exec(text)?.[1];
  const issue = /(?:^|\D)(\d{1,4}|[零一二两三四五六七八九十百]+)\s*期/.exec(text)?.[1];
  const edition = /先导|加更|预告|花絮|纯享|番外|特辑|特别篇|彩蛋|抢先|衍生|幕后|未播|加长|会员专享|精编|速看/.exec(text)?.[0];
  const part = /[(【\[]\s*([上中下])(?:半[场集部]|篇|集|部)?\s*[)】\]]/.exec(text)?.[1] ?? /(?:^|期|集|先导片?|加更版?|20\d{6})[\s·:_.-]*([上中下])(?=$|[\s:·,。!_.(【\[-]|半[场集部]|篇|集|部|加更)/.exec(text)?.[1];
  return { date, number: issue ? convertChineseNumber(issue) : void 0, part, edition, title: stripNonTitleChars(text) };
}
function matchIssue(links, episode, wanted) {
  const counter = /^(?:第|ep?)?(\d{1,4})集?$/.exec(wanted.title);
  const number = !wanted.title ? episode : counter ? Number(counter[1]) : wanted.number;
  const candidates = links.map((link) => ({ link, label: issueLabel(link.title) }));
  const wholeIssue = number !== void 0 && !wanted.date && !wanted.part && !wanted.edition;
  if (wholeIssue && !candidates.some(({ label }) => label.number !== void 0)) {
    const main = candidates.filter(({ label }) => !label.edition && !label.part);
    const explicit = main.filter(({ link }) => extractEpisodeNumberFromTitle(link.title) === number);
    if (explicit.length) return explicit.length === 1 ? explicit[0].link : void 0;
    if (main.length !== links.length || main.some(({ link }) => extractEpisodeNumberFromTitle(link.title) !== null)) return void 0;
    const numbered = main.filter(({ link }) => link.number === number);
    if (numbered.length) return numbered.length === 1 ? numbered[0].link : void 0;
    return links.every((link) => link.number === null) ? links[number - 1] : void 0;
  }
  let best;
  let bestScore = 0;
  for (const { link, label } of candidates) {
    if (wanted.part !== label.part || wanted.edition !== label.edition) continue;
    if (wanted.date && label.date && wanted.date !== label.date) continue;
    if (number !== void 0 && label.number !== void 0 && number !== label.number) continue;
    const sameDate = wanted.date && wanted.date === label.date;
    const sameIssue = number !== void 0 && number === label.number;
    const exact = wanted.title.length > 0 && wanted.title === label.title;
    const named = !wanted.date && number === void 0 && wanted.title.length >= 3 && label.title.includes(wanted.title);
    const score = exact ? 4 : (sameDate ? 2 : 0) + (sameIssue || named ? 1 : 0);
    if (score > bestScore) {
      bestScore = score;
      best = link;
    } else if (score === bestScore && best?.url !== link.url) {
      best = void 0;
    }
  }
  return best;
}
function movieFeature(links) {
  const features = links.filter((link) => !/预告片?|花絮|特辑|片花|幕后制作|彩蛋|片段|非正片|\b(?:trailer|teaser)\b/i.test(link.title));
  if (features.length === 1) return features[0];
  if (features.some((link) => extractEpisodeNumberFromTitle(link.title) !== null)) return;
  const main = features.filter((link) => link.title.includes("\u6B63\u7247"));
  return main.length === 1 ? main[0] : void 0;
}
function pickEpisodeLink(links, episode, episodeTitle, isMovie = false, isVariety) {
  if (!links.length) return void 0;
  if (isMovie) return movieFeature(links);
  if (isVariety !== false) {
    const wanted = issueLabel(episodeTitle ?? "");
    if (isVariety || wanted.number !== void 0 || wanted.date) return matchIssue(links, episode, wanted);
  }
  if (episode === 1 && links.length === 1) return links[0];
  if (episodeTitle) {
    const cleanTarget = stripNonTitleChars(episodeTitle);
    const dateMatch = episodeTitle.match(/(20\d{2}[-./]?\d{2}[-./]?\d{2})/);
    if (dateMatch) {
      const compactDate = dateMatch[1].replace(/[-./]/g, "");
      const byDate = links.find((l) => l.title.replace(/[-./]/g, "").includes(compactDate));
      if (byDate) return byDate;
    }
    if (cleanTarget.length >= 3) {
      const byTitle = links.find((l) => {
        const norm = stripNonTitleChars(l.title);
        return norm === cleanTarget || norm.includes(cleanTarget) || cleanTarget.includes(norm);
      });
      if (byTitle) return byTitle;
    }
  }
  const byExplicitNumber = links.find((l) => l.number === episode);
  if (byExplicitNumber) return byExplicitNumber;
  const byParsedTitle = links.find((l) => extractEpisodeNumberFromTitle(l.title) === episode);
  if (byParsedTitle) return byParsedTitle;
  return links[episode - 1];
}

// src/main/danmu/http.ts
var import_node_http = __toESM(require("node:http"));
var import_node_https = __toESM(require("node:https"));

// src/main/playback/network.ts
function validatePublicUrl(raw) {
  const url = new URL(String(raw));
  if (!["http:", "https:"].includes(url.protocol) || url.username || url.password) {
    throw new Error("\u4E0D\u652F\u6301\u7684\u5F39\u5E55\u5730\u5740");
  }
  return url;
}

// src/main/danmu/http.ts
var DEFAULT_UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36";
function buildQueryString(params) {
  return Object.entries(params).filter(([, value]) => value !== void 0 && value !== null).map(([key, value]) => `${encodeURIComponent(key)}=${encodeURIComponent(String(value))}`).join("&");
}
async function danmuRequest(rawUrl, options = {}, depth = 0) {
  if (options.signal?.aborted) throw new Error("DANMU_ABORTED");
  const url = validatePublicUrl(rawUrl);
  if (depth > 4) throw new Error("Too many redirects");
  const method = options.method ?? "GET";
  const timeoutMs = options.timeoutMs ?? 7e3;
  const maxBytes = options.maxBytes ?? 4 * 1024 * 1024;
  const bodyBuf = options.body !== void 0 ? Buffer.from(options.body, "utf8") : void 0;
  const headers = {
    "User-Agent": DEFAULT_UA,
    "Accept": "application/json, text/plain, */*",
    "Accept-Encoding": options.rawBinary ? "identity" : "gzip, deflate, br",
    ...options.headers
  };
  if (bodyBuf && !Object.keys(headers).some((k) => k.toLowerCase() === "content-length")) {
    headers["Content-Length"] = String(bodyBuf.length);
  }
  const res = await new Promise((resolve, reject) => {
    const req = (url.protocol === "https:" ? import_node_https.default : import_node_http.default).request(url, {
      method,
      headers,
      signal: options.signal
    }, resolve);
    req.setTimeout(timeoutMs, () => req.destroy(new Error("DANMU_TIMEOUT")));
    req.once("error", reject);
    if (bodyBuf) req.write(bodyBuf);
    req.end();
  });
  const status = res.statusCode ?? 0;
  if (options.followRedirects !== false && [301, 302, 303, 307, 308].includes(status) && res.headers.location) {
    res.destroy();
    return danmuRequest(new URL(res.headers.location, url).toString(), options, depth + 1);
  }
  const normalizedHeaders = {};
  for (const [key, val] of Object.entries(res.headers)) {
    if (val === void 0) continue;
    normalizedHeaders[key.toLowerCase()] = Array.isArray(val) ? val.join("; ") : val;
  }
  const chunks = [];
  let total = 0;
  try {
    for await (const chunk of res) {
      if (options.signal?.aborted) {
        res.destroy();
        throw new Error("DANMU_ABORTED");
      }
      const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
      total += buf.length;
      if (total > maxBytes) {
        res.destroy();
        throw new Error("DANMU_RESPONSE_TOO_LARGE");
      }
      chunks.push(buf);
    }
  } finally {
    if (!res.destroyed) res.destroy();
  }
  const rawBody = Buffer.concat(chunks);
  const body = options.decompressBrotli ? decompressBrotli(rawBody) : options.rawBinary ? rawBody : decompressByEncoding(rawBody, normalizedHeaders["content-encoding"]);
  const text = options.rawBinary || options.decompressBrotli ? "" : body.toString("utf8").replace(/^\uFEFF/, "");
  return { status, headers: normalizedHeaders, body, text };
}
async function danmuGetJson(url, options = {}) {
  const res = await danmuRequest(url, { ...options, method: "GET" });
  if (res.status < 200 || res.status >= 300 || !res.text) return { status: res.status, headers: res.headers, data: null };
  try {
    return { status: res.status, headers: res.headers, data: JSON.parse(res.text) };
  } catch {
    return { status: res.status, headers: res.headers, data: null };
  }
}
async function danmuPostJson(url, body, options = {}) {
  const res = await danmuRequest(url, { ...options, method: "POST", body });
  if (res.status < 200 || res.status >= 300 || !res.text) return { status: res.status, headers: res.headers, data: null };
  try {
    return { status: res.status, headers: res.headers, data: JSON.parse(res.text) };
  } catch {
    return { status: res.status, headers: res.headers, data: null };
  }
}
async function runPool(items, concurrency, worker, signal) {
  if (!items.length) return [];
  const limit = Math.max(1, Math.min(concurrency, items.length));
  const results = new Array(items.length);
  let nextIndex = 0;
  const runWorker = async () => {
    while (nextIndex < items.length) {
      if (signal?.aborted) return;
      const current = nextIndex++;
      results[current] = await worker(items[current], current);
    }
  };
  await Promise.all(Array.from({ length: limit }, runWorker));
  return results;
}

// src/main/danmu/segments.ts
function segmentIndices(count, spanMs, range, limit = MAX_SEGMENTS_PER_EPISODE) {
  const start = range ? Math.max(0, Math.floor(range.startMs / spanMs)) : 0;
  const end = Math.min(count, start + limit, range ? Math.ceil(range.endMs / spanMs) : Infinity);
  return Array.from({ length: Math.max(0, end - start) }, (_, i) => start + i);
}

// src/main/danmu/sources/bilibili.ts
var WBI_MIXIN_KEY_TABLE = [
  46,
  47,
  18,
  2,
  53,
  8,
  23,
  32,
  15,
  50,
  10,
  31,
  58,
  3,
  45,
  35,
  27,
  43,
  5,
  49,
  33,
  9,
  42,
  19,
  29,
  28,
  14,
  39,
  12,
  38,
  41,
  13,
  37,
  48,
  7,
  16,
  24,
  55,
  40,
  61,
  26,
  17,
  0,
  1,
  60,
  51,
  30,
  4,
  22,
  25,
  54,
  21,
  56,
  59,
  6,
  63,
  57,
  62,
  11,
  36,
  20,
  34,
  44,
  52
];
var wbiCache;
async function getWbiMixinKey(signal) {
  const now = Date.now();
  if (wbiCache && wbiCache.expiresAt > now) return wbiCache.key;
  try {
    const { data } = await danmuGetJson("https://api.bilibili.com/x/web-interface/nav", {
      signal,
      timeoutMs: 5e3,
      headers: { Referer: "https://www.bilibili.com/" }
    });
    const imgUrl = data?.data?.wbi_img?.img_url ?? "";
    const subUrl = data?.data?.wbi_img?.sub_url ?? "";
    const raw = (imgUrl.split("/").pop()?.split(".")[0] ?? "") + (subUrl.split("/").pop()?.split(".")[0] ?? "");
    if (raw.length >= 64) {
      const key = WBI_MIXIN_KEY_TABLE.map((i) => raw[i] ?? "").join("").slice(0, 32);
      wbiCache = { key, expiresAt: now + 36e5 };
      return key;
    }
  } catch {
  }
  return "dba4a5925b345b4598b7452c75070bca";
}
function signWbiParams(params, mixinKey) {
  const signed = { ...params, wts: Math.floor(Date.now() / 1e3) };
  const query = Object.keys(signed).sort().map((k) => `${encodeURIComponent(k)}=${encodeURIComponent(String(signed[k] ?? ""))}`).join("&");
  return `${query}&w_rid=${md5(query + mixinKey)}`;
}
function mapBilibiliType(raw) {
  const lower = raw.toLowerCase();
  if (lower.includes("\u7535\u5F71") || lower.includes("movie")) return "\u7535\u5F71";
  if (lower.includes("\u756A\u5267") || lower.includes("\u56FD\u521B") || lower.includes("\u52A8\u6F2B") || lower.includes("anime")) return "\u52A8\u6F2B";
  if (lower.includes("\u7EAA\u5F55\u7247") || lower.includes("documentary")) return "\u7EAA\u5F55\u7247";
  if (lower.includes("\u7EFC\u827A") || lower.includes("variety")) return "\u7EFC\u827A";
  return "\u7535\u89C6\u5267";
}
async function searchBilibili(keyword, signal) {
  try {
    const mixinKey = await getWbiMixinKey(signal);
    const searchType = async (type) => {
      const qs = signWbiParams({ keyword, search_type: type }, mixinKey);
      const { data } = await danmuGetJson(`https://api.bilibili.com/x/web-interface/wbi/search/type?${qs}`, {
        signal,
        timeoutMs: 6e3,
        headers: { Referer: "https://www.bilibili.com/" }
      });
      return data?.code === 0 && Array.isArray(data.data?.result) ? data.data.result : [];
    };
    const [bangumi, ft] = await Promise.all([searchType("media_bangumi"), searchType("media_ft")]);
    const results = [];
    const seen = /* @__PURE__ */ new Set();
    for (const item of [...bangumi, ...ft]) {
      const mediaId = item.season_id ? `ss${item.season_id}` : item.bvid ? `bv${item.bvid}` : "";
      if (!mediaId || seen.has(mediaId)) continue;
      const title = decodeHtmlEntities(String(item.title ?? "").replace(/<[^>]+>/g, "")).replace(/:/g, "\uFF1A").trim();
      if (!title) continue;
      const orgTitle = decodeHtmlEntities(String(item.org_title ?? "").replace(/<[^>]+>/g, "")).trim();
      let year;
      if (typeof item.pubtime === "number" && item.pubtime > 0) year = new Date(item.pubtime * 1e3).getFullYear();
      else if (typeof item.pubdate === "number" && item.pubdate > 0) year = new Date(item.pubdate * 1e3).getFullYear();
      else if (typeof item.pubdate === "string" && /^\d{4}/.test(item.pubdate)) year = parseInt(item.pubdate.slice(0, 4), 10);
      const mediaType = mapBilibiliType(item.season_type_name ?? "");
      seen.add(mediaId);
      results.push({
        id: `bilibili:${mediaId}`,
        platform: "bilibili",
        platformLabel: PLATFORM_LABELS.bilibili,
        title,
        year,
        type: mediaType,
        episodeCount: mediaType === "\u7535\u5F71" ? 1 : Number(item.ep_size) || void 0,
        mediaId,
        aliases: orgTitle && orgTitle !== title ? [orgTitle] : void 0
      });
    }
    return results;
  } catch {
    return [];
  }
}
async function getBilibiliEpisodes(candidate, signal) {
  try {
    if (candidate.mediaId.startsWith("ss")) {
      const seasonId = candidate.mediaId.slice(2);
      const apis = [
        `https://api.bilibili.com/pgc/view/web/season?season_id=${encodeURIComponent(seasonId)}`,
        `https://api.bilibili.com/pgc/web/season/section?season_id=${encodeURIComponent(seasonId)}`
      ];
      for (const api of apis) {
        const { data } = await danmuGetJson(api, { signal, timeoutMs: 6e3, headers: { Referer: "https://www.bilibili.com/" } });
        const raw = data?.code === 0 ? data.result?.main_section?.episodes ?? data.result?.episodes ?? [] : [];
        if (!raw.length) continue;
        return raw.filter((ep) => ep.id && ep.cid).map((ep, idx) => {
          const label = ep.show_title || `${/^\d+$/.test(String(ep.title ?? "")) ? `\u7B2C${ep.title}\u8BDD` : ep.title ?? `\u7B2C${idx + 1}\u8BDD`} ${ep.long_title ?? ""}`.trim();
          const durSec = ep.duration ? Math.round(ep.duration / 1e3) : 0;
          return {
            number: extractEpisodeNumberFromTitle(ep.title ?? label) ?? idx + 1,
            title: label,
            url: `https://www.bilibili.com/bangumi/play/ep${ep.id}?cid=${ep.cid}&aid=${ep.aid ?? ""}&dur=${durSec}`
          };
        });
      }
      return [];
    }
    if (candidate.mediaId.startsWith("bv")) {
      const bvid = candidate.mediaId.slice(2);
      const { data } = await danmuGetJson(`https://api.bilibili.com/x/web-interface/view?bvid=${encodeURIComponent(bvid)}`, {
        signal,
        timeoutMs: 6e3,
        headers: { Referer: "https://www.bilibili.com/" }
      });
      const pages = data?.code === 0 ? data.data?.pages ?? [] : [];
      return pages.filter((p) => p.cid).map((p, idx) => ({
        number: p.page ?? idx + 1,
        title: (p.part || `P${p.page ?? idx + 1}`).trim(),
        url: `https://www.bilibili.com/video/${bvid}?cid=${p.cid}&aid=${data?.data?.aid ?? ""}&dur=${p.duration ?? 0}`
      }));
    }
    return [];
  } catch {
    return [];
  }
}
async function fetchBilibiliComments(episodeUrl, signal, range) {
  try {
    const parsed = new URL(episodeUrl);
    let cid = parsed.searchParams.get("cid") ?? "";
    let aid = parsed.searchParams.get("aid") ?? "";
    let duration = Number(parsed.searchParams.get("dur")) || 0;
    if (!cid && episodeUrl.includes("/bangumi/play/ep")) {
      const epId = episodeUrl.match(/ep(\d+)/)?.[1];
      if (epId) {
        const { data } = await danmuGetJson(`https://api.bilibili.com/pgc/view/web/season?ep_id=${epId}`, { signal, timeoutMs: 5e3 });
        const ep = data?.result?.episodes?.find((e) => String(e.id) === epId);
        if (ep?.cid) {
          cid = String(ep.cid);
          aid = ep.aid ? String(ep.aid) : "";
          duration = ep.duration ? Math.round(ep.duration / 1e3) : 0;
        }
      }
    }
    if (!cid) return [];
    const count = duration > 0 ? Math.ceil(duration / 360) : range ? Infinity : 12;
    const segments = segmentIndices(count, 36e4, range, 25);
    const out = [];
    const batchSize = 4;
    for (let start = 0; start < segments.length; start += batchSize) {
      if (signal?.aborted) break;
      const indices = segments.slice(start, start + batchSize).map((i) => i + 1);
      const results = await runPool(indices, batchSize, async (segIndex) => {
        const url = aid ? `https://api.bilibili.com/x/v2/dm/web/seg.so?type=1&oid=${encodeURIComponent(cid)}&pid=${encodeURIComponent(aid)}&segment_index=${segIndex}` : `https://api.bilibili.com/x/v2/dm/web/seg.so?type=1&oid=${encodeURIComponent(cid)}&segment_index=${segIndex}`;
        try {
          const res = await danmuRequest(url, { signal, timeoutMs: 5e3, rawBinary: true });
          if (res.status !== 200 || !res.body.length) return { ok: false, items: [] };
          return { ok: true, items: parseBilibiliDanmakuBytes(res.body) };
        } catch {
          return { ok: false, items: [] };
        }
      }, signal);
      let hitEnd = false;
      for (const item of results) {
        if (item?.ok && item.items.length) out.push(...item.items);
        else if (!item?.ok) hitEnd = true;
      }
      if (hitEnd) break;
    }
    return out;
  } catch {
    return [];
  }
}

// src/main/danmu/sources/iqiyi.ts
var IQIYI_SECRET = "howcuteitis";
function createIqiyiSign(params) {
  const sorted = Object.keys(params).filter((k) => k !== "sign").sort().map((k) => `${k}=${params[k] ?? ""}`).join("&");
  return md5(`${sorted}&secret_key=${IQIYI_SECRET}`).toUpperCase();
}
function mapIqiyiChannel(channel) {
  if (channel.includes("\u7535\u5F71")) return "\u7535\u5F71";
  if (channel.includes("\u52A8\u6F2B")) return "\u52A8\u6F2B";
  if (channel.includes("\u7EFC\u827A")) return "\u7EFC\u827A";
  if (channel.includes("\u7EAA\u5F55\u7247")) return "\u7EAA\u5F55\u7247";
  if (channel.includes("\u7535\u89C6\u5267")) return "\u7535\u89C6\u5267";
  return null;
}
async function decodeIqiyiTvid(rawId, signal) {
  if (/^\d+$/.test(rawId)) return rawId;
  try {
    const { data } = await danmuGetJson(
      `https://pcw-api.iq.com/api/decode/${encodeURIComponent(rawId)}?platformId=3&modeCode=intl&langCode=sg`,
      { signal, timeoutMs: 5e3 }
    );
    const decoded = data?.data !== void 0 && data?.data !== null ? String(data.data) : "";
    return /^\d+$/.test(decoded) ? decoded : null;
  } catch {
    return null;
  }
}
function buildIqiyiSegmentUrl(tvid, pageNo, segmentDuration = 60) {
  const padded = `0000${tvid}`;
  const bulletPath = `${padded.slice(-4, -2)}/${padded.slice(-2)}`;
  const sign = md5(`${tvid}_${segmentDuration}_${pageNo}cbzuw1259a`).slice(-8);
  return `https://cmts.iqiyi.com/bullet/${bulletPath}/${tvid}_${segmentDuration}_${pageNo}_${sign}.br`;
}
async function searchIqiyi(keyword, signal) {
  const params = {
    key: keyword,
    current_page: "1",
    mode: "1",
    source: "input",
    suggest: "",
    pcv: "13.074.22699",
    version: "13.074.22699",
    pageNum: "1",
    pageSize: "20",
    pu: "",
    u: "f6440fc5d919dca1aea12b6aff56e1c7",
    scale: "200",
    token: "",
    userVip: "0",
    conduit: "",
    vipType: "-1",
    os: "",
    osShortName: "win10",
    dataType: "",
    appMode: "",
    ad: JSON.stringify({ lm: 3, azd: 1000000000951, azt: 733, position: "feed" }),
    adExt: JSON.stringify({ r: "2.1.5-ares6-pure" })
  };
  try {
    const { data } = await danmuGetJson(`https://mesh.if.iqiyi.com/portal/lw/search/homePageV3?${buildQueryString(params)}`, {
      signal,
      timeoutMs: 6e3,
      headers: { Origin: "https://www.iqiyi.com", Referer: "https://www.iqiyi.com/" }
    });
    if (!data || String(data.code) === "-1" || !Array.isArray(data.data?.templates)) return [];
    const results = [];
    const seen = /* @__PURE__ */ new Set();
    for (const tpl of data.data.templates) {
      const albums = tpl.template === 112 && Array.isArray(tpl.intentAlbumInfos) ? tpl.intentAlbumInfos : [101, 102, 103].includes(tpl.template ?? 0) && tpl.albumInfo ? [tpl.albumInfo] : [];
      for (const album of albums) {
        const rawTitle = typeof album.title === "string" ? album.title : "";
        if (!rawTitle || album.btnText === "\u5916\u7AD9\u4ED8\u8D39\u64AD\u653E") continue;
        const mediaType = mapIqiyiChannel(String(album.channel ?? ""));
        if (!mediaType) continue;
        const title = rawTitle.replace(/<[^>]+>/g, "").replace(/:/g, "\uFF1A").trim();
        const yearObj = album.year;
        const yearStr = yearObj?.value || yearObj?.name || (typeof album.superscript === "string" ? album.superscript : "");
        const year = /^\d{4}$/.test(yearStr) ? parseInt(yearStr, 10) : void 0;
        if (mediaType === "\u7535\u5F71") {
          const qipuId = String(album.qipuId || album.playQipuId || "");
          if (!qipuId || seen.has(`movie_${qipuId}`)) continue;
          seen.add(`movie_${qipuId}`);
          results.push({
            id: `iqiyi:movie_${qipuId}`,
            platform: "iqiyi",
            platformLabel: PLATFORM_LABELS.iqiyi,
            title,
            year,
            type: mediaType,
            episodeCount: 1,
            mediaId: `movie_${qipuId}`
          });
        } else {
          const pageUrl = String(album.pageUrl ?? "");
          const m = pageUrl.match(/v_(\w+?)\.html/);
          const linkId = m?.[1];
          if (!linkId || seen.has(linkId)) continue;
          seen.add(linkId);
          const videos = Array.isArray(album.videos) ? album.videos : [];
          results.push({
            id: `iqiyi:${linkId}`,
            platform: "iqiyi",
            platformLabel: PLATFORM_LABELS.iqiyi,
            title,
            year,
            type: mediaType,
            episodeCount: videos.length || void 0,
            mediaId: linkId,
            extra: {
              playQipuId: album.playQipuId ? String(album.playQipuId) : void 0,
              qipuId: album.qipuId ? String(album.qipuId) : void 0
            }
          });
        }
      }
    }
    return results;
  } catch {
    return [];
  }
}
async function getIqiyiEpisodes(candidate, signal) {
  try {
    if (candidate.mediaId.startsWith("movie_")) {
      const qipuId = candidate.mediaId.slice(6);
      return [{ number: 1, title: "\u6B63\u7247", url: `https://www.iqiyi.com/v_${qipuId}.html` }];
    }
    const fetchEpisodesByEntityId = async (entityId) => {
      const params = {
        entity_id: entityId,
        device_id: "qd5fwuaj4hunxxdgzwkcqmefeb3ww5hx",
        auth_cookie: "",
        user_id: "0",
        vip_type: "-1",
        vip_status: "0",
        conduit_id: "",
        pcv: "13.082.22866",
        app_version: "13.082.22866",
        ext: "",
        app_mode: "standard",
        scale: "100",
        timestamp: String(Date.now()),
        src: "pca_tvg",
        os: "",
        ad_ext: '{"r":"2.2.0-ares6-pure"}'
      };
      params.sign = createIqiyiSign(params);
      const { data } = await danmuGetJson(`https://www.iqiyi.com/prelw/tvg/v2/lw/base_info?${buildQueryString(params)}`, {
        signal,
        timeoutMs: 6e3,
        headers: { Referer: "https://www.iqiyi.com/" }
      });
      if (!data || data.status_code !== 0) return [];
      const blocks = data.data?.template?.tabs?.[0]?.blocks ?? [];
      const out = [];
      const seen = /* @__PURE__ */ new Set();
      const pushEpisode = (epData) => {
        if (epData.content_type !== 1) return;
        const playUrl = String(epData.play_url ?? "");
        const numericId = playUrl.match(/tvid=(\d+)/)?.[1] ?? String(epData.qipu_id ?? "").match(/^\d+$/)?.[0];
        const pageUrl = String(epData.page_url ?? "");
        const id = numericId ?? pageUrl.match(/v_(\w+)/)?.[1];
        if (!id || seen.has(id)) return;
        seen.add(id);
        const title = candidate.type === "\u7EFC\u827A" ? varietyEpisodeTitle(epData.short_display_name, epData.title) : String(epData.short_display_name || epData.title || "");
        const orderNum = Number(epData.album_order);
        const num = Number.isInteger(orderNum) && orderNum > 0 ? orderNum : extractEpisodeNumberFromTitle(title);
        out.push({
          number: num,
          title: title || (num ? `\u7B2C${num}\u96C6` : `\u7B2C${out.length + 1}\u96C6`),
          url: numericId ? `https://www.iqiyi.com/v_${numericId}.html` : pageUrl
        });
      };
      for (const block of blocks) {
        if (block.bk_type === "video_list" && block.tag?.includes("episodes") && Array.isArray(block.data?.data)) {
          for (const group of block.data.data) {
            for (const vg of group.videos ?? []) {
              for (const ep of vg.data ?? []) pushEpisode(ep);
            }
          }
        } else if (block.bk_type === "album_episodes" && Array.isArray(block.data?.data)) {
          const groups = block.data.data;
          const inline = groups.find((g) => g.videos && typeof g.videos === "object");
          const videosObj = inline?.videos;
          if (videosObj?.feature_paged && typeof videosObj.feature_paged === "object") {
            for (const arr of Object.values(videosObj.feature_paged)) {
              if (Array.isArray(arr)) {
                for (const ep of arr) if (ep && typeof ep === "object") pushEpisode(ep);
              }
            }
          }
        }
      }
      return out;
    };
    const extra = candidate.extra;
    const tried = /* @__PURE__ */ new Set();
    for (const id of [extra?.playQipuId, candidate.mediaId, extra?.qipuId]) {
      if (signal?.aborted) return [];
      if (!id) continue;
      const entityId = await decodeIqiyiTvid(id, signal);
      if (!entityId || tried.has(entityId)) continue;
      tried.add(entityId);
      const episodes = await fetchEpisodesByEntityId(entityId).catch(() => []);
      if (episodes.length > 0) return episodes;
    }
    return [];
  } catch {
    return [];
  }
}
async function fetchIqiyiComments(episodeUrl, signal, range) {
  const idMatch = episodeUrl.match(/v_(\w+)/);
  if (!idMatch?.[1]) return [];
  const originalId = idMatch[1];
  try {
    let tvid = await decodeIqiyiTvid(originalId, signal) ?? originalId;
    const fetchInfo = async (id) => {
      const { data } = await danmuGetJson(
        `https://pcw-api.iqiyi.com/video/video/baseinfo/${encodeURIComponent(id)}`,
        { signal, timeoutMs: 5e3 }
      );
      return data?.data;
    };
    let info = await fetchInfo(tvid);
    let duration = Number(info?.durationSec) || 0;
    if (!duration && originalId !== tvid && /^\d+$/.test(originalId)) {
      info = await fetchInfo(originalId);
      duration = Number(info?.durationSec) || 0;
      if (duration > 0) tvid = originalId;
    }
    if (!duration || info?.displayBarrage === false) return [];
    const segmentDuration = 60;
    const pages = segmentIndices(Math.ceil(duration / segmentDuration), segmentDuration * 1e3, range);
    const urls = pages.map((i) => buildIqiyiSegmentUrl(tvid, i + 1, segmentDuration));
    const chunks = await runPool(urls, 6, async (url) => {
      try {
        const res = await danmuRequest(url, {
          signal,
          timeoutMs: 5e3,
          rawBinary: true,
          decompressBrotli: true,
          headers: { "Accept-Encoding": "br", "Content-Type": "application/octet-stream" }
        });
        if (res.status !== 200 || !res.body.length) return [];
        return parseIqiyiDecompressedPayload(res.body);
      } catch {
        return [];
      }
    }, signal);
    const out = [];
    for (const chunk of chunks) {
      if (Array.isArray(chunk)) out.push(...chunk);
    }
    return out;
  } catch {
    return [];
  }
}

// src/main/danmu/sources/mango.ts
var MANGO_BLACKLIST = /(抢先(看|版)|加更(版)?|花絮|预告|特辑|(特别|惊喜|纳凉)?企划|彩蛋|专访|幕后(花絮)?|直播|纯享|未播|衍生|番外|会员(专享|加长)|片花|精华|看点|速看|解读|reaction|超前营业|超前(vlog)?|陪看(记)?|影评)/i;
function mapMangoType(raw) {
  const lower = raw.toLowerCase();
  if (lower.includes("\u7535\u5F71") || lower.includes("movie")) return "\u7535\u5F71";
  if (lower.includes("\u52A8\u6F2B") || lower.includes("\u52A8\u753B") || lower.includes("anime")) return "\u52A8\u6F2B";
  if (lower.includes("\u7EFC\u827A") || lower.includes("\u771F\u4EBA\u79C0") || lower.includes("variety")) return "\u7EFC\u827A";
  if (lower.includes("\u7EAA\u5F55\u7247") || lower.includes("documentary")) return "\u7EAA\u5F55\u7247";
  return "\u7535\u89C6\u5267";
}
function transformMangoColor(v2Color) {
  if (!v2Color) return 16777215;
  const left = rgbToInt(v2Color.color_left);
  const right = rgbToInt(v2Color.color_right);
  if (left < 0 && right < 0) return 16777215;
  if (left < 0) return right;
  if (right < 0) return left;
  const r = (left >> 16 & 255) + (right >> 16 & 255) >> 1;
  const g = (left >> 8 & 255) + (right >> 8 & 255) >> 1;
  const b = (left & 255) + (right & 255) >> 1;
  return (r << 16 | g << 8 | b) >>> 0;
}
function parseMangoItems(items) {
  const out = [];
  for (const raw of items) {
    if (!raw || typeof raw !== "object") continue;
    const item = raw;
    const text = typeof item.content === "string" ? item.content.trim() : "";
    const time = Number(item.time) / 1e3;
    if (!text || !Number.isFinite(time) || time < 0) continue;
    let mode = 1;
    if (item.v2_position === 1) mode = 5;
    else if (item.v2_position === 2) mode = 4;
    out.push({
      time,
      mode,
      color: transformMangoColor(item.v2_color),
      text,
      likes: Number(item.v2_up_count) || 0
    });
  }
  return out;
}
async function searchMango(keyword, signal) {
  const deviceId = md5(`panda-danmu-mango-${Math.floor(Date.now() / 36e5)}`);
  const seqId = md5(`${deviceId}.${Date.now()}`);
  const url = `https://mobileso.bz.mgtv.com/aphone/search/rebirth/v2?q=${encodeURIComponent(keyword)}&_support=10100001&device=23127PN0CC&osVersion=16&appVersion=9.3.3&did=${deviceId}&mac=${deviceId}&seqId=${seqId}&ticket=&userId=0&osType=android&type=10&abroad=0`;
  try {
    const { data } = await danmuGetJson(url, {
      signal,
      timeoutMs: 6e3,
      headers: { "User-Agent": "Dalvik/2.1.0 (Linux; U; Android 16; 23127PN0CC Build/AP1A.240505.003)" }
    });
    const results = [];
    const seen = /* @__PURE__ */ new Set();
    for (const block of data?.data?.contents ?? []) {
      if (block.type !== "mediaRebirthV2" || !Array.isArray(block.data)) continue;
      for (const item of block.data) {
        if (item.source && item.source !== "imgo") continue;
        if (!item.clipId) continue;
        const mediaId = String(item.clipId);
        if (seen.has(mediaId)) continue;
        const title = String(item.title ?? "").replace(/<[^>]+>/g, "").replace(/:/g, "\uFF1A").trim();
        if (!title) continue;
        const descText = Array.isArray(item.desc) ? item.desc[0] ?? "" : String(item.desc ?? "");
        const yearMatch = descText.match(/[12][890][0-9][0-9]/);
        const typeStr = descText.split("/")[0]?.replace("\u7C7B\u578B:", "").trim() ?? "";
        seen.add(mediaId);
        results.push({
          id: `mango:${mediaId}`,
          platform: "mango",
          platformLabel: PLATFORM_LABELS.mango,
          title,
          year: yearMatch ? parseInt(yearMatch[0], 10) : void 0,
          type: mapMangoType(typeStr),
          episodeCount: Number(item.videoCount) || void 0,
          mediaId
        });
      }
    }
    return results;
  } catch {
    return [];
  }
}
async function getMangoEpisodes(candidate, signal) {
  const fetchMonth = async (month) => {
    const url = `https://pcweb.api.mgtv.com/variety/showlist?allowedRC=1&collection_id=${encodeURIComponent(candidate.mediaId)}&month=${encodeURIComponent(month)}&page=1&_support=10000000`;
    const { data } = await danmuGetJson(url, { signal, timeoutMs: 6e3, headers: { Referer: "https://www.mgtv.com/" } });
    return data?.data;
  };
  try {
    const first = await fetchMonth("");
    if (!first?.list?.length) return [];
    if (candidate.type === "\u7535\u5F71") {
      const main = first.list.find((e) => e.isIntact === "1") ?? first.list.find((e) => e.isnew !== "2") ?? first.list[0];
      if (!main?.video_id) return [];
      return [{
        number: 1,
        title: main.t3 || main.t1 || "\u6B63\u7247",
        url: `https://www.mgtv.com/b/${candidate.mediaId}/${main.video_id}.html`
      }];
    }
    const all = [...first.list.filter((ep) => !ep.src_clip_id || String(ep.src_clip_id) === candidate.mediaId)];
    const months = (first.tab_m ?? []).slice(1, 6).map((t) => t.m).filter((m) => Boolean(m));
    if (months.length) {
      const rest = await runPool(months, 3, fetchMonth, signal);
      for (const page of rest) {
        if (page?.list) all.push(...page.list.filter((ep) => !ep.src_clip_id || String(ep.src_clip_id) === candidate.mediaId));
      }
    }
    const seen = /* @__PURE__ */ new Set();
    const filtered = [];
    for (const ep of all) {
      const vid = ep.video_id ? String(ep.video_id) : "";
      if (!vid || seen.has(vid) || ep.isnew === "2") continue;
      const fullTitle = candidate.type === "\u7EFC\u827A" ? varietyEpisodeTitle(ep.t2, ep.t1, ep.t3) : `${ep.t2 ?? ""} ${ep.t1 ?? ""}`.trim();
      if (MANGO_BLACKLIST.test(fullTitle)) continue;
      seen.add(vid);
      filtered.push({
        number: extractEpisodeNumberFromTitle(fullTitle) ?? filtered.length + 1,
        title: fullTitle || `\u7B2C${filtered.length + 1}\u96C6`,
        url: `https://www.mgtv.com/b/${candidate.mediaId}/${vid}.html`
      });
    }
    return filtered;
  } catch {
    return [];
  }
}
async function fetchMangoComments(episodeUrl, signal, range) {
  const m = episodeUrl.match(/\/b\/(\d+)\/(\d+)\.html/);
  if (!m?.[1] || !m[2]) return [];
  const [, cid, vid] = m;
  try {
    const infoRes = await danmuGetJson(
      `https://pcweb.api.mgtv.com/video/info?cid=${cid}&vid=${vid}`,
      { signal, timeoutMs: 5e3 }
    );
    const duration = timeToSeconds(infoRes.data?.data?.info?.time ?? "");
    if (duration <= 0) return [];
    const ctlRes = await danmuGetJson(
      `https://galaxy.bz.mgtv.com/getctlbarrage?version=8.1.39&abroad=0&uuid=&os=10.15.7&platform=0&mac=&vid=${vid}&pid=&cid=${cid}&ticket=`,
      { signal, timeoutMs: 5e3 }
    );
    const segments = segmentIndices(Math.ceil(duration / 60), 6e4, range);
    const cdnHost = ctlRes.data?.data?.cdn_list?.split(",")[0]?.trim();
    const cdnVersion = ctlRes.data?.data?.cdn_version?.trim();
    const urls = segments.map(
      (i) => cdnHost && cdnVersion ? `https://${cdnHost}/${cdnVersion}/${i}.json` : `https://galaxy.bz.mgtv.com/rdbarrage?vid=${vid}&cid=${cid}&time=${i * 6e4}`
    );
    const chunks = await runPool(urls, 6, async (url) => {
      try {
        const res = await danmuGetJson(url, { signal, timeoutMs: 5e3 });
        return Array.isArray(res.data?.data?.items) ? parseMangoItems(res.data.data.items) : [];
      } catch {
        return [];
      }
    }, signal);
    const out = [];
    for (const chunk of chunks) {
      if (Array.isArray(chunk)) out.push(...chunk);
    }
    return out;
  } catch {
    return [];
  }
}

// src/main/danmu/sources/tencent.ts
var ALLOWED_TYPES = /* @__PURE__ */ new Set(["\u7535\u89C6\u5267", "\u52A8\u6F2B", "\u7535\u5F71", "\u7EAA\u5F55\u7247", "\u7EFC\u827A", "\u7EFC\u827A\u8282\u76EE"]);
var MOVIE_NOISE = ["\u82B1\u7D6E", "\u5F69\u86CB", "\u5E55\u540E", "\u72EC\u5BB6", "\u89E3\u8BF4", "\u7279\u8F91", "\u63A2\u73ED", "\u62CD\u6444", "\u5236\u4F5C", "\u5BFC\u6F14", "\u8BB0\u5F55", "\u56DE\u987E", "\u76D8\u70B9", "\u6DF7\u526A", "\u89E3\u6790", "\u62A2\u5148"];
function extractAliases(hintWords) {
  if (!hintWords || typeof hintWords !== "string") return [];
  const m = hintWords.match(/(?:又名|别名)\s*[：:]\s*(.+)$/);
  if (!m?.[1]) return [];
  return m[1].split(/[、,，/|]+/).map((v) => v.replace(/<\/?em>/g, "").trim()).filter(Boolean);
}
function buildEpisodeTitle(ep, fallbackIndex) {
  let base = ep.playTitle.trim();
  if (!base && ep.unionTitle) {
    const m = ep.unionTitle.trim().match(/^(.*?)_0*(\d+)$/);
    base = m?.[1] ? `${m[1]} \u7B2C${m[2]}\u96C6` : ep.unionTitle.trim();
  }
  if (!base && ep.title) {
    base = /^\d+$/.test(ep.title.trim()) ? `\u7B2C${parseInt(ep.title.trim(), 10)}\u96C6` : ep.title.trim();
  }
  if (!base) base = `\u7B2C${fallbackIndex}\u96C6`;
  base = base.replace(/第0+(\d+)([集话回期])/g, "\u7B2C$1$2");
  if (ep.subtitle && !base.includes(ep.subtitle)) base = `${base} ${ep.subtitle}`;
  return base;
}
function extractTencentVid(input) {
  const queryMatch = input.match(/[?&]vid=([^&#]+)/);
  if (queryMatch?.[1]) return queryMatch[1];
  const last = input.split("/").pop() ?? input;
  return last.split(".")[0]?.split("?")[0] ?? input;
}
function parseTencentBarrageList(list) {
  const out = [];
  for (const raw of list) {
    if (!raw || typeof raw !== "object") continue;
    const item = raw;
    const content = typeof item.content === "string" ? item.content.trim() : "";
    if (!content) continue;
    const timeOffset = Number(item.time_offset);
    if (!Number.isFinite(timeOffset) || timeOffset < 0) continue;
    let color = 16777215;
    let mode = 1;
    if (typeof item.content_style === "string" && item.content_style) {
      try {
        const style = JSON.parse(item.content_style);
        if (Array.isArray(style.gradient_colors) && style.gradient_colors[0] !== void 0) {
          color = parseColorInt(style.gradient_colors[0]);
        } else if (style.color !== void 0) {
          const parsed = parseColorInt(style.color);
          if (parsed !== 16777215) color = parsed;
        }
        if (style.position === 2) mode = 5;
        else if (style.position === 3) mode = 4;
      } catch {
      }
    }
    out.push({
      time: timeOffset / 1e3,
      mode,
      color,
      text: content,
      likes: parseInt(String(item.up_count ?? 0), 10) || 0
    });
  }
  return out;
}
async function searchTencent(keyword, signal) {
  const searchUrl = "https://pbaccess.video.qq.com/trpc.videosearch.mobile_search.MultiTerminalSearch/MbSearch?vplatform=2";
  const payload = {
    version: "25071701",
    clientType: 1,
    filterValue: "",
    uuid: "0379274D-05A0-4EB6-A89C-878C9A460426",
    query: keyword,
    retry: 0,
    pagenum: 0,
    isPrefetch: true,
    pagesize: 20,
    queryFrom: 0,
    searchDatakey: "",
    transInfo: "",
    isneedQc: true,
    preQid: "",
    adClientInfo: "",
    extraInfo: { multi_terminal_pc: "1", themeType: "1", sugRelatedIds: "{}", appVersion: "" }
  };
  try {
    const { data } = await danmuPostJson(searchUrl, JSON.stringify(payload), {
      signal,
      timeoutMs: 6e3,
      headers: {
        "Content-Type": "application/json",
        "Origin": "https://v.qq.com",
        "Referer": `https://v.qq.com/x/search/?q=${encodeURIComponent(keyword)}`,
        "Cookie": "tvfe_boss_uuid=ee8f05103d59226f; pgv_pvid=3155633511; video_platform=2; ptag=v_qq_com; main_login=qq"
      }
    });
    if (!data || data.ret !== 0 || !data.data) return [];
    let items = [];
    for (const box of data.data.areaBoxList ?? []) {
      if (box.boxId === "MainNeed" && Array.isArray(box.itemList)) {
        items = box.itemList;
        break;
      }
    }
    if (!items.length && Array.isArray(data.data.normalList?.itemList)) {
      items = data.data.normalList.itemList;
    }
    const results = [];
    const seen = /* @__PURE__ */ new Set();
    for (const raw of items) {
      const row = raw;
      const mediaId = row?.doc?.id;
      const info = row?.videoInfo;
      if (!mediaId || !info || seen.has(mediaId)) continue;
      if (!info.year || info.subTitle === "\u5168\u7F51\u641C" || info.playFlag === 2) continue;
      const title = String(info.title ?? "").replace(/<\/?em>/g, "").trim();
      const typeName = String(info.typeName ?? "");
      if (!title || !ALLOWED_TYPES.has(typeName) || typeName.includes("\u77ED\u5267")) continue;
      const allSites = [...info.playSites ?? [], ...info.episodeSites ?? []];
      if (allSites.length > 0 && !allSites.some((s) => s.enName === "qq")) continue;
      if (typeName === "\u7535\u5F71" && MOVIE_NOISE.some((k) => title.includes(k))) continue;
      seen.add(mediaId);
      results.push({
        id: `tencent:${mediaId}`,
        platform: "tencent",
        platformLabel: PLATFORM_LABELS.tencent,
        title,
        year: Number(info.year) || void 0,
        type: typeName,
        episodeCount: typeName === "\u7535\u5F71" ? 1 : Number(info.subjectDoc?.videoNum) || void 0,
        mediaId,
        aliases: extractAliases(info.hintWords).filter((a) => a !== title)
      });
    }
    return results;
  } catch {
    return [];
  }
}
async function getTencentEpisodes(candidate, signal) {
  const cid = candidate.mediaId;
  const episodesUrl = "https://pbaccess.video.qq.com/trpc.universal_backend_service.page_server_rpc.PageServer/GetPageData?video_appid=3000010&vversion_name=8.2.96&vversion_platform=2";
  const headers = {
    "Content-Type": "application/json",
    "Origin": "https://v.qq.com",
    "Referer": `https://v.qq.com/x/cover/${cid}.html`,
    "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/537.36 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1"
  };
  const fetchPage = async (pageContext) => {
    const payload = {
      has_cache: 1,
      page_params: {
        req_from: "web_vsite",
        page_id: "vsite_episode_list",
        page_type: "detail_operation",
        id_type: "1",
        page_size: "",
        cid,
        vid: "",
        lid: "",
        page_num: "",
        page_context: pageContext,
        detail_page_type: "1"
      }
    };
    const { data } = await danmuPostJson(episodesUrl, JSON.stringify(payload), { signal, timeoutMs: 6e3, headers });
    return data?.ret === 0 ? data.data : null;
  };
  const extractFromModules = (root, target, seen) => {
    for (const mList of root?.module_list_datas ?? []) {
      for (const mData of mList.module_datas ?? []) {
        for (const item of mData.item_data_lists?.item_datas ?? []) {
          const p = item.item_params;
          if (!p?.vid || p.is_trailer === "1" || seen.has(p.vid)) continue;
          seen.add(p.vid);
          target.push({
            vid: p.vid,
            title: p.title ?? "",
            playTitle: p.play_title ?? "",
            unionTitle: p.union_title ?? p.title ?? "",
            subtitle: p.video_subtitle ?? ""
          });
        }
      }
    }
  };
  try {
    const initial = await fetchPage(`cid=${cid}&detail_page_type=1&req_from=web_vsite&req_from_second_type=&req_type=0`);
    if (!initial) return [];
    let tabs = [];
    outer: for (const mList of initial.module_list_datas ?? []) {
      for (const mData of mList.module_datas ?? []) {
        if (mData.module_params?.tabs) {
          try {
            const parsed = JSON.parse(mData.module_params.tabs);
            if (Array.isArray(parsed) && parsed.length) {
              tabs = parsed;
              break outer;
            }
          } catch {
          }
        }
      }
    }
    const collected = [];
    const seen = /* @__PURE__ */ new Set();
    if (!tabs.length) {
      extractFromModules(initial, collected, seen);
    } else {
      const contexts = tabs.map((t) => t.page_context).filter((v) => Boolean(v)).slice(0, 12);
      const pages = await runPool(contexts, 4, (ctx) => fetchPage(ctx), signal);
      for (const page of pages) extractFromModules(page, collected, seen);
    }
    return collected.map((ep, idx) => {
      const label = candidate.type?.includes("\u7EFC\u827A") && varietyEpisodeTitle(ep.playTitle, ep.title, ep.unionTitle, ep.subtitle);
      const title = label || buildEpisodeTitle(ep, idx + 1);
      return {
        number: extractEpisodeNumberFromTitle(title) ?? idx + 1,
        title,
        url: `https://v.qq.com/x/cover/${cid}/${ep.vid}.html`
      };
    });
  } catch {
    return [];
  }
}
async function fetchTencentComments(episodeUrl, signal, range) {
  const vid = extractTencentVid(episodeUrl);
  if (!vid) return [];
  try {
    const { data } = await danmuGetJson(`https://dm.video.qq.com/barrage/base/${encodeURIComponent(vid)}`, {
      signal,
      timeoutMs: 6e3
    });
    const spanMs = Number(data?.segment_span) || 3e4;
    const entries = Object.values(data?.segment_index ?? {}).filter((entry, i) => {
      if (!range) return true;
      const start = Number(entry?.segment_start ?? i * spanMs);
      return start < range.endMs && start + spanMs > range.startMs;
    }).filter((s) => typeof s?.segment_name === "string" && s.segment_name).slice(0, MAX_SEGMENTS_PER_EPISODE);
    if (!entries.length) return [];
    const chunks = await runPool(entries, 6, async (entry) => {
      try {
        const seg = await danmuGetJson(
          `https://dm.video.qq.com/barrage/segment/${encodeURIComponent(vid)}/${entry.segment_name}`,
          { signal, timeoutMs: 5e3 }
        );
        return Array.isArray(seg.data?.barrage_list) ? parseTencentBarrageList(seg.data.barrage_list) : [];
      } catch {
        return [];
      }
    }, signal);
    const out = [];
    for (const chunk of chunks) {
      if (Array.isArray(chunk)) out.push(...chunk);
    }
    return out;
  } catch {
    return [];
  }
}

// src/main/danmu/sources/youku.ts
var SKIP_KEYWORDS = ["\u4E2D\u914D\u7248", "\u62A2\u5148\u770B", "\u975E\u6B63\u7247", "\u89E3\u8BFB", "\u63ED\u79D8", "\u8D4F\u6790", "\u300A"];
var YOUKU_SALT = "MkmC9SoIw6xCkSKHhJ7b5D2r51kBiREr";
var YOUKU_APP_KEY = "24679788";
var YOUKU_CLIENT_ID = "53e6cc67237fc59a";
function generateLocalCna() {
  const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";
  const bytes = new Uint8Array(24);
  globalThis.crypto.getRandomValues(bytes);
  let out = "";
  for (const b of bytes) out += chars[b % chars.length];
  return out;
}
function mapYoukuType(cats, feature) {
  const combined = `${cats} ${feature}`.toLowerCase();
  if (combined.includes("\u52A8\u6F2B") || combined.includes("anime")) return "\u52A8\u6F2B";
  if (combined.includes("\u7535\u5F71") || combined.includes("movie")) return "\u7535\u5F71";
  if (combined.includes("\u7EFC\u827A") || combined.includes("variety")) return "\u7EFC\u827A";
  return "\u7535\u89C6\u5267";
}
function extractYoukuVideoId(url) {
  const vidParam = url.match(/[?&]vid=([^&#]+)/);
  if (vidParam?.[1]) return vidParam[1];
  const idMatch = url.match(/id_([^.?#/]+)/);
  return idMatch?.[1] ?? null;
}
function parseYoukuDanmuList(list) {
  const out = [];
  for (const raw of list) {
    if (!raw || typeof raw !== "object") continue;
    const item = raw;
    const content = typeof item.content === "string" ? item.content.trim() : "";
    if (!content) continue;
    const time = Number(item.playat) / 1e3;
    if (!Number.isFinite(time) || time < 0) continue;
    let color = 16777215;
    let mode = 1;
    if (typeof item.propertis === "string" && item.propertis) {
      try {
        const prop = JSON.parse(item.propertis);
        if (prop.color !== void 0) color = parseColorInt(prop.color);
        if (prop.pos === 1) mode = 5;
        else if (prop.pos === 2) mode = 4;
      } catch {
      }
    }
    const extFields = item.extFields;
    out.push({ time, mode, color, text: content, likes: Number(extFields?.voteUp) || 0 });
  }
  return out;
}
async function searchYouku(keyword, signal) {
  const ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";
  const url = `https://search.youku.com/api/search?${buildQueryString({
    keyword,
    userAgent: ua,
    site: 1,
    categories: 0,
    ftype: 0,
    ob: 0,
    pg: 1
  })}`;
  try {
    const { data } = await danmuGetJson(url, { signal, timeoutMs: 6e3, headers: { Referer: "https://www.youku.com/" } });
    if (!Array.isArray(data?.pageComponentList)) return [];
    const results = [];
    const seen = /* @__PURE__ */ new Set();
    for (const comp of data.pageComponentList) {
      const cd = comp.commonData;
      if (!cd?.showId || !cd.titleDTO?.displayName || seen.has(cd.showId)) continue;
      if (cd.isYouku !== 1 && cd.hasYouku !== 1) continue;
      const rawTitle = cd.titleDTO.displayName;
      if (SKIP_KEYWORDS.some((k) => rawTitle.includes(k))) continue;
      const title = rawTitle.replace(/<[^>]+>/g, "").replace(/【.+?】/g, "").trim().replace(/:/g, "\uFF1A");
      if (!title) continue;
      const yearMatch = String(cd.feature ?? "").match(/[12][890][0-9][0-9]/);
      seen.add(cd.showId);
      results.push({
        id: `youku:${cd.showId}`,
        platform: "youku",
        platformLabel: PLATFORM_LABELS.youku,
        title,
        year: yearMatch ? parseInt(yearMatch[0], 10) : void 0,
        type: mapYoukuType(cd.cats ?? "", cd.feature ?? ""),
        episodeCount: Number(cd.episodeTotal) || void 0,
        mediaId: cd.showId
      });
    }
    return results;
  } catch {
    return [];
  }
}
async function getYoukuEpisodes(candidate, signal) {
  const fetchPage = async (page) => {
    const url = `https://openapi.youku.com/v2/shows/videos.json?client_id=${YOUKU_CLIENT_ID}&package=com.huawei.hwvplayer.youku&ext=show&show_id=${encodeURIComponent(candidate.mediaId)}&page=${page}&count=100`;
    const { data } = await danmuGetJson(url, { signal, timeoutMs: 6e3 });
    return data;
  };
  try {
    const first = await fetchPage(1);
    if (!first?.videos?.length) return [];
    const all = [...first.videos];
    const totalPages = Math.min(4, Math.ceil((first.total ?? all.length) / 100));
    if (totalPages > 1) {
      const rest = await runPool(Array.from({ length: totalPages - 1 }, (_, i) => i + 2), 3, fetchPage, signal);
      for (const page of rest) if (page?.videos) all.push(...page.videos);
    }
    return all.filter((v) => Boolean(v.id)).map((v, idx) => {
      const label = candidate.type === "\u7EFC\u827A" ? varietyEpisodeTitle(v.displayName, v.title) : v.displayName || v.title;
      const title = String(label || `\u7B2C${idx + 1}\u96C6`).trim();
      const seq = /^\d+$/.test(String(v.seq ?? "")) ? Number(v.seq) : null;
      return {
        number: (seq && seq > 0 ? seq : null) ?? extractEpisodeNumberFromTitle(title) ?? idx + 1,
        title,
        url: v.link || `https://v.youku.com/v_show/id_${v.id}.html`
      };
    });
  } catch {
    return [];
  }
}
async function fetchYoukuComments(episodeUrl, signal, range) {
  const videoId = extractYoukuVideoId(episodeUrl);
  if (!videoId) return [];
  try {
    const infoRes = await danmuGetJson(
      `https://openapi.youku.com/v2/videos/show.json?client_id=${YOUKU_CLIENT_ID}&video_id=${encodeURIComponent(videoId)}&package=com.huawei.hwvplayer.youku&ext=show`,
      { signal, timeoutMs: 5e3, followRedirects: false }
    );
    const duration = Number(infoRes.data?.duration);
    if (!Number.isFinite(duration) || duration <= 0) return [];
    const tkRes = await danmuRequest(
      `https://acs.youku.com/h5/mtop.com.youku.aplatform.weakget/1.0/?jsv=2.5.1&appKey=${YOUKU_APP_KEY}`,
      { signal, timeoutMs: 5e3, followRedirects: false }
    );
    const cookieHeader = tkRes.headers["set-cookie"] ?? "";
    const tk = cookieHeader.match(/_m_h5_tk=([^;]+)/)?.[1];
    const tkEnc = cookieHeader.match(/_m_h5_tk_enc=([^;]+)/)?.[1];
    if (!tk || !tkEnc) return [];
    const cna = generateLocalCna();
    const step = 60;
    const mats = segmentIndices(Math.floor(duration / step) + 1, step * 1e3, range);
    const chunks = await runPool(mats, 5, async (mat) => {
      try {
        const msg = {
          ctime: Date.now(),
          ctype: 10004,
          cver: "v1.0",
          guid: cna,
          mat,
          mcount: 1,
          pid: 0,
          sver: "3.1.0",
          type: 1,
          vid: videoId
        };
        const msgBase64 = utf8ToBase64(JSON.stringify(msg));
        msg.msg = msgBase64;
        msg.sign = md5(`${msgBase64}${YOUKU_SALT}`);
        const payloadStr = JSON.stringify(msg);
        const t = Date.now();
        const sign = md5([tk.slice(0, 32), t, YOUKU_APP_KEY, payloadStr].join("&"));
        const qs = buildQueryString({
          jsv: "2.5.6",
          appKey: YOUKU_APP_KEY,
          t,
          sign,
          api: "mopen.youku.danmu.list",
          v: "1.0",
          type: "originaljson",
          dataType: "jsonp",
          timeout: "20000",
          jsonpIncPrefix: "utility"
        });
        const { data } = await danmuPostJson(
          `https://acs.youku.com/h5/mopen.youku.danmu.list/1.0/?${qs}`,
          buildQueryString({ data: payloadStr }),
          {
            signal,
            timeoutMs: 5e3,
            followRedirects: false,
            headers: {
              "Cookie": `_m_h5_tk=${tk};_m_h5_tk_enc=${tkEnc};`,
              "Referer": "https://v.youku.com",
              "Content-Type": "application/x-www-form-urlencoded"
            }
          }
        );
        if (!data?.data?.result) return [];
        const inner = JSON.parse(data.data.result);
        if (inner.code === "-1" || !Array.isArray(inner.data?.result)) return [];
        return parseYoukuDanmuList(inner.data.result);
      } catch {
        return [];
      }
    }, signal);
    const out = [];
    for (const chunk of chunks) {
      if (Array.isArray(chunk)) out.push(...chunk);
    }
    return out;
  } catch {
    return [];
  }
}

// src/main/danmu/service.ts
var DEFAULT_ADAPTERS = {
  tencent: { platform: "tencent", search: searchTencent, episodes: getTencentEpisodes, comments: fetchTencentComments },
  iqiyi: { platform: "iqiyi", search: searchIqiyi, episodes: getIqiyiEpisodes, comments: fetchIqiyiComments },
  youku: { platform: "youku", search: searchYouku, episodes: getYoukuEpisodes, comments: fetchYoukuComments },
  mango: { platform: "mango", search: searchMango, episodes: getMangoEpisodes, comments: fetchMangoComments },
  bilibili: { platform: "bilibili", search: searchBilibili, episodes: getBilibiliEpisodes, comments: fetchBilibiliComments }
};
var MAX_EPISODE_CACHE = 8;
var MAX_SEARCH_CACHE = 24;
var MAX_EPISODE_LIST_CACHE = 24;
var CACHE_TTL_MS = 15 * 6e4;
var TV_SEARCH_BUDGET_MS = 7e3;
var TV_CANDIDATE_BUDGET_MS = 15e3;
function lruGet(map, key) {
  const entry = map.get(key);
  if (!entry) return void 0;
  if (entry.expiresAt <= Date.now()) {
    map.delete(key);
    return void 0;
  }
  map.delete(key);
  map.set(key, entry);
  return entry.value;
}
function lruSet(map, key, value, maxSize, ttlMs = CACHE_TTL_MS) {
  map.delete(key);
  while (map.size >= maxSize) {
    const oldest = map.keys().next().value;
    if (oldest === void 0) break;
    map.delete(oldest);
  }
  map.set(key, { value, expiresAt: Date.now() + ttlMs });
}
function platformOrderFor(type, preferred) {
  const base = type === "anime" || type === "doc" ? ["bilibili", "tencent", "iqiyi", "youku", "mango"] : type === "variety" ? ["mango", "tencent", "iqiyi", "youku", "bilibili"] : ["tencent", "iqiyi", "youku", "mango", "bilibili"];
  return preferred ? [preferred, ...base.filter((p) => p !== preferred)] : base;
}
function toSummary(c) {
  return {
    id: c.id,
    platform: c.platform,
    platformLabel: c.platformLabel,
    title: c.title,
    year: c.year,
    type: c.type,
    episodeCount: c.episodeCount
  };
}
function isStrongMatch(candidate, queryTitle, aliases, year, type, preferredPlatform) {
  const candidateTitle = stripNonTitleChars(candidate.title);
  if (!candidateTitle) return false;
  const exactTitle = [queryTitle, ...aliases].map(stripNonTitleChars).some((query) => query.length > 0 && query === candidateTitle);
  if (!exactTitle) return false;
  if (year && candidate.year && candidate.year !== year) return false;
  if (type === "movie" && candidate.type && !candidate.type.includes("\u7535\u5F71")) return false;
  if (type && type !== "movie" && candidate.type?.includes("\u7535\u5F71")) return false;
  return scoreCandidate(candidate, queryTitle, aliases, year, type, preferredPlatform) >= 110;
}
var DanmuService = class {
  episodeCache = /* @__PURE__ */ new Map();
  searchCache = /* @__PURE__ */ new Map();
  episodeListCache = /* @__PURE__ */ new Map();
  candidateIndex = /* @__PURE__ */ new Map();
  inflight = /* @__PURE__ */ new Map();
  adapters;
  maxComments;
  constructor(options) {
    this.adapters = { ...DEFAULT_ADAPTERS, ...options?.adapters };
    this.maxComments = options?.maxComments ?? MAX_COMMENTS_PER_EPISODE;
  }
  cancel(requestKey = "default") {
    const existing = this.inflight.get(requestKey);
    if (existing) {
      existing.abort();
      this.inflight.delete(requestKey);
    }
  }
  clear() {
    for (const controller of this.inflight.values()) controller.abort();
    this.inflight.clear();
    this.episodeCache.clear();
    this.searchCache.clear();
    this.episodeListCache.clear();
    this.candidateIndex.clear();
  }
  cacheStats() {
    return {
      episodes: this.episodeCache.size,
      searches: this.searchCache.size,
      episodeLists: this.episodeListCache.size
    };
  }
  async searchCandidates(keyword, type, preferredPlatform, signal) {
    const clean = sanitizeSearchKeyword(keyword);
    if (!clean) return [];
    const order = platformOrderFor(type, preferredPlatform);
    const cacheKey = `${clean}|${order.join(",")}`;
    const cached = lruGet(this.searchCache, cacheKey);
    if (cached) return cached;
    const settled = await Promise.allSettled(
      order.map((platform) => this.adapters[platform].search(clean, signal))
    );
    if (signal?.aborted) return [];
    const all = [];
    for (const res of settled) {
      if (res.status === "fulfilled" && Array.isArray(res.value)) {
        for (const cand of res.value) {
          lruSet(this.candidateIndex, cand.id, cand, 128);
          all.push(cand);
        }
      }
    }
    if (all.length) lruSet(this.searchCache, cacheKey, all, MAX_SEARCH_CACHE);
    return all;
  }
  /**
   * TV range fetches need a usable candidate before the slowest source replies.
   * A title/year/type-exact hit ends the search immediately. Ambiguous results
   * and retries after an unusable hit wait for the bounded platform window.
   */
  async searchCandidatesFast(keyword, queryTitle, aliases, year, type, preferredPlatform, signal, stopOnStrongMatch = true) {
    const clean = sanitizeSearchKeyword(keyword);
    if (!clean || signal?.aborted) return [];
    const order = platformOrderFor(type, preferredPlatform);
    const cacheKey = `${clean}|${order.join(",")}`;
    const cached = lruGet(this.searchCache, cacheKey);
    if (cached) return cached;
    return new Promise((resolve) => {
      const controllers = /* @__PURE__ */ new Map();
      const timers = /* @__PURE__ */ new Map();
      const done = /* @__PURE__ */ new Set();
      const results = [];
      let remaining = order.length;
      let failures = 0;
      let finished = false;
      const abortAll = () => {
        for (const controller of controllers.values()) controller.abort();
      };
      const finish = (cacheFullSearch) => {
        if (finished) return;
        finished = true;
        signal?.removeEventListener("abort", abortPending);
        for (const timer of timers.values()) clearTimeout(timer);
        abortAll();
        if (cacheFullSearch && results.length) lruSet(this.searchCache, cacheKey, results, MAX_SEARCH_CACHE);
        resolve(results.slice());
      };
      const abortPending = () => finish(false);
      const complete = (platform, candidates, failed = false) => {
        if (finished || done.has(platform)) return;
        done.add(platform);
        const pendingTimer = timers.get(platform);
        if (pendingTimer) clearTimeout(pendingTimer);
        timers.delete(platform);
        if (failed) failures++;
        if (Array.isArray(candidates)) {
          for (const candidate of candidates) {
            lruSet(this.candidateIndex, candidate.id, candidate, 128);
            results.push(candidate);
          }
          if (stopOnStrongMatch && candidates.some((candidate) => isStrongMatch(candidate, queryTitle, aliases, year, type, preferredPlatform))) {
            finish(false);
            return;
          }
        }
        remaining--;
        if (remaining <= 0) finish(failures === 0);
      };
      if (signal?.aborted) {
        finished = true;
        resolve([]);
        return;
      }
      signal?.addEventListener("abort", abortPending, { once: true });
      for (const platform of order) {
        const controller = new AbortController();
        controllers.set(platform, controller);
        const timer = setTimeout(() => {
          controller.abort();
          complete(platform, [], true);
        }, TV_SEARCH_BUDGET_MS);
        timers.set(platform, timer);
        Promise.resolve().then(() => this.adapters[platform].search(clean, controller.signal)).then((candidates) => complete(platform, candidates), () => complete(platform, [], true));
      }
    });
  }
  async getCandidateEpisodes(candidate, signal) {
    const cached = lruGet(this.episodeListCache, candidate.id);
    if (cached) return cached;
    const links = await this.adapters[candidate.platform].episodes(candidate, signal);
    if (!signal?.aborted && links.length) {
      lruSet(this.episodeListCache, candidate.id, links, MAX_EPISODE_LIST_CACHE);
    }
    return links;
  }
  async tryCandidate(candidate, request, range, signal) {
    try {
      if (signal.aborted) return null;
      const episodes = await this.getCandidateEpisodes(candidate, signal);
      if (signal.aborted) return null;
      const variety = request.type ? request.type === "variety" : candidate.type?.includes("\u7EFC\u827A");
      const link = pickEpisodeLink(episodes, request.episode, request.episodeTitle, request.type === "movie", variety);
      if (!link) return null;
      let raw = await this.adapters[candidate.platform].comments(link.url, signal, range);
      if (signal.aborted) return null;
      if (range) raw = raw.filter((item) => {
        const ms = Math.round(item.time * 100) * 10;
        return ms >= range.startMs && ms < range.endMs;
      });
      if (!raw.length) return null;
      const { comments, totalRaw } = normalizeAndThinDanmu(raw, this.maxComments);
      if (!comments.length) return null;
      return {
        comments,
        platform: candidate.platform,
        platformLabel: candidate.platformLabel,
        matchedTitle: candidate.title,
        candidateId: candidate.id,
        candidates: [],
        totalRaw
      };
    } catch {
      return null;
    }
  }
  async firstCandidate(candidates, request, range, signal) {
    if (candidates.length === 1) return this.tryCandidate(candidates[0], request, range, signal);
    if (signal.aborted) return null;
    return new Promise((resolve) => {
      const controllers = [];
      let remaining = candidates.length;
      let finished = false;
      const deadline = setTimeout(() => finish(null), TV_CANDIDATE_BUDGET_MS);
      const abortPending = () => finish(null);
      const finish = (result) => {
        if (finished) return;
        finished = true;
        clearTimeout(deadline);
        signal.removeEventListener("abort", abortPending);
        for (const controller of controllers) controller.abort();
        resolve(result);
      };
      signal.addEventListener("abort", abortPending, { once: true });
      for (const candidate of candidates) {
        const controller = new AbortController();
        controllers.push(controller);
        this.tryCandidate(candidate, request, range, controller.signal).then((result) => {
          if (finished) return;
          if (result) {
            finish(result);
            return;
          }
          remaining--;
          if (remaining <= 0) finish(null);
        });
      }
    });
  }
  async fetch(request, range) {
    const slot = request.requestKey || "default";
    this.cancel(slot);
    const controller = new AbortController();
    this.inflight.set(slot, controller);
    const { signal } = controller;
    try {
      const keyword = sanitizeSearchKeyword(request.keyword || request.title);
      const queryTitle = request.type === "movie" ? sanitizeSearchKeyword(request.title) : keyword;
      if (!keyword || !queryTitle) return { comments: [], candidates: [], totalRaw: 0 };
      const cacheKey = [
        request.workId ?? queryTitle,
        request.year ?? "",
        request.type ?? "",
        request.keyword ?? "",
        request.episode,
        request.episodeTitle ?? "",
        request.platform ?? "",
        request.candidateId ?? "",
        range?.startMs ?? "",
        range?.endMs ?? ""
      ].join("|");
      const cached = lruGet(this.episodeCache, cacheKey);
      if (cached) return cached;
      const aliases = [
        ...request.originalTitle ? [request.originalTitle] : [],
        ...request.aliases ?? []
      ].filter(Boolean);
      const order = platformOrderFor(request.type, request.platform);
      const selected = request.candidateId ? lruGet(this.candidateIndex, request.candidateId) : void 0;
      const explicitCandidate = selected && (request.type !== "movie" || scoreCandidate(selected, queryTitle, aliases, request.year, request.type, request.platform) >= 0) ? selected : void 0;
      const primarySearch = range && explicitCandidate ? [explicitCandidate] : range ? await this.searchCandidatesFast(keyword, queryTitle, aliases, request.year, request.type, request.platform, signal) : await this.searchCandidates(keyword, request.type, request.platform, signal);
      if (signal.aborted) return { comments: [], candidates: [], totalRaw: 0 };
      let pool = primarySearch;
      let searchTitle = keyword;
      const seasonless = stripSeasonSuffix(keyword);
      if (!pool.length && seasonless && seasonless !== keyword) {
        searchTitle = seasonless;
        pool = range ? await this.searchCandidatesFast(seasonless, queryTitle, aliases, request.year, request.type, request.platform, signal) : await this.searchCandidates(seasonless, request.type, request.platform, signal);
        if (signal.aborted) return { comments: [], candidates: [], totalRaw: 0 };
      }
      const rankCandidates = (values) => {
        const scored = values.map((cand) => ({
          cand,
          score: scoreCandidate(cand, queryTitle, aliases, request.year, request.type, request.platform),
          orderIndex: order.indexOf(cand.platform)
        })).filter((entry) => entry.score >= 0).sort((a, b) => b.score - a.score || a.orderIndex - b.orderIndex);
        const candidates = [];
        const seenIds = /* @__PURE__ */ new Set();
        if (explicitCandidate) {
          candidates.push(explicitCandidate);
          seenIds.add(explicitCandidate.id);
        }
        for (const entry of scored) {
          if (seenIds.has(entry.cand.id)) continue;
          seenIds.add(entry.cand.id);
          candidates.push(entry.cand);
          if (candidates.length >= 15) break;
        }
        return candidates;
      };
      const preferredFirst = (candidates) => request.platform ? candidates.filter((c) => c.platform === request.platform).concat(candidates.filter((c) => c.platform !== request.platform)) : candidates;
      const tried = /* @__PURE__ */ new Set();
      const attempt = async (candidates) => {
        for (const candidate of candidates) tried.add(candidate.id);
        if (range && !explicitCandidate && candidates.length > 1) return this.firstCandidate(candidates, request, range, signal);
        for (const candidate of candidates) {
          if (signal.aborted) return null;
          const found2 = await this.tryCandidate(candidate, request, range, signal);
          if (found2) return found2;
        }
        return null;
      };
      let uniqueCandidates = rankCandidates(pool);
      let found = await attempt(explicitCandidate ? [explicitCandidate] : preferredFirst(uniqueCandidates).slice(0, 3));
      if (!found && range && tried.size && !signal.aborted) {
        const fallback = await this.searchCandidatesFast(searchTitle, queryTitle, aliases, request.year, request.type, request.platform, signal, false);
        uniqueCandidates = rankCandidates([...pool, ...fallback]);
        const alternatives = preferredFirst(uniqueCandidates).filter((candidate) => !tried.has(candidate.id));
        found = await attempt(alternatives.slice(0, 3));
      }
      const summaries = uniqueCandidates.map(toSummary);
      if (signal.aborted) return { comments: [], candidates: summaries, totalRaw: 0 };
      if (found) {
        const result = { ...found, candidates: summaries };
        lruSet(this.episodeCache, cacheKey, result, MAX_EPISODE_CACHE);
        return result;
      }
      return { comments: [], candidates: summaries, totalRaw: 0 };
    } finally {
      if (this.inflight.get(slot) === controller) this.inflight.delete(slot);
    }
  }
};

// src/main/danmu/server.ts
var COMMENTS = {
  tencent: (url) => fetchTencentComments(url),
  iqiyi: (url) => fetchIqiyiComments(url),
  youku: (url) => fetchYoukuComments(url),
  mango: (url) => fetchMangoComments(url),
  bilibili: (url) => fetchBilibiliComments(url)
};
var EPISODES = {
  tencent: (c) => getTencentEpisodes(c),
  iqiyi: (c) => getIqiyiEpisodes(c),
  youku: (c) => getYoukuEpisodes(c),
  mango: (c) => getMangoEpisodes(c),
  bilibili: (c) => getBilibiliEpisodes(c)
};
var PLATFORMS = ["tencent", "iqiyi", "youku", "mango", "bilibili"];
var SERVICE = new DanmuService();
var SEARCH_TTL_MS = 20 * 6e4;
var MAX_WORKS_TOTAL = 8;
var MAX_WORKS_PER_PLATFORM = 3;
var MAX_EPISODES_PER_WORK = 80;
var searchCache = /* @__PURE__ */ new Map();
function encodeEpisodeCandidate(entry) {
  return {
    name: entry.name,
    platform: entry.platform,
    platformLabel: entry.platformLabel,
    u: Buffer.from(entry.episodeUrl, "utf8").toString("base64")
  };
}
function buildName(work, link) {
  const number = link.number ?? extractEpisodeNumberFromTitle(link.title) ?? (work.type === "movie" ? 1 : null);
  const label = number != null ? `\u7B2C${number}\u96C6` : link.title;
  const year = work.year ? `(${work.year})` : "";
  const type = work.type ? `\u3010${work.type}\u3011` : "";
  return {
    name: `${work.title}${year}${type}from ${PLATFORM_LABELS[work.platform]} - ${label}`,
    label,
    number
  };
}
async function collectEpisodes(keyword, type, platform) {
  const cacheKey = `${keyword.trim()}|${type ?? ""}|${platform ?? ""}`;
  const hit = searchCache.get(cacheKey);
  if (hit && Date.now() - hit.at < SEARCH_TTL_MS) return hit.episodes;
  const works = await SERVICE.searchCandidates(keyword, type, platform);
  if (!works.length) return [];
  const scored = works.map((work) => ({
    work,
    score: scoreCandidate(work, keyword, [], void 0, type, platform)
  })).filter((entry) => entry.score >= 40).sort((a, b) => b.score - a.score);
  const picked = /* @__PURE__ */ new Map();
  const chosen = [];
  for (const entry of scored) {
    const list = picked.get(entry.work.platform) ?? [];
    if (list.length >= MAX_WORKS_PER_PLATFORM) continue;
    if (chosen.length >= MAX_WORKS_TOTAL) break;
    list.push(entry.work);
    picked.set(entry.work.platform, list);
    chosen.push(entry.work);
  }
  if (!chosen.length) return [];
  const perWork = await Promise.all(
    chosen.map(async (work) => {
      let links = [];
      try {
        links = await EPISODES[work.platform](work);
      } catch {
        links = [];
      }
      const out = [];
      for (const link of links.slice(0, MAX_EPISODES_PER_WORK)) {
        if (!link || !link.url) continue;
        const { name, label, number } = buildName(work, link);
        out.push({
          name,
          platform: work.platform,
          platformLabel: PLATFORM_LABELS[work.platform],
          workTitle: work.title,
          year: work.year,
          type: work.type,
          episodeUrl: link.url,
          episodeTitle: label,
          number
        });
      }
      return out;
    })
  );
  const episodes = [];
  const seen = /* @__PURE__ */ new Set();
  for (const list of perWork) {
    for (const entry of list) {
      const key = `${entry.platform}|${entry.episodeUrl}`;
      if (seen.has(key)) continue;
      seen.add(key);
      episodes.push(entry);
    }
  }
  searchCache.set(cacheKey, { at: Date.now(), episodes });
  return episodes;
}
function tuplePayload(raw, max = MAX_COMMENTS_PER_EPISODE) {
  const { comments, totalRaw } = normalizeAndThinDanmu(raw, max);
  return { ok: true, total: comments.length, totalRaw, comments };
}
async function handleSearch(body) {
  const keyword = String(body.keyword ?? body.q ?? "").trim();
  if (!keyword) return { ok: true, episodes: [] };
  const type = body.type ? String(body.type) : void 0;
  const platform = body.platform ? String(body.platform) : void 0;
  const episodes = await collectEpisodes(keyword, type, platform);
  return { ok: true, episodes: episodes.map(encodeEpisodeCandidate) };
}
async function handleComments(body) {
  const platform = String(body.platform ?? "");
  if (!PLATFORMS.includes(platform)) return { ok: false, error: "bad platform", comments: [] };
  const encoded = String(body.u ?? "");
  let episodeUrl = String(body.url ?? "");
  if (!episodeUrl && encoded) {
    try {
      episodeUrl = Buffer.from(encoded, "base64").toString("utf8");
    } catch {
      episodeUrl = "";
    }
  }
  if (!episodeUrl) return { ok: false, error: "missing url", comments: [] };
  try {
    const raw = await COMMENTS[platform](episodeUrl);
    return tuplePayload(raw);
  } catch (error) {
    return { ok: false, error: String(error?.message ?? error), comments: [] };
  }
}
async function handleDanmu(body) {
  const title = String(body.title ?? "").trim();
  const episode = Number(body.episode ?? 1) || 1;
  if (!title) return { ok: false, error: "missing title", comments: [] };
  const result = await SERVICE.fetch({
    title,
    keyword: body.keyword ? String(body.keyword) : void 0,
    year: body.year ? Number(body.year) : void 0,
    type: body.type ? String(body.type) : void 0,
    episode,
    episodeTitle: body.episodeTitle ? String(body.episodeTitle) : void 0,
    platform: body.platform ? String(body.platform) : void 0,
    candidateId: body.candidateId ? String(body.candidateId) : void 0,
    requestKey: "dashu"
  });
  return {
    ok: true,
    total: result.comments.length,
    totalRaw: result.totalRaw,
    platform: result.platform,
    platformLabel: result.platformLabel,
    matchedTitle: result.matchedTitle,
    candidateId: result.candidateId,
    candidates: result.candidates,
    comments: result.comments
  };
}
function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on("data", (chunk) => {
      const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
      total += buf.length;
      if (total > 256 * 1024) {
        reject(new Error("body too large"));
        req.destroy();
        return;
      }
      chunks.push(buf);
    });
    req.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    req.on("error", reject);
  });
}
async function route(req, res) {
  const url = new URL(req.url ?? "/", "http://127.0.0.1");
  const send = (status, payload) => {
    const text = JSON.stringify(payload);
    res.writeHead(status, {
      "Content-Type": "application/json; charset=utf-8",
      "Content-Length": Buffer.byteLength(text),
      "Cache-Control": "no-store"
    });
    res.end(text);
  };
  if (req.method === "GET" && url.pathname === "/health") {
    send(200, { ok: true, name: "dashu-danmu", platforms: PLATFORMS });
    return;
  }
  if (req.method !== "POST") {
    send(405, { ok: false, error: "method not allowed" });
    return;
  }
  let raw = "";
  try {
    raw = await readBody(req);
  } catch {
    send(413, { ok: false, error: "body too large" });
    return;
  }
  let body = {};
  if (raw.trim()) {
    try {
      body = JSON.parse(raw);
    } catch {
      send(400, { ok: false, error: "bad json" });
      return;
    }
  }
  try {
    if (url.pathname === "/search") send(200, await handleSearch(body));
    else if (url.pathname === "/comments") send(200, await handleComments(body));
    else if (url.pathname === "/danmu") send(200, await handleDanmu(body));
    else send(404, { ok: false, error: "not found" });
  } catch (error) {
    send(500, { ok: false, error: String(error?.message ?? error) });
  }
}
var argPort = Number(process.argv.find((a) => a.startsWith("--port="))?.split("=")[1] ?? process.env.PORT ?? 0);
var server = import_node_http2.default.createServer((req, res) => {
  route(req, res).catch(() => {
    try {
      res.writeHead(500, { "Content-Type": "application/json" });
      res.end('{"ok":false}');
    } catch {
    }
  });
});
server.listen(argPort, "127.0.0.1", () => {
  const address = server.address();
  const port = typeof address === "object" && address ? address.port : argPort;
  process.stdout.write(`PORT=${port}
`);
});
