import mongoose from 'mongoose'
import { useFirestore } from '@alias/config/firestore'

const SystemConfigSchema = new mongoose.Schema({
  inr_thresholds: {
    critical_low: { type: Number, default: 1.5, min: Number.MIN_VALUE, validate: Number.isFinite },
    critical_high: { type: Number, default: 4.5, min: Number.MIN_VALUE, validate: Number.isFinite },
  },
  session_timeout_minutes: {
    type: Number,
    default: 30,
    min: 1,
    max: 1440,
  },
  rate_limit: {
    max_requests: { type: Number, default: 100 },
    window_minutes: { type: Number, default: 15 },
  },
  feature_flags: {
    type: Map,
    of: Boolean,
    default: {
      maintenance_mode: false,
      patient_registration_enabled: true,
      notifications_enabled: true,
    },
  },
  is_active: {
    type: Boolean,
    default: true,
  },
}, { timestamps: true })

if (useFirestore) {
  SystemConfigSchema.add({ active_slot: { type: Boolean, select: false } })
  SystemConfigSchema.index({ active_slot: 1 }, { sparse: true, unique: true })
  SystemConfigSchema.set('toJSON', { transform: (_doc, ret) => { Reflect.deleteProperty(ret, 'active_slot') } })
  SystemConfigSchema.pre(['updateOne', 'updateMany', 'findOneAndUpdate'], function () {
    const update = this.getUpdate()
    if (!update || Array.isArray(update) || this.getOptions().upsert) {
      throw new Error('Use document creation or a direct active status update')
    }
    const active = update.$set?.is_active ?? update.is_active
    if (active === true) update.$set = { ...update.$set, active_slot: true }
    else if (active === false || update.$unset?.is_active) update.$unset = { ...update.$unset, active_slot: 1 }
  })
  SystemConfigSchema.pre('validate', function () {
    if (this.isNew || this.isModified('is_active')) this.set('active_slot', this.is_active ? true : undefined)
  })
} else {
  SystemConfigSchema.index(
    { is_active: 1 },
    { unique: true, partialFilterExpression: { is_active: true } },
  )
}

export interface SystemConfigDocument extends mongoose.InferSchemaType<typeof SystemConfigSchema> {}

export default mongoose.model<SystemConfigDocument>('SystemConfig', SystemConfigSchema)
