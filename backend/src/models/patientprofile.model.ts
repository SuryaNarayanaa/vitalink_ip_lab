import mongoose from "mongoose";
import { DosageScheduleSchema, InrLogSchema, HealthLogSchema } from "./index";

const PatientProfileSchema = new mongoose.Schema({
  assigned_doctor_id: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    index: true
  },
  /** Fence generation of the doctor assignment currently stored above. */
  assigned_doctor_fence: { type: Number, default: 0, min: 0 },
  hospital_id: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Hospital',
    index: true
  },
  demographics: {
    name: { type: String, required: [true, "Name is required"], maxlength: 200 },
    age: { type: Number, min: 1, max: 120, validate: Number.isInteger },
    gender: {
      type: String,
      enum: ["Male", "Female", "Other"]
    },
    phone: { type: String },
    phone_verification: {
      status: {
        type: String,
        enum: ['PENDING', 'VERIFIED'],
        default: 'PENDING',
      },
      verified_at: { type: Date },
    },
    next_of_kin: {
      name: { type: String, maxlength: 200 },
      relation: { type: String, maxlength: 100 },
      phone: { type: String, maxlength: 30 }
    }
  },
  medical_config: {
    diagnosis: { type: String },
    therapy_drug: { type: String },
    therapy_start_date: { type: Date },
    target_inr: {
      min: { type: Number, default: 2.0, min: Number.MIN_VALUE, max: 20, validate: Number.isFinite },
      max: {
        type: Number,
        default: 3.0,
        min: Number.MIN_VALUE,
        max: 20,
        validate: [
          { validator: Number.isFinite, message: 'Target INR maximum must be a finite number' },
          {
            validator: function (this: any, value: number) {
              const min = this?.medical_config?.target_inr?.min
              return min === undefined || min === null || min < value
            },
            message: 'Target INR minimum must be less than maximum',
          },
        ],
      }
    },
    next_review_date: { type: Date },
    instructions: {
      type: [{ type: String, maxlength: 500 }],
      validate: [(value: string[]) => value.length <= 50, 'No more than 50 instructions are allowed'],
    },
    taken_doses: { type: [Date] }
  },
  medical_history: [{
    diagnosis: { type: String, maxlength: 500 },
    duration_value: { type: Number, min: Number.MIN_VALUE, validate: Number.isFinite },
    duration_unit: { type: String, enum: ['Days', 'Weeks', 'Months', 'Years'] },
  }],
  weekly_dosage: DosageScheduleSchema,
  inr_history: [InrLogSchema],
  health_logs: [HealthLogSchema],
  account_status: {
    type: String,
    enum: ['Active', 'Discharged', 'Deceased', 'AssignmentConflict'],
    default: 'Active'
  },
  /**
   * Durable fail-closed state used only when a concurrent lifecycle transition
   * makes both sides of a reassignment unsafe. This is not a clinical
   * discharge and requires explicit operator reconciliation.
   */
  assignment_conflict: {
    detected_at: { type: Date },
    attempted_doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    previous_doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    reason: { type: String, maxlength: 200 },
  },
  profile_picture_url: { type: String },
  profile_picture_file_asset_id: { type: mongoose.Schema.Types.ObjectId, ref: 'FileAsset' },
  /** Short-lived upload leases fence file purge from concurrent object creation. */
  file_operation_leases: [{
    lease_id: { type: String, required: true },
    expires_at: { type: Date, required: true },
  }],
  /** Durable progress for the separately authorized patient-data purge workflow. */
  file_purge: {
    state: { type: String, enum: ['PURGING', 'FAILED', 'COMPLETE'] },
    execution_id: { type: String },
    lease_expires_at: { type: Date },
    started_at: { type: Date },
    completed_at: { type: Date },
    last_error: { type: String, maxlength: 500 },
  },
}, { timestamps: true });

PatientProfileSchema.pre('validate', function () {
  const targetInr = this.medical_config?.target_inr
  if (
    targetInr &&
    targetInr.min !== undefined &&
    targetInr.max !== undefined &&
    !(targetInr.min < targetInr.max)
  ) {
    this.invalidate('medical_config.target_inr', 'Target INR minimum must be less than maximum')
  }
})

PatientProfileSchema.index({ assigned_doctor_id: 1, hospital_id: 1, account_status: 1 })
PatientProfileSchema.index({ account_status: 1, hospital_id: 1 })

export interface PatientProfileDocument extends mongoose.Document, mongoose.InferSchemaType<typeof PatientProfileSchema> { }

export default mongoose.model<PatientProfileDocument>("PatientProfile", PatientProfileSchema)
