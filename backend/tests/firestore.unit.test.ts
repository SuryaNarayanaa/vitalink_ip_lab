import { firestoreUri } from '@alias/config/firestore'

function provider(uri: string) {
  let result: any
  jest.isolateModules(() => {
    const { config } = require('@alias/config')
    config.databaseUrl = uri
    const connection = require('@alias/config/firestore')
    const { SystemConfig, Invoice, AdminMfaChallenge } = require('@alias/models')
    result = { ...connection, SystemConfig, Invoice, AdminMfaChallenge }
  })
  return result
}

describe('Firestore deployment isolation', () => {
  it('retains Atlas partial indexes and does not supply Google authentication to Atlas', () => {
    const atlas = provider('mongodb://localhost:27017/local')
    expect(atlas.databaseOptions()).toEqual({})
    expect(atlas.SystemConfig.schema.indexes()).toContainEqual([
      { is_active: 1 }, expect.objectContaining({ partialFilterExpression: { is_active: true } }),
    ])
    expect(atlas.Invoice.schema.indexes()).toContainEqual([
      { hospital_id: 1, billing_period: 1 }, expect.objectContaining({ partialFilterExpression: expect.any(Object) }),
    ])
    expect(atlas.AdminMfaChallenge.schema.path('pending_user')).toBeUndefined()
  })

  it('rejects another Firestore host or a URI missing load balancing', () => {
    for (const uri of [firestoreUri.replace('eur3', 'other'), firestoreUri.replace('loadBalanced=true&', '')]) {
      expect(() => provider(uri).databaseOptions()).toThrow('Unexpected Firestore')
    }
  })

  it('selects only the approved endpoint and checks sparse uniqueness', async () => {
    const fs = provider(firestoreUri)
    expect(fs.databaseOptions()).toMatchObject({
      autoIndex: false, autoCreate: false,
      authMechanismProperties: { ALLOWED_HOSTS: [fs.firestoreHost], ENVIRONMENT: 'gcp', TOKEN_RESOURCE: 'FIRESTORE' },
    })
    for (const [model, field] of [[fs.SystemConfig, 'active_slot'], [fs.Invoice, 'period_slot'],
      [fs.AdminMfaChallenge, 'pending_user']]) {
      expect(model.schema.indexes()).toContainEqual([{ [field]: 1 }, expect.objectContaining({ unique: true, sparse: true })])
      expect(model.schema.path(field).options.select).toBe(false)
    }
    const config = new fs.SystemConfig()
    await config.validate()
    expect(config.get('active_slot')).toBe(true)
    expect(config.toJSON()).not.toHaveProperty('active_slot')
    config.is_active = false
    await config.validate()
    expect(config.get('active_slot')).toBeUndefined()
  })
})
