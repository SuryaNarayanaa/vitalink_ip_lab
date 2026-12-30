import mongoose from 'mongoose'
import { useFirestore } from '@alias/config/firestore'
import { UserType } from '@alias/validators'

export enum AdminMfaChallengeStatus {
  PENDING = 'PENDING',
  VERIFIED = 'VERIFIED',
  EXPIRED = 'EXPIRED',
  LOCKED = 'LOCKED',
  CANCELLED = 'CANCELLED',
}

const AdminMfaChallengeSchema = new mongoose.Schema({
  user_id: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: [true, 'User ID is required'],
  },
  user_type: {
    type: String,
    enum: [UserType.ADMIN] as Array<UserType.ADMIN | 'ADMIN'>,
    required: true,
    default: UserType.ADMIN,
  },
  status: {
    type: String,
    enum: Object.values(AdminMfaChallengeStatus) as Array<AdminMfaChallengeStatus | `${AdminMfaChallengeStatus}`>,
    default: AdminMfaChallengeStatus.PENDING,
    index: true,
  },
  expires_at: {
    type: Date,
    required: [true, 'MFA challenge expiration is required'],
  },
  /** Retain MFA challenge outcomes for security investigation before cleanup. */
  purge_at: {
    type: Date,
    required: true,
    default: () => new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
  },
  attempt_count: {
    type: Number,
    default: 0,
    min: 0,
  },
  max_attempts: {
    type: Number,
    required: true,
    min: 1,
  },
  factor_generation: {
    type: Number,
    required: true,
    default: 0,
  },
  /** Password/account generation authenticated before this MFA challenge. */
  security_version: {
    type: Number,
    required: true,
    min: 0,
  },
  verified_at: {
    type: Date,
  },
  metadata: {
    type: mongoose.Schema.Types.Mixed,
  },
}, { timestamps: true })

AdminMfaChallengeSchema.index({ purge_at: 1 }, { expireAfterSeconds: 0 })
AdminMfaChallengeSchema.index({ user_id: 1, status: 1, createdAt: -1 })

if (useFirestore) {
  AdminMfaChallengeSchema.add({ pending_user: { type: mongoose.Schema.Types.ObjectId, select: false } })
  AdminMfaChallengeSchema.index({ pending_user: 1 }, { unique: true, sparse: true })
  AdminMfaChallengeSchema.pre('validate', function () {
    if (this.isNew || this.isModified('status') || this.isModified('user_id')) {
      this.set('pending_user', this.status === 'PENDING' ? this.user_id : undefined)
    }
  })
  AdminMfaChallengeSchema.pre(['findOneAndUpdate', 'updateOne', 'updateMany'], function () {
    const update = this.getUpdate()
    if (Array.isArray(update)) {
      // Derive from the resulting status, including failed enrollment compensation.
      update.push({ $set: { pending_user: { $cond: [{ $eq: ['$status', 'PENDING'] }, '$user_id', '$$REMOVE'] } } })
    } else if (update && (update.$set?.status || update.status)) {
      if ((update.$set?.status ?? update.status) === 'PENDING') throw new Error('Reopening a challenge requires a pipeline')
      update.$unset = { ...update.$unset, pending_user: 1 }
    }
  })
}

export interface AdminMfaChallengeDocument extends mongoose.Document, mongoose.InferSchemaType<typeof AdminMfaChallengeSchema> {}

export default mongoose.model<AdminMfaChallengeDocument>('AdminMfaChallenge', AdminMfaChallengeSchema)
