import { describe, expect, test } from '@jest/globals'
import express from 'express'
import http from 'http'
import zlib from 'zlib'
import { compressJsonResponses } from '@alias/middlewares/compression.middleware'

async function makeRawRequest(
  port: number,
  path: string,
  headers: Record<string, string> = {},
): Promise<{ status: number; headers: http.IncomingHttpHeaders; body: Buffer }> {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path, method: 'GET', headers }, (res) => {
      const chunks: Buffer[] = []
      res.on('data', (chunk) => chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk)))
      res.on('end', () => resolve({
        status: res.statusCode ?? 0,
        headers: res.headers,
        body: Buffer.concat(chunks),
      }))
    })
    req.on('error', reject)
    req.end()
  })
}

describe('compressJsonResponses middleware', () => {
  let server: http.Server
  let port: number
  const largePayload = { items: Array.from({ length: 80 }, (_, i) => ({ id: i, label: 'patient-record-entry' })) }

  beforeAll(async () => {
    const app = express()
    app.use(compressJsonResponses)
    app.get('/api/v1/doctors/patients', (_req, res) => {
      res.setHeader('Cache-Control', 'no-store')
      res.json(largePayload)
    })
    app.get('/api/v1/small', (_req, res) => {
      res.json({ ok: true })
    })
    app.get('/api/v1/auth/me', (_req, res) => {
      res.json(largePayload)
    })
    app.get('/api/v1/app-properties', (_req, res) => {
      res.setHeader('ETag', '"properties-v1-test"')
      res.json(largePayload)
    })

    server = app.listen(0, '127.0.0.1')
    await new Promise<void>((resolve) => server.once('listening', resolve))
    port = (server.address() as any).port
  })

  afterAll(async () => {
    await new Promise<void>((resolve) => server.close(() => resolve()))
  })

  test('gzip-compresses non-auth GET JSON responses >= 1 KB when client accepts gzip', async () => {
    const res = await makeRawRequest(port, '/api/v1/doctors/patients', { 'Accept-Encoding': 'gzip, deflate' })
    expect(res.status).toBe(200)
    expect(res.headers['content-encoding']).toBe('gzip')
    expect(String(res.headers['vary'])).toContain('Accept-Encoding')
    expect(res.headers['cache-control']).toBe('no-store')
    const decoded = JSON.parse(zlib.gunzipSync(res.body).toString('utf8'))
    expect(decoded).toEqual(largePayload)
    expect(res.body.byteLength).toBeLessThan(Buffer.byteLength(JSON.stringify(largePayload)) / 3)
  })

  test('skips compression when gzip is explicitly rejected via q=0', async () => {
    const res = await makeRawRequest(port, '/api/v1/doctors/patients', { 'Accept-Encoding': 'gzip;q=0, identity' })
    expect(res.status).toBe(200)
    expect(res.headers['content-encoding']).toBeUndefined()
    expect(JSON.parse(res.body.toString('utf8'))).toEqual(largePayload)
  })

  test('never compresses /auth/* responses or strong-ETag responses or payloads under 1 KB', async () => {
    const [authRes, etagRes, smallRes] = await Promise.all([
      makeRawRequest(port, '/api/v1/auth/me', { 'Accept-Encoding': 'gzip' }),
      makeRawRequest(port, '/api/v1/app-properties', { 'Accept-Encoding': 'gzip' }),
      makeRawRequest(port, '/api/v1/small', { 'Accept-Encoding': 'gzip' }),
    ])
    expect(authRes.headers['content-encoding']).toBeUndefined()
    expect(etagRes.headers['content-encoding']).toBeUndefined()
    expect(etagRes.headers['etag']).toBe('"properties-v1-test"')
    expect(smallRes.headers['content-encoding']).toBeUndefined()
  })
})
