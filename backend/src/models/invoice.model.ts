import mongoose from 'mongoose'
import { useFirestore } from '@alias/config/firestore'

export enum InvoiceStatus {
  PENDING = 'Pending',
  PAID = 'Paid',
  OVERDUE = 'Overdue',
}

const InvoiceSchema = new mongoose.Schema({
  invoice_number: {
    type: String,
    required: true,
    unique: true,
    trim: true,
  },
  hospital_id: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Hospital',
    required: true,
    index: true,
  },
  billing_period: {
    type: String,
    required: true,
    match: /^\d{4}-(0[1-9]|1[0-2])$/,
  },
  plan: {
    type: String,
    required: true,
    trim: true,
  },
  amount: {
    type: Number,
    required: true,
    min: 0,
  },
  status: {
    type: String,
    enum: Object.values(InvoiceStatus) as Array<InvoiceStatus | `${InvoiceStatus}`>,
    default: InvoiceStatus.PENDING,
  },
  issued_date: {
    type: Date,
    default: Date.now,
  },
  due_date: {
    type: Date,
    required: true,
  },
  payment_metadata: {
    type: mongoose.Schema.Types.Mixed,
  },
}, { timestamps: true })

InvoiceSchema.index({ status: 1, due_date: 1 })
// Prevent duplicate generation for a tenant/month even when two requests race.
// Legacy invoices have no billing period; exclude them so their null values do
// not prevent this index from being created on an existing deployment.
if (useFirestore) {
  InvoiceSchema.add({ period_slot: { type: String, select: false } })
  InvoiceSchema.index({ period_slot: 1 }, { unique: true, sparse: true })
  InvoiceSchema.pre('validate', function () {
    if (this.isNew || this.isModified('hospital_id') || this.isModified('billing_period')) {
      this.set('period_slot', typeof this.billing_period === 'string'
        ? `${this.hospital_id}:${this.billing_period}` : undefined)
    }
  })
  InvoiceSchema.pre(['updateOne', 'updateMany', 'findOneAndUpdate'], function () {
    const update = this.getUpdate()
    if (!update || Array.isArray(update) || ['hospital_id', 'billing_period'].some(field =>
      field in update || field in (update.$set ?? {}) || field in (update.$unset ?? {}))) {
      throw new Error('Invoice identity cannot change through a query')
    }
    if (!this.getOptions().upsert) return
    const insert = update.$setOnInsert
    if (!insert?.hospital_id || !insert.billing_period) throw new Error('Missing invoice identity')
    insert.period_slot = `${insert.hospital_id}:${insert.billing_period}`
  })
} else {
  InvoiceSchema.index(
    { hospital_id: 1, billing_period: 1 },
    { unique: true, partialFilterExpression: { billing_period: { $type: 'string' } } },
  )
}

export interface InvoiceDocument extends mongoose.InferSchemaType<typeof InvoiceSchema> {}

export default mongoose.model<InvoiceDocument>('Invoice', InvoiceSchema)
