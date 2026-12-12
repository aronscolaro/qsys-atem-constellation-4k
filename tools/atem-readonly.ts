#!/usr/bin/env node
import { Atem } from 'atem-connection'
import { RegisterExitHandlers, ThreadedClassManager } from 'threadedclass'

ThreadedClassManager.handleExit = RegisterExitHandlers.NO

function option(name: string, fallback: string): string {
  const index = process.argv.indexOf(name)
  return index >= 0 && process.argv[index + 1] ? process.argv[index + 1] : fallback
}

const ip = option('--ip', '')
const port = Number.parseInt(option('--port', '9910'), 10)
const timeoutMs = Number.parseInt(option('--timeout-ms', '12000'), 10)

async function main(): Promise<void> {
  if (!ip || ip.startsWith('--')) throw new Error('Specify the target switcher with --ip.')
  const atem = new Atem()
  const timeout = setTimeout(() => void atem.destroy(), timeoutMs)
  await new Promise<void>((resolve, reject) => {
    atem.once('connected', resolve)
    atem.once('error', (message) => reject(new Error(String(message))))
    void atem.connect(ip, port).catch(reject)
  })
  clearTimeout(timeout)

  const state = atem.state
  const inputs = Object.entries(state?.inputs ?? {})
    .map(([id, input]) => ({ id: Number(id), longName: input?.longName ?? '', shortName: input?.shortName ?? '' }))
    .sort((left, right) => left.id - right.id)

  console.log(JSON.stringify({
    endpoint: `${ip}:${port}`,
    productIdentifier: state?.info.productIdentifier,
    model: state?.info.model,
    apiVersion: state?.info.apiVersion,
    capabilities: state?.info.capabilities,
    mixEffects: state?.info.mixEffects,
    programInput: state?.video.mixEffects[0]?.programInput,
    previewInput: state?.video.mixEffects[0]?.previewInput,
    auxilliaries: state?.video.auxilliaries,
    downstreamKeyers: state?.video.downstreamKeyers?.length ?? 0,
    inputs,
  }, null, 2))

  try { await atem.disconnect() } catch { /* close below */ }
  await atem.destroy().catch(() => undefined)
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : String(error))
  process.exitCode = 1
})

