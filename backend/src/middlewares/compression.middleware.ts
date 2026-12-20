import { NextFunction, Request, Response } from 'express'
import zlib from 'zlib'

const COMPRESSION_THRESHOLD_BYTES = 1024
const GZIP_LEVEL = 4

function acceptsGzip(headerValue: string | undefined): boolean {
  if (!headerValue) return false
  for (const part of headerValue.split(',')) {
    const [rawEncoding, ...params] = part.trim().toLowerCase().split(';')
    if (rawEncoding !== 'gzip' && rawEncoding !== '*') continue
    let q = 1
    for (const param of params) {
      const [key, val] = param.trim().split('=')
      if (key === 'q') {
        const parsed = Number(val)
        q = Number.isFinite(parsed) ? parsed : 0
      }
    }
    if (rawEncoding === 'gzip') return q > 0
    if (rawEncoding === '*' && q > 0) return true
  }
  return false
}

function isAuthPath(url: string): boolean {
  const path = url.split('?')[0].toLowerCase()
  return /^\/api(?:\/v\d+)?\/auth(?:\/|$)/.test(path)
}

/**
 * Lightweight gzip compression for buffered non-auth GET JSON responses >= 1 KB.
 * Never compresses SSE streams or /auth/* responses (avoids BREACH surface on
 * credential/token payloads) and always preserves Cache-Control headers.
 */
export function compressJsonResponses(req: Request, res: Response, next: NextFunction): void {
  if (req.method !== 'GET' || isAuthPath(req.originalUrl)) {
    next()
    return
  }

  res.vary('Accept-Encoding')
  if (!acceptsGzip(req.headers['accept-encoding'])) {
    next()
    return
  }

  const originalJson = res.json.bind(res)
  res.json = ((body: unknown) => {
    if (res.headersSent || res.getHeader('Content-Encoding') || res.getHeader('ETag')) {
      return originalJson(body)
    }
    const contentType = String(res.getHeader('Content-Type') ?? '')
    if (contentType.includes('text/event-stream')) {
      return originalJson(body)
    }

    const serialized = JSON.stringify(body)
    const rawBuffer = Buffer.from(serialized, 'utf8')
    if (rawBuffer.byteLength < COMPRESSION_THRESHOLD_BYTES) {
      return originalJson(body)
    }

    const compressed = zlib.gzipSync(rawBuffer, { level: GZIP_LEVEL })
    if (compressed.byteLength >= rawBuffer.byteLength) {
      return originalJson(body)
    }

    if (!res.getHeader('Content-Type')) {
      res.setHeader('Content-Type', 'application/json; charset=utf-8')
    }
    res.setHeader('Content-Encoding', 'gzip')
    res.setHeader('Content-Length', String(compressed.byteLength))
    return res.send(compressed)
  }) as Response['json']

  next()
}
