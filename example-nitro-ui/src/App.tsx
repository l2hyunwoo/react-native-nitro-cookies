import { useEffect, useState } from 'react'
import { Text, View } from 'nitro-ui-renderer'
import NitroCookies from '@nitro-cookies/nitro-ui'

const URL = 'https://example.com/account'
const HOST = 'nitro-ui'

type Step = { name: string; kind: 'sync' | 'async'; run: () => unknown }

// Partial smoke: scripts/smoke.sh takes the expected members from SMOKE_MEMBERS.
const steps: Step[] = [
  { name: 'setSync', kind: 'sync', run: () => NitroCookies.setSync(URL, { name: 'smoke', value: 'nitro-ui', path: '/' }) },
  { name: 'getSync', kind: 'sync', run: () => NitroCookies.getSync(URL) },
  // Android reports false when nothing was removed, so clear after the set.
  { name: 'clearAll', kind: 'async', run: () => NitroCookies.clearAll() },
]

const expected: Record<string, (value: unknown) => boolean> = {
  clearAll: (v) => v === true,
  setSync: (v) => v === true,
  getSync: (v) => (v as Record<string, { value: string }>).smoke?.value === 'nitro-ui',
}

async function runSmoke(): Promise<string> {
  let pass = 0
  let fail = 0
  for (const step of steps) {
    const start = performance.now()
    let ok = false
    let detail: unknown
    try {
      detail = await step.run()
      ok = expected[step.name]!(detail)
    } catch (error) {
      detail = { error: String(error) }
    }
    const ms = (performance.now() - start).toFixed(2)
    console.info(`SMOKE ${HOST} ${step.name} ${step.kind} ${ok ? 'ok' : 'fail'} ${ms} ${JSON.stringify({ value: detail })}`)
    if (ok) pass++
    else fail++
  }
  const done = `SMOKE DONE pass=${pass} fail=${fail}`
  console.info(done)
  return done
}

export function App() {
  const [status, setStatus] = useState('running')
  useEffect(() => {
    runSmoke().then(setStatus, (error: unknown) => setStatus(String(error)))
  }, [])
  return (
    <View layout={{ flex: 1, justifyContent: 'center', alignItems: 'center' }}>
      <Text>{status}</Text>
    </View>
  )
}
