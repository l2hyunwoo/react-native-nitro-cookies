import { useEffect, useState } from 'react'
import { Text, View } from 'nitro-ui-renderer'
import { runSmoke } from './smoke'

export function App() {
  const [status, setStatus] = useState('running')
  useEffect(() => {
    runSmoke().then(setStatus, (error: unknown) => {
      console.info(`SMOKE DONE pass=0 fail=1 ${String(error)}`)
      setStatus(String(error))
    })
  }, [])
  return (
    <View layout={{ flex: 1, justifyContent: 'center', alignItems: 'center' }}>
      <Text>{status}</Text>
    </View>
  )
}
