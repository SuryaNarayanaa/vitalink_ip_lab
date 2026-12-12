import { createServer } from 'node:http'
import type { RequestHandler } from 'express'
import { Histogram, Registry } from 'prom-client'

const registry = new Registry()
const duration = new Histogram({
  name: 'vitalink_http_duration_seconds',
  help: 'Completed API requests by HTTP status class',
  labelNames: ['status_class'],
  registers: [registry],
})

export const observeRequest: RequestHandler = (_req, res, next) => {
  const end = duration.startTimer()
  res.once('finish', () => end({ status_class: Math.floor(res.statusCode / 100) + 'xx' }))
  next()
}

export function createMetricsServer() {
  return createServer(async (req, res) => {
    if (req.method !== 'GET' || req.url !== '/metrics') {
      res.writeHead(404).end()
      return
    }
    try {
      const data = await registry.metrics()
      res.writeHead(200, { 'Content-Type': registry.contentType }).end(data)
    } catch {
      res.writeHead(500).end()
    }
  })
}
