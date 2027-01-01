/**
 * 大叔TV 内置弹幕引擎（本地 HTTP 服务）。
 *
 * 逻辑来自 PandaTv（github.com/7788dev/PandaTv，MIT 协议）的 src/main/danmu，
 * 上游又把采集与匹配逻辑改写自 huangxd-/danmu_api（AGPL-3.0）。
 * 这里只加一层本地 HTTP 封装，给 Flutter 桌面端调用：
 *
 *   GET  /health                                    → {"ok":true}
 *   POST /search   {keyword, type?, platform?}      → 分集候选（含每集弹幕地址）
 *   POST /comments {platform, url}                  → 单集弹幕（p/m 结构）
 *   POST /danmu    {title, episode, ...}            → 一步到位（匹配 + 取弹幕）
 */
import http from 'node:http'
import { normalizeAndThinDanmu } from './codec'
import { extractEpisodeNumberFromTitle, scoreCandidate } from './matcher'
import { DanmuService } from './service'
import { fetchBilibiliComments, getBilibiliEpisodes } from './sources/bilibili'
import { fetchIqiyiComments, getIqiyiEpisodes } from './sources/iqiyi'
import { fetchMangoComments, getMangoEpisodes } from './sources/mango'
import { fetchTencentComments, getTencentEpisodes } from './sources/tencent'
import { fetchYoukuComments, getYoukuEpisodes } from './sources/youku'
import {
  MAX_COMMENTS_PER_EPISODE,
  PLATFORM_LABELS,
  type DanmuCandidate,
  type DanmuEpisodeLink,
  type DanmuPlatform,
  type RawDanmuComment,
} from './types'

type CommentFetcher = (url: string) => Promise<RawDanmuComment[]>
type EpisodeFetcher = (candidate: DanmuCandidate) => Promise<DanmuEpisodeLink[]>

const COMMENTS: Record<DanmuPlatform, CommentFetcher> = {
  tencent: url => fetchTencentComments(url),
  iqiyi: url => fetchIqiyiComments(url),
  youku: url => fetchYoukuComments(url),
  mango: url => fetchMangoComments(url),
  bilibili: url => fetchBilibiliComments(url),
}

const EPISODES: Record<DanmuPlatform, EpisodeFetcher> = {
  tencent: c => getTencentEpisodes(c),
  iqiyi: c => getIqiyiEpisodes(c),
  youku: c => getYoukuEpisodes(c),
  mango: c => getMangoEpisodes(c),
  bilibili: c => getBilibiliEpisodes(c),
}

const PLATFORMS: DanmuPlatform[] = ['tencent', 'iqiyi', 'youku', 'mango', 'bilibili']
const SERVICE = new DanmuService()
const SEARCH_TTL_MS = 20 * 60_000
const MAX_WORKS_TOTAL = 8
const MAX_WORKS_PER_PLATFORM = 3
const MAX_EPISODES_PER_WORK = 80

interface EpisodeCandidate {
  name: string
  platform: DanmuPlatform
  platformLabel: string
  workTitle: string
  year?: number
  type?: string
  episodeUrl: string
  episodeTitle: string
  number: number | null
}

const searchCache = new Map<string, { at: number; episodes: EpisodeCandidate[] }>()

function encodeEpisodeCandidate(entry: EpisodeCandidate): Record<string, unknown> {
  return {
    name: entry.name,
    platform: entry.platform,
    platformLabel: entry.platformLabel,
    u: Buffer.from(entry.episodeUrl, 'utf8').toString('base64'),
  }
}

function buildName(work: DanmuCandidate, link: DanmuEpisodeLink): { name: string; label: string; number: number | null } {
  const number = link.number ?? extractEpisodeNumberFromTitle(link.title)
  const label = number != null ? `第${number}集` : link.title
  const year = work.year ? `(${work.year})` : ''
  const type = work.type ? `【${work.type}】` : ''
  return {
    name: `${work.title}${year}${type}from ${PLATFORM_LABELS[work.platform]} - ${label}`,
    label,
    number,
  }
}

async function collectEpisodes(keyword: string, type?: string, platform?: DanmuPlatform): Promise<EpisodeCandidate[]> {
  const cacheKey = `${keyword.trim()}|${type ?? ''}|${platform ?? ''}`
  const hit = searchCache.get(cacheKey)
  if (hit && Date.now() - hit.at < SEARCH_TTL_MS) return hit.episodes

  const works = await SERVICE.searchCandidates(keyword, type as never, platform)
  if (!works.length) return []

  const scored = works
    .map(work => ({
      work,
      score: scoreCandidate(work, keyword, [], undefined, type as never, platform),
    }))
    .filter(entry => entry.score >= 40)
    .sort((a, b) => b.score - a.score)

  const picked = new Map<DanmuPlatform, DanmuCandidate[]>()
  const chosen: DanmuCandidate[] = []
  for (const entry of scored) {
    const list = picked.get(entry.work.platform) ?? []
    if (list.length >= MAX_WORKS_PER_PLATFORM) continue
    if (chosen.length >= MAX_WORKS_TOTAL) break
    list.push(entry.work)
    picked.set(entry.work.platform, list)
    chosen.push(entry.work)
  }
  if (!chosen.length) return []

  const perWork = await Promise.all(
    chosen.map(async work => {
      let links: DanmuEpisodeLink[] = []
      try {
        links = await EPISODES[work.platform](work)
      } catch {
        links = []
      }
      const out: EpisodeCandidate[] = []
      for (const link of links.slice(0, MAX_EPISODES_PER_WORK)) {
        if (!link || !link.url) continue
        const { name, label, number } = buildName(work, link)
        out.push({
          name,
          platform: work.platform,
          platformLabel: PLATFORM_LABELS[work.platform],
          workTitle: work.title,
          year: work.year,
          type: work.type,
          episodeUrl: link.url,
          episodeTitle: label,
          number,
        })
      }
      return out
    }),
  )

  const episodes: EpisodeCandidate[] = []
  const seen = new Set<string>()
  for (const list of perWork) {
    for (const entry of list) {
      const key = `${entry.platform}|${entry.episodeUrl}`
      if (seen.has(key)) continue
      seen.add(key)
      episodes.push(entry)
    }
  }
  searchCache.set(cacheKey, { at: Date.now(), episodes })
  return episodes
}

