import { mkdirSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { loadEnv } from 'vite'

// Keep the Android network exception scoped to the configured API host.
const root = fileURLToPath(new URL('./', import.meta.url))
const env = loadEnv('server', fileURLToPath(new URL('../', import.meta.url)), 'VITE_')
const api = new URL(env.VITE_API_BASE_URL)
if (!['http:', 'https:'].includes(api.protocol)) throw new Error('API 地址必须使用 HTTP 或 HTTPS')
if (['localhost', '127.0.0.1', '[::1]'].includes(api.hostname)) throw new Error('安卓真机无法使用电脑 localhost，请配置服务器地址')
const app = `${root}build/`
// Only the configured API host and the packaged application origin may use HTTP.
mkdirSync(`${app}res/xml`, { recursive: true })
const escape = (text) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;')
writeFileSync(`${app}res/xml/network_security_config.xml`, `<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
  <base-config cleartextTrafficPermitted="false"><trust-anchors><certificates src="system" /></trust-anchors></base-config>
  <domain-config cleartextTrafficPermitted="true"><domain includeSubdomains="false">tauri.localhost</domain><domain includeSubdomains="false">localhost</domain></domain-config>
  ${api.protocol === 'http:' ? `<domain-config cleartextTrafficPermitted="true"><domain includeSubdomains="false">${escape(api.hostname)}</domain></domain-config>` : ''}
</network-security-config>
`)
console.log(`Android API host prepared: ${api.hostname}`)
