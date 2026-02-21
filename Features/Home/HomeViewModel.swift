import Foundation

struct UpcomingMedicationItem: Identifiable, Hashable {
    let id: UUID
    let medication: Medication
    let memberName: String
    let nextDoseAt: Date
}

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var todaysEvents: [CalendarEvent] = []
    @Published var upcomingMedications: [UpcomingMedicationItem] = []
    @Published var dueTasks: [TaskItem] = []
    @Published var recentEntries: [JournalEntry] = []
    @Published var quickAddTitle = ""
    @Published var quickAddDate = Date()
    @Published var quickAddNote = ""

    let user: AuthenticatedUser
    let household: Household

    private let calendarService: CalendarServicing
    private let journalService: JournalServicing
    private let medicationService: MedicationServicing
    private let taskService: TaskServicing
    private let notificationService: NotificationServicing

    init(
        user: AuthenticatedUser,
        household: Household,
        calendarService: CalendarServicing,
        journalService: JournalServicing,
        medicationService: MedicationServicing,
        taskService: TaskServicing,
        notificationService: NotificationServicing
    ) {
        self.user = user
        self.household = household
        self.calendarService = calendarService
        self.journalService = journalService
        self.medicationService = medicationService
        self.taskService = taskService
        self.notificationService = notificationService
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let startOfDay = Calendar.current.startOfDay(for: Date())
            let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay) ?? Date()

            async let events = calendarService.fetchEvents(
                householdId: household.id,
                from: startOfDay,
                to: endOfDay
            )
            async let tasks = taskService.fetchTasks(householdId: household.id)
            async let entries = journalService.fetchEntries(householdId: household.id, limit: 5)
            async let members = medicationService.fetchFamilyMembers(householdId: household.id)
            async let medications = medicationService.fetchMedications(householdId: household.id)
            async let schedules = medicationService.fetchSchedules(householdId: household.id)

            let (eventsValue, taskValue, entryValue, memberValue, medicationValue, scheduleValue) =
                try await (events, tasks, entries, members, medications, schedules)

            todaysEvents = eventsValue
            dueTasks = taskValue
                .filter {
                    guard let due = $0.dueAt else { return false }
                    return due <= Date().addingTimeInterval(60 * 60 * 24 * 2) && $0.status != .done
                }
                .sorted { ($0.dueAt ?? .distantFuture) < ($1.dueAt ?? .distantFuture) }

            recentEntries = entryValue

            let memberLookup = Dictionary(uniqueKeysWithValues: memberValue.map { ($0.id, $0.name) })
            upcomingMedications = medicationValue.compactMap { medication in
                guard let schedule = scheduleValue.first(where: { $0.medicationId == medication.id }) else {
                    return nil
                }
                guard let nextDose = Self.nextDoseDate(from: schedule, now: Date()) else {
                    return nil
                }
                let memberName = memberLookup[medication.familyMemberId] ?? "Family member"
                return UpcomingMedicationItem(
                    id: medication.id,
                    medication: medication,
                    memberName: memberName,
                    nextDoseAt: nextDose
                )
            }
            .sorted(by: { $0.nextDoseAt < $1.nextDoseAt })
            .prefix(6)
            .map { $0 }
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    static func nextDoseDate(from schedule: MedicationSchedule, now: Date) -> Date? {
        if let endDate = schedule.endDate, endDate < now {
            return nil
        }

        switch schedule.frequency {
        case .interval:
            let interval = TimeInterval((schedule.intervalHours ?? 8) * 3600)
            return max(schedule.startDate, now).addingTimeInterval(interval)

        case .daily, .weekly:
            let calendar = Calendar.current
            let dates = schedule.timesOfDay.compactMap { time -> Date? in
                guard let comp = Date.from(timeString: time) else { return nil }
                var candidate = calendar.date(
                    bySettingHour: comp.hour ?? 8,
                    minute: comp.minute ?? 0,
                    second: 0,
                    of: now
                ) ?? now
                if schedule.frequency == .weekly {
                    let targetWeekday = calendar.component(.weekday, from: schedule.startDate)
                    while calendar.component(.weekday, from: candidate) != targetWeekday {
                        candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
                    }
                }
                if candidate < now {
                    candidate = calendar.date(byAdding: schedule.frequency == .daily ? .day : .weekOfYear, value: 1, to: candidate) ?? candidate
                }
                return candidate
            }

            return dates.sorted().first
        }
    }

    func quickAddEvent() async {
        do {
            let draft = CalendarEventDraft(
                title: quickAddTitle,
                startAt: quickAddDate,
                endAt: quickAddDate.addingTimeInterval(60 * 60),
                allDay: false,
                notes: "",
                location: "",
                assignedMemberIDs: []
            )
            _ = try await calendarService.createEvent(
                householdId: household.id,
                createdBy: user.id,
                draft: draft
            )
            quickAddTitle = ""
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func quickAddTask() async {
        do {
            let task = try await taskService.createTask(
                householdId: household.id,
                createdBy: user.id,
                draft: TaskDraft(
                    title: quickAddTitle,
                    notes: "",
                    dueAt: quickAddDate,
                    assigneeMemberId: nil,
                    status: .todo
                )
            )
            try? await notificationService.scheduleTaskReminder(task: task, assigneeName: nil)
            quickAddTitle = ""
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func quickAddMemory() async {
        do {
            _ = try await journalService.createEntry(
                householdId: household.id,
                authorId: user.id,
                note: quickAddNote,
                entryAt: quickAddDate,
                taggedMemberIDs: [],
                images: []
            )
            quickAddNote = ""
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }
}
