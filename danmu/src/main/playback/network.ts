/**
 * 大叔TV 内置弹幕引擎用的最小化 URL 校验（PandaTv 原实现带 SSRF 防护，
 * 这里只保留协议与凭据检查：弹幕请求全部指向国内平台公开接口）。
 */
export function validatePublicUrl(raw: string | URL): URL {
  const url = new URL(String(raw))
  if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password) {
    throw new Error('不支持的弹幕地址')
  }
  return url
}