function tuplePayload(raw: RawDanmuComment[], max = MAX_COMMENTS_PER_EPISODE) {
  const { comments, totalRaw } = normalizeAndThinDanmu(raw, max)
  return { ok: true, total: comments.length, totalRaw, comments }
}

async function handleSearch(body: Record<string, unknown>) {
  const keyword = String(body.keyword ?? body.q ?? '').trim()
  if (!keyword) return { ok: true, episodes: [] }
  const type = body.type ? String(body.type) : undefined
  const platform = body.platform ? (String(body.platform) as DanmuPlatform) : undefined
  const episodes = await collectEpisodes(keyword, type, platform)
  return { ok: true, episodes: episodes.map(encodeEpisodeCandidate) }
}

async function handleComments(body: Record<string, unknown>) {
  const platform = String(body.platform ?? '') as DanmuPlatform
  if (!PLATFORMS.includes(platform)) return { ok: false, error: 'bad platform', comments: [] }
  const encoded = String(body.u ?? '')
  let episodeUrl = String(body.url ?? '')
  if (!episodeUrl && encoded) {
    try {
      episodeUrl = Buffer.from(encoded, 'base64').toString('utf8')
    } catch {
      episodeUrl = ''
    }
  }
  if (!episodeUrl) return { ok: false, error: 'missing url', comments: [] }
  try {
    const raw = await COMMENTS[platform](episodeUrl)
    return tuplePayload(raw)
  } catch (error) {
    return { ok: false, error: String((error as Error)?.message ?? error), comments: [] }
  }
}

async function handleDanmu(body: Record<string, unknown>) {
  const title = String(body.title ?? '').trim()
  const episode = Number(body.episode ?? 1) || 1
  if (!title) return { ok: false, error: 'missing title', comments: [] }
  const result = await SERVICE.fetch({
    title,
    keyword: body.keyword ? String(body.keyword) : undefined,
    year: body.year ? Number(body.year) : undefined,
    type: body.type ? (String(body.type) as never) : undefined,
    episode,
    episodeTitle: body.episodeTitle ? String(body.episodeTitle) : undefined,
    platform: body.platform ? (String(body.platform) as DanmuPlatform) : undefined,
    candidateId: body.candidateId ? String(body.candidateId) : undefined,
    requestKey: 'dashu',
  })
  return {
    ok: true,
    total: result.comments.length,
    totalRaw: result.totalRaw,
    platform: result.platform,
    platformLabel: result.platformLabel,
    matchedTitle: result.matchedTitle,
    candidateId: result.candidateId,
    candidates: result.candidates,
    comments: result.comments,
  }
}

function readBody(req: http.IncomingMessage): Promise<string> {
  return new Promise((resolve, reject) => {
    const chunks: Buffer[] = []
    let total = 0
    req.on('data', chunk => {
      const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk)
      total += buf.length
      if (total > 256 * 1024) {
        reject(new Error('body too large'))
        req.destroy()
        return
      }
      chunks.push(buf)
    })
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')))
    req.on('error', reject)
  })
}

async function route(req: http.IncomingMessage, res: http.ServerResponse) {
  const url = new URL(req.url ?? '/', 'http://127.0.0.1')
  const send = (status: number, payload: unknown) => {
    const text = JSON.stringify(payload)
    res.writeHead(status, {
      'Content-Type': 'application/json; charset=utf-8',
      'Content-Length': Buffer.byteLength(text),
      'Cache-Control': 'no-store',
    })
    res.end(text)
  }
  if (req.method === 'GET' && url.pathname === '/health') {
    send(200, { ok: true, name: 'dashu-danmu', platforms: PLATFORMS })
    return
  }
  if (req.method !== 'POST') {
    send(405, { ok: false, error: 'method not allowed' })
    return
  }
  let raw = ''
  try {
    raw = await readBody(req)
  } catch {
    send(413, { ok: false, error: 'body too large' })
    return
  }
  let body: Record<string, unknown> = {}
  if (raw.trim()) {
    try {
      body = JSON.parse(raw) as Record<string, unknown>
    } catch {
      send(400, { ok: false, error: 'bad json' })
      return
    }
  }
  try {
    if (url.pathname === '/search') send(200, await handleSearch(body))
    else if (url.pathname === '/comments') send(200, await handleComments(body))
    else if (url.pathname === '/danmu') send(200, await handleDanmu(body))
    else send(404, { ok: false, error: 'not found' })
  } catch (error) {
    send(500, { ok: false, error: String((error as Error)?.message ?? error) })
  }
}

const argPort = Number(process.argv.find(a => a.startsWith('--port='))?.split('=')[1] ?? process.env.PORT ?? 0)
const server = http.createServer((req, res) => {
  route(req, res).catch(() => {
    try {
      res.writeHead(500, { 'Content-Type': 'application/json' })
      res.end('{"ok":false}')
    } catch {
      /* ignore */
    }
  })
})

server.listen(argPort, '127.0.0.1', () => {
  const address = server.address()
  const port = typeof address === 'object' && address ? address.port : argPort
  process.stdout.write(`PORT=${port}\n`)
})
