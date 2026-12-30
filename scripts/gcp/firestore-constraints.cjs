// Synthetic pre-seed rehearsal. Require empty target collections and remove only our IDs.
const assert = require('node:assert/strict')
const { run, mongoose, models } = require('./firestore.cjs')
const { SystemConfig, Invoice, AdminMfaChallenge } = models
const id = () => new mongoose.Types.ObjectId()

async function race(left, right) {
  const results = await Promise.allSettled([left, right])
  const rejected = results.filter(r => r.status === 'rejected')
  if (rejected.some(r => r.reason.code !== 11000)) throw rejected[0].reason
  assert.equal(rejected.length, 1, 'expected one duplicate-key rejection')
  return results.find(r => r.status === 'fulfilled').value
}

run(async () => {
  const ids = Array.from({ length: 12 }, id)
  const targets = [SystemConfig, Invoice, AdminMfaChallenge]
  for (const model of targets) {
    assert.equal(await model.countDocuments(), 0, 'Run only before seeding')
    const indexes = await model.collection.indexes()
    assert(indexes.some(i => i.unique && i.sparse), 'Missing guard on ' + model.modelName)
  }
  try {
    const config = await race(SystemConfig.create({ _id: ids[0] }), SystemConfig.create({ _id: ids[1] }))
    assert(!('active_slot' in config.toJSON()))
    config.is_active = false
    await config.save()
    await SystemConfig.create({ _id: ids[2], is_active: false })
    await SystemConfig.create({ _id: ids[3] })
    assert.equal(await SystemConfig.countDocuments({ is_active: true }), 1)
    console.log('Active config race and release passed')

    const hospital = id()
    const invoice = (n, hospital_id = hospital) => ({
      _id: ids[n], hospital_id, billing_period: '2026-12', invoice_number: String(ids[n]),
      due_date: new Date(), amount: 1, plan: 'Synthetic',
    })
    await race(Invoice.create(invoice(4)), Invoice.create(invoice(5)))
    const other = invoice(6, id())
    await Invoice.findOneAndUpdate({ hospital_id: other.hospital_id, billing_period: other.billing_period },
      { $setOnInsert: other }, { upsert: true, returnDocument: 'after' })
    await assert.rejects(Invoice.create(invoice(7, other.hospital_id)), { code: 11000 })
    await Invoice.collection.insertMany([8, 9].map(n => {
      const record = invoice(n)
      delete record.billing_period
      return record
    }))
    console.log('Invoice race, upsert, separate tenants and missing periods passed')

    const user_id = id()
    const challenge = n => ({ _id: ids[n], user_id, user_type: 'ADMIN', security_version: 0, max_attempts: 5, expires_at: new Date(Date.now() + 60000) })
    const winner = await race(AdminMfaChallenge.create(challenge(10)), AdminMfaChallenge.create(challenge(11)))
    const claimed = { _id: winner._id }
    await AdminMfaChallenge.updateOne(claimed, { $set: { status: 'VERIFIED' } })
    const pipeline = status => AdminMfaChallenge.findOneAndUpdate(claimed, [{ $set: { status } }],
      { updatePipeline: true, returnDocument: 'after' }).exec()
    await pipeline('PENDING')
    const next = challenge(winner._id.equals(ids[10]) ? 11 : 10)
    await assert.rejects(AdminMfaChallenge.create(next), { code: 11000 })
    await pipeline('LOCKED')
    await AdminMfaChallenge.create(next)
    await assert.rejects(pipeline('PENDING'), { code: 11000 })
    await AdminMfaChallenge.updateMany({ user_id }, { $set: { status: 'CANCELLED' } })
    assert.equal(await AdminMfaChallenge.countDocuments({ pending_user: user_id }), 0)
    console.log('MFA race, consume, compensation, lock and cancellation passed')
  } finally {
    for (const model of targets) {
      await model.deleteMany({ _id: { $in: ids } })
      assert.equal(await model.countDocuments({ _id: { $in: ids } }), 0)
    }
  }
})
