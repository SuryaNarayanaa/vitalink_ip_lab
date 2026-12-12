import { config } from '@alias/config'
import { checkedBucket, providerForBucket } from '@alias/config/storage-provider'
import { createMetricsServer, observeRequest } from '@alias/utils/metrics'
import express from 'express'
import { createServer, Server } from 'node:http'
import { once } from 'node:events'
import type { AddressInfo } from 'node:net'

async function get(server: Server, path: string, expected: number) {
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  try {
    const { port } = server.address() as AddressInfo
    const result = await fetch(`http://127.0.0.1:${port}${path}`)
    expect(result.status).toBe(expected)
    return await result.text()
  } finally {
    server.close()
  }
}

const mockFile = { getSignedUrl: jest.fn(), download: jest.fn(), delete: jest.fn() }
const mockBucket = { file: jest.fn(() => mockFile), getMetadata: jest.fn(), getFiles: jest.fn() }
jest.mock('@google-cloud/storage', () => ({
  Storage: jest.fn(() => ({ bucket: () => mockBucket })),
}))
const files = jest.requireActual<typeof import('@alias/utils/fileUpload')>('@alias/utils/fileUpload')

describe('GCS storage', () => {
  const previous = { gcsBucket: config.gcsBucket, bucketName: config.bucketName }
  beforeEach(() => { Object.assign(config, { gcsBucket: 'new-gcs', bucketName: 'legacy-s3' }) })
  afterEach(() => { Object.assign(config, previous) })

  test('signs uploads with verified MIME and signs downloads for the same bucket', async () => {
    mockFile.getSignedUrl.mockResolvedValue(['https://example.invalid/signed'])
    const upload = await files.prepareFileUpload('reports', {
      buffer: Buffer.from('%PDF-1.7'), mimetype: 'application/pdf', originalname: 'test.pdf',
    } as Express.Multer.File)
    expect(upload.bucket).toBe('new-gcs')
    expect(mockFile.getSignedUrl).toHaveBeenCalledWith(expect.objectContaining({
      version: 'v4', action: 'write', contentType: 'application/pdf',
    }))
    await files.getDownloadUrl(upload.key, upload.bucket)
    expect(mockFile.getSignedUrl).toHaveBeenLastCalledWith(expect.objectContaining({ action: 'read' }))
    mockFile.download.mockResolvedValue([Buffer.from('%PDF-1.7')])
    expect(await files.readStoredFileMetadata(upload.key, upload.bucket)).toMatchObject({
      detectedMime: 'application/pdf', byteSize: 8,
    })
  })

  test('prevents provider confusion after a configuration change', () => {
    expect(providerForBucket('legacy-s3')).toBe('S3_COMPATIBLE')
    expect(providerForBucket('new-gcs')).toBe('GCS')
    expect(() => checkedBucket({ bucket: 'legacy-s3', storage_provider: 'GCS' })).toThrow()
    expect(() => checkedBucket({ bucket: 'new-gcs', storage_provider: 'S3_COMPATIBLE' })).toThrow()
  })

  test('purges exact generations only and refuses soft delete', async () => {
    mockBucket.getMetadata.mockResolvedValueOnce([{ softDeletePolicy: { retentionDurationSeconds: '604800' } }])
    await expect(files.purgeFilePermanently('a', 'new-gcs')).rejects.toThrow('soft delete')
    expect(mockBucket.getFiles).not.toHaveBeenCalled()
    mockBucket.getMetadata.mockResolvedValue([{}])
    const remove = jest.fn()
    mockBucket.getFiles.mockResolvedValue([[{ name: 'a', generation: 1, delete: remove },
      { name: 'a', generation: 2, delete: remove }, { name: 'ab', generation: 3, delete: remove }]])
    await files.purgeFilePermanently('a', 'new-gcs')
    expect(mockBucket.getFiles).toHaveBeenCalledWith({ versions: true, prefix: 'a' })
    expect(remove).toHaveBeenCalledTimes(2)
  })
})

test('metrics are isolated and exclude paths, identifiers and query strings', async () => {
  const api = createServer(express().use(observeRequest))
  await get(api, '/patient/example-name?token=sensitive', 404)
  await get(api, '/metrics', 404)
  const server = createMetricsServer()
  const result = await get(server, '/metrics', 200)
  expect(result).toContain('vitalink_http_duration_seconds_count{status_class="4xx"}')
  expect(result).not.toMatch(/example-name|sensitive/)
  await get(server, '/health', 404)
})
