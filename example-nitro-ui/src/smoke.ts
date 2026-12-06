import { Platform } from 'nitro-ui-core'
import NitroCookies, { CookieErrorCode, type Cookie } from '@nitro-cookies/nitro-ui'

// Same inputs and verdict rules as the React Native smoke (example/src/smoke.tsx).
// getFromResponse* make a real GET to this URL; it needs network access.
const url = 'https://example.com/account'
const cookie: Cookie = { name: 'nitro_smoke', value: 'smoke', path: '/account', domain: 'example.com', secure: true }
const header = 'nitro_smoke_header=smoke; Path=/; Secure; HttpOnly'
const useWebKit = false
const twoPaths: Cookie[] = [
  { ...cookie, path: '/', value: 'root' },
  { ...cookie, path: '/account', value: 'account' },
]
const identity = { name: cookie.name, path: cookie.path ?? '/', domain: cookie.domain }

const calls: Record<keyof typeof NitroCookies, () => unknown> = {
  get: () => NitroCookies.get(url, useWebKit),
  getSync: () => NitroCookies.getSync(url),
  getList: () => NitroCookies.getList(url, useWebKit),
  getListSync: () => NitroCookies.getListSync(url),
  getAll: () => NitroCookies.getAll(useWebKit),
  getAllList: () => NitroCookies.getAllList(useWebKit),
  getCookieHeader: () => NitroCookies.getCookieHeader(url, useWebKit),
  getCookieHeaderSync: () => NitroCookies.getCookieHeaderSync(url),
  getFromResponse: () => NitroCookies.getFromResponse(url),
  getFromResponseList: () => NitroCookies.getFromResponseList(url),
  set: () => NitroCookies.set(url, cookie, useWebKit),
  setSync: () => NitroCookies.setSync(url, cookie),
  setMany: () => NitroCookies.setMany(url, twoPaths, useWebKit),
  setManySync: () => NitroCookies.setManySync(url, twoPaths),
  setFromResponse: () => NitroCookies.setFromResponse(url, header),
  setFromResponseSync: () => NitroCookies.setFromResponseSync(url, header),
  clearCookie: () => NitroCookies.clearCookie(url, identity, useWebKit),
  clearCookieSync: () => NitroCookies.clearCookieSync(url, identity),
  clearByName: () => NitroCookies.clearByName(url, cookie.name, useWebKit),
  clearByNameSync: () => NitroCookies.clearByNameSync(url, cookie.name),
  clearAll: () => NitroCookies.clearAll(useWebKit),
  flush: () => NitroCookies.flush(),
  removeSessionCookies: () => NitroCookies.removeSessionCookies(),
}

// Rejections documented in the public JSDoc count as ok.
const documentedRejections: Partial<Record<string, string>> =
  Platform.OS === 'android'
    ? { getAll: CookieErrorCode.PLATFORM_UNSUPPORTED, getAllList: CookieErrorCode.PLATFORM_UNSUPPORTED }
    : {}

const show = (value: unknown) => (JSON.stringify(value) ?? 'undefined').slice(0, 300)

export async function runSmoke(): Promise<string> {
  let pass = 0
  let fail = 0
  for (const member of Object.keys(NitroCookies)) {
    const call = calls[member as keyof typeof NitroCookies]
    let kind = 'sync'
    let ok = false
    let detail: unknown
    const start = performance.now()
    try {
      if (!call) throw new Error(`no smoke input for ${member}`)
      let result = call()
      if (result instanceof Promise) {
        kind = 'async'
        result = await result
      }
      ok = documentedRejections[member] === undefined
      detail = result
    } catch (error) {
      const { code, message } = error as { code?: string; message?: string }
      ok = code !== undefined && documentedRejections[member] === code
      detail = { code, message: message?.split('\n')[0] }
    }
    const ms = (performance.now() - start).toFixed(1)
    if (ok) pass++
    else fail++
    console.info(`SMOKE nitro-ui ${member} ${kind} ${ok ? 'ok' : 'fail'} ${ms} ${show(detail)}`)
  }
  const done = `SMOKE DONE pass=${pass} fail=${fail}`
  console.info(done)
  return done
}
