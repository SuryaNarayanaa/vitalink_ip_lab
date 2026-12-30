const { run, mongoose } = require('./firestore.cjs')

// Never drop or silently replace indexes. Provision before serving any requests.
run(async db => {
  const create = process.argv[2] === '--create'
  const present = new Set((await db.listCollections({}, { nameOnly: true }).toArray()).map(x => x.name))
  if (!create) {
    await require('./firestore.cjs').backend('./build/src/config/firestore').verifyFirestoreIndexes()
    console.log('Startup index verification passed')
    return
  }
  const jobs = []
  for (const model of Object.values(mongoose.models)) {
    // Empty unindexed collections need not appear in Firestore listCollections.
    if (!model.schema.indexes().length) continue
    const name = model.collection.name
    if (!present.has(name)) {
      await db.createCollection(name)
    }
    const collection = db.collection(name)
    const indexes = await collection.indexes()
    for (const [key, options] of model.schema.indexes()) {
      if (options.partialFilterExpression) throw new Error('Unsupported partial index on ' + name)
      const existing = indexes.find(i => JSON.stringify(i.key) === JSON.stringify(key))
      if (existing && Boolean(existing.unique) === Boolean(options.unique) &&
          Boolean(existing.sparse) === Boolean(options.sparse) &&
          existing.expireAfterSeconds === options.expireAfterSeconds &&
          (!key.refresh_token_history_hashes || existing.firestoreOptions?.multikey)) continue
      const label = name + '.' + Object.keys(key).join(',')
      if (existing) throw new Error('Missing or incompatible index ' + label)
      jobs.push({ collection, key, options, label })
    }
  }
  jobs.sort((a, b) => Number(Boolean(b.options.unique)) - Number(Boolean(a.options.unique)))
  console.log('Collections', Object.keys(mongoose.models).length, 'indexes to create', jobs.length)
  let failed = 0
  async function worker() {
    while (jobs.length) {
      const { collection, key, options, label } = jobs.shift()
      try {
        await collection.createIndex(key, options)
        console.log('Built', label)
      } catch (error) {
        console.error(label, error.code, error.message.slice(0, 180))
        failed++
      }
    }
  }
  await Promise.all(Array.from({ length: 16 }, worker))
  if (failed) throw new Error(failed + ' index builds failed')
})
