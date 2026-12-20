import { NotificationType } from '@alias/models/notification.model'
import { buildSafePushPayload } from '@alias/services/notification-delivery.service'

const copy = (key: string) =>
  ({
    'branding.appName': 'VitaLink',
    'notification.push.message': 'You have a new VitaLink update',
  }[key] ?? key)

describe('buildSafePushPayload (event-specific, PHI-free lock-screen copy)', () => {
  test('tailors doctor push when a patient uploads an INR report without leaking PHI', () => {
    const payload = buildSafePushPayload({
      notificationId: 'notif-report-1',
      type: NotificationType.REPORT_AVAILABLE,
      changeType: 'INR_REPORT_SUBMITTED',
      recipientUserType: 'DOCTOR',
      copy,
    })

    expect(payload).toEqual({
      title: 'New INR Report',
      body: 'A patient uploaded their INR report.',
      data: { notification_id: 'notif-report-1' },
    })
  })

  test('tailors patient push for every doctor care-plan change type without sensitive details', () => {
    const cases: Array<[string, string, string]> = [
      ['NEXT_REVIEW_UPDATED', 'Review Date Scheduled', 'Your review date has been set.'],
      ['DOSAGE_UPDATED', 'Dosage Plan Updated', 'Your doctor updated your dosage schedule.'],
      ['REPORT_UPDATED', 'Report Reviewed', 'Your doctor reviewed your INR report.'],
      ['INSTRUCTIONS_UPDATED', 'Care Instructions Updated', 'Your doctor updated your care instructions.'],
      ['DOCTOR_REASSIGNED', 'Care Team Updated', 'Your assigned doctor has been updated.'],
      ['UNKNOWN_CHANGE', 'Care Plan Update', 'Your doctor shared a new care update.'],
    ]

    for (const [changeType, expectedTitle, expectedBody] of cases) {
      const payload = buildSafePushPayload({
        notificationId: `notif-${changeType}`,
        type: NotificationType.DOCTOR_UPDATE,
        changeType,
        recipientUserType: 'PATIENT',
        copy,
      })
      expect(payload.title).toBe(expectedTitle)
      expect(payload.body).toBe(expectedBody)
      expect(payload.data).toEqual({ notification_id: `notif-${changeType}` })
    }
  })

  test('tailors reminders, reassignments, missed-dose alerts by recipient role, and announcements', () => {
    expect(
      buildSafePushPayload({
        notificationId: 'n-reassign',
        type: NotificationType.PATIENT_REASSIGNED,
        recipientUserType: 'DOCTOR',
        copy,
      }),
    ).toEqual({
      title: 'Patient Assigned',
      body: 'A patient has been assigned to your roster.',
      data: { notification_id: 'n-reassign' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-dosage',
        type: NotificationType.DOSAGE_REMINDER,
        recipientUserType: 'PATIENT',
        copy,
      }),
    ).toEqual({
      title: 'Dosage Reminder',
      body: 'Time to take and log your scheduled dose.',
      data: { notification_id: 'n-dosage' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-inr',
        type: NotificationType.INR_REMINDER,
        recipientUserType: 'PATIENT',
        copy,
      }),
    ).toEqual({
      title: 'INR Test Reminder',
      body: 'Your next INR test is due. Open VitaLink to submit a report.',
      data: { notification_id: 'n-inr' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-review',
        type: NotificationType.APPOINTMENT_REMINDER,
        recipientUserType: 'PATIENT',
        copy,
      }),
    ).toEqual({
      title: 'Upcoming Review',
      body: 'You have an upcoming clinic review scheduled.',
      data: { notification_id: 'n-review' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-alert-patient',
        type: NotificationType.CRITICAL_ALERT,
        recipientUserType: 'PATIENT',
        copy,
      }),
    ).toEqual({
      title: 'Missed Dose Alert',
      body: 'You have missed scheduled doses. Open VitaLink to check your plan.',
      data: { notification_id: 'n-alert-patient' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-alert-doctor',
        type: NotificationType.CRITICAL_ALERT,
        recipientUserType: 'DOCTOR',
        copy,
      }),
    ).toEqual({
      title: 'Patient Adherence Alert',
      body: 'A patient on your roster has missed scheduled doses.',
      data: { notification_id: 'n-alert-doctor' },
    })

    expect(
      buildSafePushPayload({
        notificationId: 'n-announce',
        type: NotificationType.SYSTEM_ANNOUNCEMENT,
        recipientUserType: 'PATIENT',
        copy,
      }),
    ).toEqual({
      title: 'VitaLink Announcement',
      body: 'A new system announcement is available.',
      data: { notification_id: 'n-announce' },
    })
  })

  test('distinguishes doctor notes-only report updates from confirmed report reviews without leaking PHI', () => {
    const notesOnly = buildSafePushPayload({
      notificationId: 'notif-report-notes',
      type: NotificationType.DOCTOR_UPDATE,
      changeType: 'REPORT_UPDATED',
      reviewOutcome: 'notes_updated',
      changedFields: ['inr_history.notes'],
      recipientUserType: 'PATIENT',
      copy,
    })
    expect(notesOnly).toEqual({
      title: 'Doctor Note Added',
      body: 'Your doctor added notes to your INR report.',
      data: { notification_id: 'notif-report-notes' },
    })

    const notesOnlyFromFields = buildSafePushPayload({
      notificationId: 'notif-report-notes-2',
      type: NotificationType.DOCTOR_UPDATE,
      changeType: 'REPORT_UPDATED',
      changedFields: ['inr_history.notes'],
      recipientUserType: 'PATIENT',
      copy,
    })
    expect(notesOnlyFromFields.title).toBe('Doctor Note Added')
    expect(notesOnlyFromFields.body).toBe('Your doctor added notes to your INR report.')
    expect(notesOnlyFromFields.data).toEqual({ notification_id: 'notif-report-notes-2' })

    const reviewed = buildSafePushPayload({
      notificationId: 'notif-report-reviewed',
      type: NotificationType.DOCTOR_UPDATE,
      changeType: 'REPORT_UPDATED',
      reviewOutcome: 'reviewed',
      changedFields: ['inr_history.notes', 'inr_history.review_status'],
      recipientUserType: 'PATIENT',
      copy,
    })
    expect(reviewed).toEqual({
      title: 'Report Reviewed',
      body: 'Your doctor reviewed your INR report.',
      data: { notification_id: 'notif-report-reviewed' },
    })
  })

  test('falls back to configured generic copy for GENERAL or unrecognized notification types', () => {
    expect(
      buildSafePushPayload({
        notificationId: 'n-general',
        type: NotificationType.GENERAL,
        copy,
      }),
    ).toEqual({
      title: 'VitaLink',
      body: 'You have a new VitaLink update',
      data: { notification_id: 'n-general' },
    })
  })
})
