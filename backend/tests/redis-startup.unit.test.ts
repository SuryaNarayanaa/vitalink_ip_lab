import Redis from 'ioredis'
import { config } from '@alias/config'
import { checkRedisStartup } from '@alias/config/redis'

jest.mock('ioredis', () => jest.fn())
jest.mock('node:timers/promises', () => ({ setTimeout: jest.fn().mockResolvedValue(undefined) }))
jest.mock('@alias/utils/logger', () => ({ info: jest.fn() }))

describe('Cloud Run Redis startup', () => {
  const originalFlag = process.env.REDIS_REQUIRED_ON_STARTUP
  const originalUrl = config.redisUrl
  const probe = { connect: jest.fn(), ping: jest.fn(), disconnect: jest.fn(), on: jest.fn() }

  beforeEach(() => {
    process.env.REDIS_REQUIRED_ON_STARTUP = 'true'
    config.redisUrl = 'redis://10.0.0.7:6379'
    ;(Redis as unknown as jest.Mock).mockReturnValue(probe)
    probe.connect.mockResolvedValue(undefined)
    probe.ping.mockResolvedValue('PONG')
  })

  afterEach(() => {
    if (originalFlag === undefined) delete process.env.REDIS_REQUIRED_ON_STARTUP
    else process.env.REDIS_REQUIRED_ON_STARTUP = originalFlag
    config.redisUrl = originalUrl
  })

  it('leaves other deployments alone', async () => {
    delete process.env.REDIS_REQUIRED_ON_STARTUP
    await checkRedisStartup()
    expect(Redis).not.toHaveBeenCalled()
  })

  it('fails immediately on a missing secret', async () => {
    config.redisUrl = ''
    await expect(checkRedisStartup()).rejects.toThrow('REDIS_URL')
    expect(Redis).not.toHaveBeenCalled()
  })

  it('retries while the network starts, then releases the probe connection', async () => {
    probe.connect.mockRejectedValueOnce(new Error('unreachable'))
    await checkRedisStartup()
    expect(Redis).toHaveBeenCalledWith(expect.objectContaining({ host: '10.0.0.7', port: 6379 }))
    expect(probe.connect).toHaveBeenCalledTimes(2)
    expect(probe.ping).toHaveBeenCalledTimes(1)
    expect(probe.disconnect).toHaveBeenCalledTimes(2)
  })

  it('requires PONG and limits retries', async () => {
    probe.ping.mockResolvedValue('unexpected')
    await expect(checkRedisStartup()).rejects.toThrow('Redis startup PING failed')
    expect(probe.disconnect).toHaveBeenCalledTimes(24)
  })
})
