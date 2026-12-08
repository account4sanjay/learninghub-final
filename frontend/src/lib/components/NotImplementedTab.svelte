<script>
  import { fly, slide } from 'svelte/transition'
  import Icon from './Icon.svelte'
  import JsonView from './JsonView.svelte'
  import { auth } from '../auth.svelte.js'

  // App-wide, static inventory of every designed endpoint (64, per the Phase 1 design) — cross-checked
  // against each service's own NotImplementedFilter.IMPLEMENTED set / ImplementedByFilter (the actual
  // source of truth each backend enforces), not just whatever API calls happen to fire on the current
  // page. Unlike Shell's per-route "Not Implemented" banner (which only shows what the current page
  // just called and resets on navigation), this stays constant across the whole app until updated.
  //
  // request/response examples below are taken from each endpoint's real Swagger @ExampleObject (or the
  // controller method's actual Map.put/DTO fields when no example annotation exists) — not invented.
  //
  // To keep this in sync: when an endpoint is implemented for every role, flip its `implemented` flag
  // to true and drop its `note` here, and move it in the matching service's NotImplementedFilter too.
  // When every endpoint for a service is done, replace that service's NotImplementedFilter with an
  // ImplementedByFilter (see schedule-service/payment-service/user-service for the pattern).

  const SERVICES = [
    { owner: 'Victoria Achom', service: 'schedule-service', endpoints: [
      { method: 'GET', path: '/api/schedule/month', implemented: true, status: 200, pathExample: '/api/schedule/month?year=2026&month=9', reqBody: null, resBody: { month: 'September 2026', year: 2026, monthNumber: 9, firstDow: 2, days: 30, today: 27, classes: [{ day: 1, subject: 'AP Physics 2', color: 'purple', start: '9:00 AM', end: '10:00 AM', gradeLevel: 'Junior' }] } },
      { method: 'GET', path: '/api/schedule/sessions', implemented: true, status: 200, pathExample: '/api/schedule/sessions', reqBody: null, resBody: [{ courseId: 'ap-chemistry', termId: 'q1-2026', days: ['Mon', 'Wed', 'Fri'], startTime: '08:00', endTime: '09:00', start: '8:00 AM', end: '9:00 AM', startDate: '2026-08-24', endDate: '2026-10-23' }] },
      { method: 'PUT', path: '/api/schedule/sessions/by-course/{courseId}', implemented: true, status: 200, pathExample: '/api/schedule/sessions/by-course/ap-chemistry', reqBody: { courseId: 'ap-chemistry', termId: 'q1-2026', days: ['Mon', 'Wed', 'Fri'], startTime: '08:00', endTime: '09:00', startDate: '2026-08-24', endDate: '2026-10-23' }, resBody: { courseId: 'ap-chemistry', termId: 'q1-2026', days: ['Mon', 'Wed', 'Fri'], startTime: '08:00', endTime: '09:00', start: '8:00 AM', end: '9:00 AM', startDate: '2026-08-24', endDate: '2026-10-23' } },
      { method: 'DELETE', path: '/api/schedule/sessions/by-course/{courseId}', implemented: true, status: 204, pathExample: '/api/schedule/sessions/by-course/ap-chemistry', reqBody: null, resBody: null },
      { method: 'GET', path: '/api/schedule/term', implemented: true, status: 200, pathExample: '/api/schedule/term?termId=q1-2026', reqBody: null, resBody: { term: { start: 'Aug 24, 2026', end: 'Oct 23, 2026', name: 'Q1 · Fall 2026' }, months: ['August', 'September', 'October'], bars: [{ subject: 'AP Chemistry', color: 'red', label: 'Aug 24 - Oct 23, 2026', startPct: 0, endPct: 100 }] } },
      { method: 'GET', path: '/api/schedule/terms', implemented: true, status: 200, pathExample: '/api/schedule/terms', reqBody: null, resBody: [{ id: 'q1-2026', name: 'Q1 · Fall 2026', start: '2026-08-24', end: '2026-10-23', current: true, maxCredits: 30, quarter: 1, academicYear: '2026 - 2027' }, { id: 'q2-2026', name: 'Q2 · Winter 2026', start: '2026-10-26', end: '2027-01-15', current: false, maxCredits: 30, quarter: 2, academicYear: '2026 - 2027' }] },
      { method: 'GET', path: '/api/schedule/today', implemented: true, status: 200, pathExample: '/api/schedule/today?date=2026-09-30', reqBody: null, resBody: [{ start: '8:00 AM', end: '9:00 AM', subject: 'AP Chemistry', detail: 'Junior', gradeLevel: 'Junior', color: 'red', teacher: 'Dr Priya Patel', teacherUsername: 'ppatel', courseId: 'ap-chemistry' }] },
      { method: 'GET', path: '/api/schedule/week', implemented: true, status: 200, pathExample: '/api/schedule/week?date=2026-09-30', reqBody: null, resBody: { term: { start: 'Aug 24, 2026', end: 'Oct 23, 2026', name: 'Q1 · Fall 2026' }, weekLabel: 'Sep 21 - 27, 2026', days: [{ name: 'Mon', date: 'Sep 21' }, { name: 'Tue', date: 'Sep 22' }, { name: 'Sun', date: 'Sep 27' }], hours: ['7:00 AM', '8:00 AM', '9:00 AM'], blocks: [{ subject: 'AP Chemistry', gradeLevel: 'Junior', color: 'red', teacher: 'Dr Priya Patel', teacherUsername: 'ppatel', days: ['Mon', 'Wed', 'Fri'], start: '8:00 AM', end: '9:00 AM' }], miniCalendar: { month: 'September 2026', selected: 27, highlight: 27, dotDays: [1, 2, 3] }, upcoming: [{ subject: 'AP Chemistry', when: 'Mon, Sep 28', time: '8:00 - 9:00 AM', gradeLevel: 'Junior', teacher: 'Dr Priya Patel', teacherUsername: 'ppatel', courseId: 'ap-chemistry', color: 'red' }] } },
    ] },
    { owner: 'Victoria Achom', service: 'payment-service', endpoints: [
      { method: 'GET', path: '/api/payments/billing', implemented: true, status: 200, pathExample: '/api/payments/billing', reqBody: null, resBody: { name: 'John Smith', email: 'john.smith@gmail.com', address: '1234 Oak Ave, Sunnyvale, CA 94086' } },
      { method: 'GET', path: '/api/payments/history', implemented: true, status: 200, pathExample: '/api/payments/history', reqBody: null, resBody: [{ id: 93, date: 'Aug 20, 2026', description: 'Q1 · Fall 2026 Tuition', termId: 'q1-2026', amount: '$1,600.00', status: 'Paid' }] },
      { method: 'GET', path: '/api/payments/invoices/{id}/details', implemented: true, status: 200, pathExample: '/api/payments/invoices/10/details', reqBody: null, resBody: { id: 10, description: 'Q2 · Winter 2026 Tuition', termId: 'q2-2026', term: 'Q2 · Winter 2026', amount: '$1,600.00', amountValue: 1600.0, dueDate: 'Oct 26, 2026', issuedOn: 'Sep 26, 2026', status: 'Upcoming', daysUntilDue: 30, paidOn: null, method: null, receiptNumber: null, canPay: true, breakdown: [{ courseId: 'ap-precalc', subject: 'AP Pre Calculus', gradeLevel: null, credits: null, amount: '$320.00' }, { courseId: 'ap-chemistry', subject: 'AP Chemistry', gradeLevel: null, credits: null, amount: '$320.00' }], breakdownTotal: '$1,600.00', timeline: [{ label: 'Invoice issued', date: 'Sep 26, 2026', done: true }, { label: 'Due', date: 'Oct 26, 2026', done: false }, { label: 'Paid', date: null, done: false }] } },
      { method: 'GET', path: '/api/payments/methods', implemented: true, status: 200, pathExample: '/api/payments/methods', reqBody: null, resBody: [{ id: 1, brand: 'Visa', last4: '4242', expires: '08/2028', isDefault: true }, { id: 2, brand: 'Mastercard', last4: '5678', expires: '03/2027', isDefault: false }] },
      { method: 'POST', path: '/api/payments/pay', implemented: true, status: 200, pathExample: '/api/payments/pay', reqBody: { id: 94 }, resBody: { id: 94, description: 'Q2 · Winter 2026 Tuition', termId: 'q2-2026', amount: '$1,600.00', date: 'Sep 27, 2026', status: 'Paid', methodId: 1 } },
      { method: 'GET', path: '/api/payments/summary', implemented: true, status: 200, pathExample: '/api/payments/summary', reqBody: null, resBody: { stats: [{ label: 'Total Paid', value: '$1,600.00', sub: '1 payment', color: 'blue', icon: 'paid' }, { label: 'Upcoming Payment', value: '$1,600.00', sub: 'Due Oct 26, 2026', color: 'purple', icon: 'upcoming' }, { label: 'Pending', value: '$0.00', sub: 'No pending payments', color: 'amber', icon: 'pending' }, { label: 'Amount Due', value: '$0.00', sub: 'All up to date', color: 'green', icon: 'due' }] } },
      { method: 'GET', path: '/api/payments/upcoming', implemented: true, status: 200, pathExample: '/api/payments/upcoming', reqBody: null, resBody: [{ id: 94, dueDate: 'Oct 26, 2026', description: 'Q2 · Winter 2026 Tuition', termId: 'q2-2026', amount: '$1,600.00', status: 'Upcoming', action: 'Pay Now' }, { id: 95, dueDate: 'Jan 19, 2027', description: 'Q3 · Winter 2027 Tuition', termId: 'q3-2027', amount: '$1,600.00', status: 'Scheduled', action: 'View Details' }] },
    ] },
    { owner: 'David Coulter', service: 'user-service', endpoints: [
      { method: 'GET', path: '/api/users/admin/users', implemented: true, status: 200, pathExample: '/api/users/admin/users', reqBody: null, resBody: [{ id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: true, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: false }], note: 'admin only' },
      { method: 'POST', path: '/api/users/admin/users', implemented: true, status: 201, pathExample: '/api/users/admin/users', reqBody: { username: 'tnguyen', firstName: 'Taylor', lastName: 'Nguyen', email: 'tnguyen@learninghub.local', password: 'student123', role: 'student', enabled: true, title: 'Ms', gender: 'female', gradeLevel: 'junior' }, resBody: { id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: true, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: false }, note: 'admin only' },
      { method: 'PUT', path: '/api/users/admin/users/{id}', implemented: true, status: 200, pathExample: '/api/users/admin/users/b20b44e9-f986-4e1d-83e4-de90a0e21c8f', reqBody: { firstName: 'John', lastName: 'Anderson', email: 'janderson@learninghub.local', password: 'teacher123', role: 'teacher', enabled: true, title: 'Dr', gender: 'female', gradeLevel: '' }, resBody: { id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: true, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: false }, note: 'admin only' },
      { method: 'DELETE', path: '/api/users/admin/users/{id}', implemented: true, status: 204, pathExample: '/api/users/admin/users/b20b44e9-f986-4e1d-83e4-de90a0e21c8f', reqBody: null, resBody: null, note: 'admin only' },
      { method: 'POST', path: '/api/users/admin/users/{id}/activate', implemented: true, status: 200, pathExample: '/api/users/admin/users/b20b44e9-f986-4e1d-83e4-de90a0e21c8f/activate', reqBody: null, resBody: { id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: true, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: false }, note: 'admin only' },
      { method: 'POST', path: '/api/users/admin/users/{id}/avatar', implemented: true, status: 200, pathExample: '/api/users/admin/users/b20b44e9-f986-4e1d-83e4-de90a0e21c8f/avatar', reqBody: 'multipart/form-data: file=<image> (image/*, up to 2 MB)', resBody: { id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: true, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: true }, note: 'admin only' },
      { method: 'POST', path: '/api/users/admin/users/{id}/suspend', implemented: true, status: 200, pathExample: '/api/users/admin/users/b20b44e9-f986-4e1d-83e4-de90a0e21c8f/suspend', reqBody: null, resBody: { id: 'b20b44e9-f986-4e1d-83e4-de90a0e21c8f', username: 'aclark', firstName: 'Aiden', lastName: 'Clark', email: 'aclark@learninghub.local', enabled: false, role: 'student', createdTimestamp: 1790446226406, title: null, gender: 'male', gradeLevel: 'sophomore', grade: 'Sophomore', displayName: 'Aiden Clark', avatarUrl: '/api/users/avatar/aclark', hasAvatar: false }, note: 'admin only' },
      { method: 'GET', path: '/api/users/avatar/{username}', implemented: true, status: 200, pathExample: '/api/users/avatar/student1', reqBody: null, resBody: 'binary image bytes (image/png, image/jpeg or image/svg+xml) — not JSON; no token required, served directly to <img> tags' },
      { method: 'GET', path: '/api/users/directory', implemented: true, status: 200, pathExample: '/api/users/directory', reqBody: null, resBody: [{ username: 'admin1', displayName: 'Alice Admin', role: 'admin', email: 'admin1@learninghub.local', avatarUrl: '/api/users/avatar/admin1', title: null, firstName: 'Alice', lastName: 'Admin' }, { username: 'gadams', displayName: 'Grace Adams', role: 'student', email: 'gadams@learninghub.local', avatarUrl: '/api/users/avatar/gadams', title: null, firstName: 'Grace', lastName: 'Adams' }] },
      { method: 'GET', path: '/api/users/me', implemented: true, status: 200, pathExample: '/api/users/me', reqBody: null, resBody: { firstName: 'Sam', lastName: 'Student', email: 'student1@learninghub.local', username: 'student1', roles: ['student'] } },
      { method: 'GET', path: '/api/users/profile', implemented: true, status: 200, pathExample: '/api/users/profile', reqBody: null, resBody: { id: 1, username: 'student1', name: 'Sam Student', title: null, firstName: 'Sam', lastName: 'Student', gender: 'male', avatarUrl: '/api/users/avatar/student1', grade: 'Junior', role: 'Student', email: 'student1@learninghub.local', phone: '(408) 555-0123', location: 'Sunnyvale, CA', bio: 'I enjoy math and computer science.', stats: [{ label: 'Enrolled Classes', value: '5', sub: '2026 - 2027 year', color: 'blue', icon: 'classes' }], personal: { fullName: 'Sam Student', dateOfBirth: 'Mar 15, 2010', grade: '11', school: 'Fremont High School', email: 'student1@learninghub.local', phone: '(408) 555-0123', address: 'Sunnyvale, CA' }, academic: { currentGrade: 'Junior', academicYear: '2026 - 2027', school: 'Fremont High School', classes: [{ name: 'AP Pre Calculus', color: 'blue' }] }, guardian: { name: 'Sarah Smith', relation: 'Parent/Guardian', email: 'sarah.smith@gmail.com', phone: '(408) 555-0124' }, preferences: { timezone: 'Pacific Time (PT)', notifications: 'Email & Push' } } },
      { method: 'PUT', path: '/api/users/profile', implemented: true, status: 200, pathExample: '/api/users/profile', reqBody: { firstName: 'Sam', lastName: 'Student', phone: '(408) 555-0123', location: 'Sunnyvale, CA', bio: 'I enjoy math and computer science.', preferences: { timezone: 'Pacific Time (PT)', notifications: 'Email only' } }, resBody: { id: 1, username: 'student1', name: 'Sam Student', title: null, firstName: 'Sam', lastName: 'Student', gender: 'male', avatarUrl: '/api/users/avatar/student1', grade: 'Junior', role: 'Student', email: 'student1@learninghub.local', phone: '(408) 555-0123', location: 'Sunnyvale, CA', bio: 'I enjoy math and computer science.', stats: [{ label: 'Enrolled Classes', value: '5', sub: '2026 - 2027 year', color: 'blue', icon: 'classes' }], personal: { fullName: 'Sam Student', dateOfBirth: 'Mar 15, 2010', grade: '11', school: 'Fremont High School', email: 'student1@learninghub.local', phone: '(408) 555-0123', address: 'Sunnyvale, CA' }, academic: { currentGrade: 'Junior', academicYear: '2026 - 2027', school: 'Fremont High School', classes: [{ name: 'AP Pre Calculus', color: 'blue' }] }, guardian: { name: 'Sarah Smith', relation: 'Parent/Guardian', email: 'sarah.smith@gmail.com', phone: '(408) 555-0124' }, preferences: { timezone: 'Pacific Time (PT)', notifications: 'Email only' } } },
      { method: 'PUT', path: '/api/users/profile/avatar', implemented: true, status: 200, pathExample: '/api/users/profile/avatar', reqBody: 'multipart/form-data: file=<image> (image/*, up to 2 MB)', resBody: { avatarUrl: '/api/users/avatar/student1', contentType: 'image/png', size: 1032 } },
      { method: 'GET', path: '/api/users/teachers', implemented: true, status: 200, pathExample: '/api/users/teachers', reqBody: null, resBody: [{ username: 'janderson', title: 'Dr', firstName: 'John', lastName: 'Anderson', displayName: 'Dr John Anderson', email: 'janderson@learninghub.local', gender: 'male', avatarUrl: '/api/users/avatar/janderson' }] },
    ] },
    { owner: 'Renae Nicole Weiss', service: 'enrollment-service', endpoints: [
      { method: 'GET', path: '/api/enrollment/classes', implemented: true, status: 200, pathExample: '/api/enrollment/classes', reqBody: null, resBody: { term: { start: 'Aug 24, 2026', end: 'Oct 23, 2026', name: 'Q1 · Fall 2026' }, available: [{ id: 'ap-biology', name: 'AP Biology', gradeLevel: 'Sophomore', teacher: 'Mr Tom Teacher', teacherUsername: 'teacher1', color: 'teal', days: ['Mon', 'Wed', 'Fri'], start: '1:00 PM', end: '2:00 PM', credits: 4, dates: 'Aug 24 - Oct 23', status: 'available' }], filters: { subjects: [{ color: 'teal', name: 'AP Biology' }, { color: 'blue', name: 'AP Calc AB' }], days: ['Mon', 'Tue', 'Wed'], teachers: ['Mr Tom Teacher', 'Dr John Anderson', 'Dr Priya Patel'], gradeLevels: ['Freshman', 'Sophomore', 'Junior'] } } },
      { method: 'GET', path: '/api/enrollment/courses', implemented: true, status: 200, pathExample: '/api/enrollment/courses', reqBody: null, resBody: [{ id: 'ap-biology', termId: 'q1-2026', name: 'AP Biology', gradeLevel: 'sophomore', gradeLevelName: 'Sophomore', teacherUsername: 'teacher1', teacher: 'Mr Tom Teacher', credits: 4, color: 'teal' }, { id: 'ap-calc-ab', termId: 'q1-2026', name: 'AP Calc AB', gradeLevel: 'senior', gradeLevelName: 'Senior', teacherUsername: 'janderson', teacher: 'Dr John Anderson', credits: 4, color: 'blue' }] },
      { method: 'DELETE', path: '/api/enrollment/drop/{courseId}', implemented: true, status: 200, pathExample: '/api/enrollment/drop/ap-statistics', reqBody: null, resBody: { status: 'dropped', classId: 'ap-statistics' } },
      { method: 'POST', path: '/api/enrollment/enroll/{courseId}', implemented: true, status: 200, pathExample: '/api/enrollment/enroll/ap-statistics', reqBody: null, resBody: { status: 'enrolled', classId: 'ap-statistics' } },
      { method: 'GET', path: '/api/enrollment/grade-levels', implemented: true, status: 200, pathExample: '/api/enrollment/grade-levels', reqBody: null, resBody: [{ id: 'freshman', name: 'Freshman', gradeNumber: 9, sortOrder: 1 }, { id: 'sophomore', name: 'Sophomore', gradeNumber: 10, sortOrder: 2 }] },
      { method: 'GET', path: '/api/enrollment/my-classes', implemented: true, status: 200, pathExample: '/api/enrollment/my-classes', reqBody: null, resBody: { term: { start: 'Aug 24, 2026', end: 'Oct 23, 2026', name: 'Q1 · Fall 2026' }, role: 'student', totalCredits: '18 / 30', classes: [{ id: 'ap-precalc', name: 'AP Pre Calculus', gradeLevel: 'Junior', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', days: ['Mon', 'Tue', 'Wed'], credits: 4, time: '10:00 AM - 11:00 AM', duration: '1 hr', startDate: 'Aug 24, 2026', endDate: 'Oct 23, 2026', status: 'Enrolled' }] }, note: 'role-aware — teacher/admin get a differently-shaped classes[]' },
      { method: 'GET', path: '/api/enrollment/roster', implemented: true, status: 200, pathExample: '/api/enrollment/roster', reqBody: null, resBody: [{ id: 'ap-cs', name: 'AP Computer Science', gradeLevel: 'freshman', gradeLevelName: 'Freshman', teacher: 'Mr David Lee', teacherUsername: 'dlee', days: ['Mon', 'Wed', 'Fri'], time: '1:00 PM - 2:00 PM', studentCount: 4, students: [{ username: 'ajohnson', enrolledAt: '2026-08-24T09:00:00' }, { username: 'lbrown', enrolledAt: '2026-08-24T09:00:00' }] }], note: 'teacher/admin only' },
      { method: 'GET', path: '/api/enrollment/state', implemented: true, status: 200, pathExample: '/api/enrollment/state', reqBody: null, resBody: { enrolled: ['ap-precalc', 'ap-chemistry', 'ap-english-lit', 'ap-physics-2', 'ap-statistics'] } },
      { method: 'GET', path: '/api/enrollment/subjects', implemented: true, status: 200, pathExample: '/api/enrollment/subjects', reqBody: null, resBody: [{ id: 'ap-biology', name: 'AP Biology', gradeLevel: 'sophomore', gradeLevelName: 'Sophomore', teacher: 'Mr Tom Teacher', teacherUsername: 'teacher1', termId: 'q1-2026', termName: 'Q1 · Fall 2026', days: ['Mon', 'Wed', 'Fri'], startTime: '13:00', endTime: '14:00', time: '1:00 PM - 2:00 PM', credits: 4, studentCount: 4, color: 'teal', startDate: 'Aug 24, 2026', endDate: 'Oct 23, 2026' }], note: 'admin only' },
      { method: 'POST', path: '/api/enrollment/subjects', implemented: true, status: 201, pathExample: '/api/enrollment/subjects', reqBody: { name: 'AP Pre Calculus', gradeLevel: 'junior', teacherUsername: 'janderson', termId: 'q1-2026', credits: 4, color: 'blue' }, resBody: { id: 'ap-precalc', name: 'AP Pre Calculus', gradeLevel: 'junior', gradeLevelName: 'Junior', teacher: 'Dr John Anderson', teacherUsername: 'janderson', termId: 'q1-2026', termName: 'Q1 · Fall 2026', days: ['Mon', 'Tue', 'Wed'], startTime: '10:00', endTime: '11:00', time: '10:00 AM - 11:00 AM', credits: 4, studentCount: 5, color: 'blue', startDate: 'Aug 24, 2026', endDate: 'Oct 23, 2026' }, note: 'admin only' },
      { method: 'PUT', path: '/api/enrollment/subjects/{id}', implemented: true, status: 200, pathExample: '/api/enrollment/subjects/ap-precalc', reqBody: { name: 'AP Pre Calculus', gradeLevel: 'junior', teacherUsername: 'janderson', termId: 'q1-2026', credits: 4, color: 'blue' }, resBody: { id: 'ap-precalc', name: 'AP Pre Calculus', gradeLevel: 'junior', gradeLevelName: 'Junior', teacher: 'Dr John Anderson', teacherUsername: 'janderson', termId: 'q1-2026', termName: 'Q1 · Fall 2026', days: ['Mon', 'Tue', 'Wed'], startTime: '10:00', endTime: '11:00', time: '10:00 AM - 11:00 AM', credits: 4, studentCount: 5, color: 'blue', startDate: 'Aug 24, 2026', endDate: 'Oct 23, 2026' }, note: 'admin only' },
      { method: 'DELETE', path: '/api/enrollment/subjects/{id}', implemented: true, status: 204, pathExample: '/api/enrollment/subjects/ap-precalc', reqBody: null, resBody: null, note: 'admin only' },
    ] },
    { owner: 'Sanjay Chaudhuri', service: 'dashboard-service', endpoints: [
      { method: 'GET', path: '/api/dashboard/analytics', implemented: true, status: 200, pathExample: '/api/dashboard/analytics', reqBody: null, resBody: { greetingName: 'Sam', date: 'Sun, Sep 27, 2026', role: 'student', stats: [{ label: 'Enrolled Classes', value: '5', icon: 'classes', color: 'blue' }, { label: 'Overall Progress', value: '12%', icon: 'progress', color: 'green' }, { label: 'Pending Assignments', value: '6', icon: 'assignments', color: 'purple' }, { label: 'Classes Completed', value: '71 / 130', icon: 'completed', color: 'amber' }], learningProgress: { overall: 12, subjects: [{ name: 'AP Chemistry', percent: 0, color: 'red' }] }, performance: [{ subject: 'AP Pre Calculus', percent: 84, color: 'blue' }], sources: { 'enrollment-service': 'live', 'learning-service': 'live', 'assessment-service': 'live' } }, note: 'role-aware — teacher/admin get a differently-shaped stats[]' },
      { method: 'GET', path: '/api/dashboard/today', implemented: true, status: 200, pathExample: '/api/dashboard/today', reqBody: null, resBody: [{ start: '8:00 AM', end: '9:00 AM', subject: 'AP Chemistry', detail: 'Junior', gradeLevel: 'Junior', color: 'red', teacher: 'Dr Priya Patel', teacherUsername: 'ppatel', courseId: 'ap-chemistry' }] },
    ] },
    { owner: 'Sai Sudha Piratla', service: 'assessment-service', endpoints: [
      { method: 'GET', path: '/api/assessment/list', implemented: true, status: 200, pathExample: '/api/assessment/list', reqBody: null, resBody: [{ id: 'lab-safety', title: 'Lab Safety Quiz', subtitle: 'Safety Fundamentals', courseId: 'ap-chemistry', subject: 'AP Chemistry', type: 'Quiz', gradeLevel: 'Junior', due: 'Aug 26, 2026', dueTime: '11:59 PM', status: 'Completed', score: '76%', action: 'Review', color: 'red', dueAt: '2026-08-26T23:59:00', timeLimitMinutes: 20, secondsLeft: null }] },
      { method: 'GET', path: '/api/assessment/performance', implemented: true, status: 200, pathExample: '/api/assessment/performance', reqBody: null, resBody: [{ subject: 'AP Pre Calculus', percent: 84, color: 'blue' }, { subject: 'AP Physics 2', percent: 92, color: 'purple' }] },
      { method: 'GET', path: '/api/assessment/submissions', implemented: true, status: 200, pathExample: '/api/assessment/submissions', reqBody: null, resBody: [{ attemptId: 6, assessmentId: 'unit-3-quiz-junior', title: 'Unit 3 Quiz', courseId: 'ap-precalc', subject: 'AP Pre Calculus', type: 'Quiz', gradeLevel: 'Junior', student: 'student1', status: 'Completed', completedOn: 'Sep 26, 2026 at 11:00 PM', score: '67%', percent: 67, correct: 2, incorrect: 1, skipped: 0, total: 3, secondsTaken: 300, autoSubmitted: false, points: 3, pointsAwarded: null, files: 0 }], note: 'teacher/admin only' },
      { method: 'GET', path: '/api/assessment/submissions/{attemptId}', implemented: true, status: 200, pathExample: '/api/assessment/submissions/6', reqBody: null, resBody: { attemptId: 6, student: 'student1', id: 'unit-3-quiz-junior', title: 'Unit 3 Quiz', subtitle: 'Linear Functions (Junior) · AP Pre Calculus', completedOn: 'Sep 26, 2026 at 11:00 PM', questions: 3, minutes: 5, results: { correct: 2, total: 3, percent: 67, incorrect: 1, skipped: 0, timeTaken: '5:00', pointsEarned: '2 / 3', score: '67%', status: 'Completed', autoSubmitted: false }, questionTopics: [{ n: 1, topic: 'Linear equations', result: 'correct' }, { n: 2, topic: 'Slope', result: 'correct' }], reviewQuestions: [{ id: 62, number: 1, total: 3, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], topic: 'Linear equations', correct: 'A', explanation: 'Slope-intercept form is y = mx + b.', chosen: 'A', result: 'Correct', pointsLabel: 'Points: 1 / 1' }], relatedLearning: [], submission: null }, note: 'teacher/admin only' },
      { method: 'POST', path: '/api/assessment/submissions/{attemptId}/grade', implemented: true, status: 200, pathExample: '/api/assessment/submissions/92/grade', reqBody: { points: 88, feedback: 'Clear analysis; label the axes on graph 2.' }, resBody: { attemptId: 92, student: 'student1', status: 'Graded', pointsAwarded: 88, points: 100, percent: 88, feedback: 'Clear analysis; label the axes on graph 2.', gradedBy: 'ppatel', gradedAt: 'Sep 28, 2026 at 9:05 AM' }, note: 'teacher only' },
      { method: 'GET', path: '/api/assessment/summary', implemented: true, status: 200, pathExample: '/api/assessment/summary', reqBody: null, resBody: { term: { start: 'Aug 24, 2026', name: 'Q1 · Fall 2026', end: 'Oct 23, 2026' }, stats: [{ label: 'Total Assessments', value: '10', sub: 'This term', color: 'blue', icon: 'total' }, { label: 'Average Score', value: '84%', sub: 'Across 4 results', color: 'green', icon: 'score' }, { label: 'High Score', value: '1', sub: 'Scored 90%+', color: 'purple', icon: 'trophy' }, { label: 'Upcoming This Week', value: '1', sub: '1 due today · 3 due this week', color: 'red', icon: 'target' }], recentResults: [{ title: 'Unit 2 Quiz', subject: 'AP Pre Calculus', score: '80%', date: 'Sep 15, 2026', color: 'blue' }], role: 'student' } },
      { method: 'POST', path: '/api/assessment/teacher/assessments', implemented: true, status: 201, pathExample: '/api/assessment/teacher/assessments', reqBody: { title: 'Unit 3 Quiz', subtitle: 'Linear Functions', courseId: 'ap-precalc', type: 'Quiz', dueAt: '2026-10-05T23:59:00', points: 100, attemptsAllowed: 1, timeLimitMinutes: 30, instructionsIntro: 'Answer every question; one attempt.', instructionsSteps: ['Read each question carefully.', 'Pick the best answer.'], questions: [{ text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], correct: 'A', points: 1, topic: 'Linear equations', section: 'Multiple Choice', explanation: 'Slope-intercept form is y = mx + b.' }] }, resBody: { id: 'unit-3-quiz-junior', title: 'Unit 3 Quiz', subtitle: 'Linear Functions', courseId: 'ap-precalc', subject: 'AP Pre Calculus', gradeLevel: 'Junior', type: 'Quiz', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', dueAt: '2026-10-05T23:59:00', points: 100, attemptsAllowed: 1, timeLimitMinutes: 20, instructionsIntro: 'Answer every question. One attempt.', instructionsSteps: ['Read each question carefully.', 'Pick the best answer.'], questions: [{ id: 62, number: 1, total: 1, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], topic: 'Linear equations', correct: 'A', explanation: 'Slope-intercept form is y = mx + b.' }], submissions: 0 }, note: 'teacher only' },
      { method: 'GET', path: '/api/assessment/teacher/assessments/{id}', implemented: true, status: 200, pathExample: '/api/assessment/teacher/assessments/unit-3-quiz-junior', reqBody: null, resBody: { id: 'unit-3-quiz-junior', title: 'Unit 3 Quiz', subtitle: 'Linear Functions', courseId: 'ap-precalc', subject: 'AP Pre Calculus', gradeLevel: 'Junior', type: 'Quiz', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', dueAt: '2026-10-05T23:59:00', points: 100, attemptsAllowed: 1, timeLimitMinutes: 20, instructionsIntro: 'Answer every question. One attempt.', instructionsSteps: ['Read each question carefully.', 'Pick the best answer.'], questions: [{ id: 62, number: 1, total: 2, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], topic: 'Linear equations', correct: 'A', explanation: 'Slope-intercept form is y = mx + b.' }], submissions: 0 }, note: 'teacher/admin only' },
      { method: 'PUT', path: '/api/assessment/teacher/assessments/{id}', implemented: true, status: 200, pathExample: '/api/assessment/teacher/assessments/unit-3-quiz-junior', reqBody: { title: 'Unit 3 Quiz', subtitle: 'Linear Functions', courseId: 'ap-precalc', type: 'Quiz', dueAt: '2026-10-05T23:59:00', points: 100, attemptsAllowed: 1, timeLimitMinutes: 30, instructionsIntro: 'Answer every question; one attempt.', instructionsSteps: ['Read each question carefully.', 'Pick the best answer.'], questions: [{ text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], correct: 'A', points: 1, topic: 'Linear equations', section: 'Multiple Choice', explanation: 'Slope-intercept form is y = mx + b.' }] }, resBody: { id: 'unit-3-quiz-junior', title: 'Unit 3 Quiz', subtitle: 'Linear Functions', courseId: 'ap-precalc', subject: 'AP Pre Calculus', gradeLevel: 'Junior', type: 'Quiz', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', dueAt: '2026-10-05T23:59:00', points: 100, attemptsAllowed: 1, timeLimitMinutes: 20, instructionsIntro: 'Answer every question. One attempt.', instructionsSteps: ['Read each question carefully.', 'Pick the best answer.'], questions: [{ id: 62, number: 1, total: 1, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Which equation has slope 2 and y-intercept 1?', options: [{ key: 'A', text: 'y = 2x + 1' }, { key: 'B', text: 'y = x + 2' }], topic: 'Linear equations', correct: 'A', explanation: 'Slope-intercept form is y = mx + b.' }], submissions: 0 }, note: 'teacher only' },
      { method: 'DELETE', path: '/api/assessment/teacher/assessments/{id}', implemented: true, status: 204, pathExample: '/api/assessment/teacher/assessments/unit-3-quiz-junior', reqBody: null, resBody: null, note: 'teacher only' },
      { method: 'GET', path: '/api/assessment/{id}', implemented: true, status: 200, pathExample: '/api/assessment/lab-report', reqBody: null, resBody: { id: 'lab-report', title: 'Lab Report: Chemical Reactions', courseId: 'ap-chemistry', subject: 'AP Chemistry', type: 'Assignment', gradeLevel: 'Junior', teacher: 'Dr Priya Patel', due: 'Oct 2, 2026 at 11:59 PM', instructions: { intro: 'In this lab report, you will investigate different chemical reactions and analyze the results.', steps: ['Read the lab manual and safety guidelines.', 'Conduct the three experiments as described.'] }, files: [{ icon: 'pdf', meta: 'PDF · 2.4 MB', name: 'Lab Manual - Chemical Reactions.pdf', action: 'Download' }], questionsPreview: [], status: { status: 'Upcoming', action: 'Submit', dueDate: 'Oct 2, 2026 11:59 PM', timeRemaining: '5 days 19 hours', secondsToDue: 501540, closed: false, points: '100', attempts: '0 of 1 used', attemptsUsed: 0, attemptsAllowed: 1, timeLimitMinutes: null, timeLimit: 'Until the due date', canStart: false, canRetake: false }, attempt: null, classInfo: { teacher: 'Dr Priya Patel', gradeLevel: 'Junior', subject: 'AP Chemistry' }, rubric: [{ label: 'Lab Procedure & Observations', percent: 30 }], submission: { open: true, note: 'You can submit until Oct 2, 2026 11:59 PM', submitted: false, status: null, submittedAt: null, text: null, files: [], points: 100, pointsAwarded: null, percent: null, feedback: null, gradedBy: null, gradedAt: null, autoSubmitted: false, correct: null, total: 0 } } },
      { method: 'PUT', path: '/api/assessment/{id}/answers', implemented: true, status: 200, pathExample: '/api/assessment/unit2-quiz/answers', reqBody: { answers: { '1': 'B', '2': 'A' } }, resBody: { attemptId: 91, saved: 2, secondsLeft: 1523 }, note: 'student only' },
      { method: 'POST', path: '/api/assessment/{id}/assignment', implemented: true, status: 201, pathExample: '/api/assessment/lab-report/assignment', reqBody: { text: 'Observations and analysis for the three reactions are in the attached report.', files: [{ name: 'lab-report-student1.pdf', size: 245760, type: 'application/pdf' }] }, resBody: { attemptId: 92, status: 'Submitted', submittedAt: 'Sep 27, 2026 at 10:20 AM', files: 1, resubmitted: false }, note: 'student only' },
      { method: 'GET', path: '/api/assessment/{id}/questions', implemented: true, status: 200, pathExample: '/api/assessment/unit2-quiz/questions', reqBody: null, resBody: { id: 'unit2-quiz', title: 'Unit 2 Quiz', type: 'Quiz', subtitle: 'Functions and Graphs · AP Pre Calculus (Junior)', timeLimitMinutes: 30, timeRemaining: '24:37', attempt: { attemptId: 91, status: 'InProgress', startedAt: 'Sep 27, 2026 at 10:15 AM', deadlineAt: '2026-09-27T10:45:00', secondsLeft: 1477, answers: { '1': 'B' } }, totalQuestions: 20, questions: [{ id: 1, number: 1, total: 20, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Question 1: which statement about simplify an expression is correct?', options: [{ key: 'A', text: 'Simplify an Expression: option A' }, { key: 'B', text: 'Simplify an Expression: option B' }], topic: 'Simplify an Expression' }], question: { id: 1, number: 1, total: 20, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Question 1: which statement about simplify an expression is correct?', options: [{ key: 'A', text: 'Simplify an Expression: option A' }, { key: 'B', text: 'Simplify an Expression: option B' }], topic: 'Simplify an Expression' }, topics: ['Simplify an Expression', 'Equations'] } },
      { method: 'GET', path: '/api/assessment/{id}/review', implemented: true, status: 200, pathExample: '/api/assessment/unit2-quiz/review', reqBody: null, resBody: { id: 'unit2-quiz', title: 'Unit 2 Quiz', subtitle: 'Functions and Graphs (Junior) · AP Pre Calculus', completedOn: 'Sep 15, 2026 at 7:42 PM', questions: 20, minutes: 25, results: { correct: 16, total: 20, percent: 80, incorrect: 3, skipped: 1, timeTaken: '24:30', pointsEarned: '16 / 20', score: '80%', status: 'Completed', autoSubmitted: false }, questionTopics: [{ n: 1, topic: 'Simplify an Expression', result: 'correct' }], reviewQuestions: [{ id: 1, number: 1, total: 20, section: 'Multiple Choice', points: 1, kind: 'choice', text: 'Question 1: which statement about simplify an expression is correct?', options: [{ key: 'A', text: 'Simplify an Expression: option A' }, { key: 'B', text: 'Simplify an Expression: option B' }], topic: 'Simplify an Expression', correct: 'A', explanation: 'Option A is the correct statement about simplify an expression.', chosen: 'A', result: 'Correct', pointsLabel: 'Points: 1 / 1' }], relatedLearning: [{ icon: 'video', kind: 'Video', meta: '12 min', title: 'Vertex Form of Quadratics' }], submission: null }, note: 'student only' },
      { method: 'POST', path: '/api/assessment/{id}/start', implemented: true, status: 200, pathExample: '/api/assessment/unit2-quiz/start', reqBody: null, resBody: { attemptId: 91, status: 'InProgress', startedAt: 'Sep 27, 2026 at 10:15 AM', deadlineAt: '2026-09-27T10:45:00', secondsLeft: 1800, answers: {}, resumed: false, timeLimitMinutes: 30 }, note: 'student only' },
      { method: 'POST', path: '/api/assessment/{id}/submit', implemented: true, status: 201, pathExample: '/api/assessment/unit2-quiz/submit', reqBody: { answers: { '1': 'B', '2': 'A', '3': 'D' }, secondsTaken: 1470 }, resBody: { attemptId: 5, correct: 16, incorrect: 3, skipped: 1, total: 20, percent: 80, status: 'Completed', secondsTaken: 1470, autoSubmitted: false }, note: 'student only' },
    ] },
    { owner: 'Jay Bruhn Schraml', service: 'learning-service', endpoints: [
      { method: 'GET', path: '/api/learning/classes', implemented: true, status: 200, pathExample: '/api/learning/classes', reqBody: null, resBody: [{ id: 'ap-precalc', name: 'AP Pre Calculus', gradeLevel: 'Junior', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', classes: 27, classesCompleted: 14, classesRemaining: 13, percent: 52, status: 'in-progress', nextClass: { id: 61, classNumber: 15, date: '2026-09-25', dateLabel: 'Fri, Sep 25', title: 'Unit 5: Logarithmic Functions', topic: 'Logarithmic Functions — lesson 3 (unit review)', completed: false, completedAt: null, completedBy: null, status: 'Not completed' }, canMark: false }] },
      { method: 'GET', path: '/api/learning/overview', implemented: true, status: 200, pathExample: '/api/learning/overview', reqBody: null, resBody: { term: { name: 'Q1 · Fall 2026', start: 'Aug 24, 2026', end: 'Oct 23, 2026' }, stats: [{ label: 'Enrolled Classes', value: '5', sub: 'This term', color: 'blue', icon: 'classes' }, { label: 'Classes Completed', value: '71 / 130', sub: '59 remaining', color: 'green', icon: 'check', progress: 55 }, { label: 'Next Class', value: 'Mon, Sep 28', sub: 'AP Chemistry · class #16', color: 'purple', icon: 'schedule' }, { label: 'Study Hours This Week', value: '5.5', sub: '+10% from last week', color: 'red', icon: 'hours' }], role: 'student' } },
      { method: 'PUT', path: '/api/learning/plan/items/{id}', implemented: true, status: 200, pathExample: '/api/learning/plan/items/61', reqBody: { completed: true }, resBody: { item: { id: 61, classNumber: 15, date: '2026-09-25', dateLabel: 'Fri, Sep 25', title: 'Unit 5: Logarithmic Functions', topic: 'Logarithmic Functions — lesson 3 (unit review)', completed: true, completedAt: 'Sep 28, 2026 at 9:10 AM', completedBy: 'janderson', status: 'Completed' }, courseId: 'ap-precalc', coursePercent: 56, courseStatus: 'in-progress', completed: 15, total: 27 }, note: 'teacher only' },
      { method: 'GET', path: '/api/learning/plan/{courseId}', implemented: true, status: 200, pathExample: '/api/learning/plan/ap-precalc', reqBody: null, resBody: { id: 'ap-precalc', name: 'AP Pre Calculus', gradeLevel: 'Junior', teacher: 'Dr John Anderson', teacherUsername: 'janderson', color: 'blue', classes: 27, classesCompleted: 14, classesRemaining: 13, percent: 52, status: 'in-progress', nextClass: { id: 61, classNumber: 15, date: '2026-09-25', dateLabel: 'Fri, Sep 25', title: 'Unit 5: Logarithmic Functions', topic: 'Logarithmic Functions — lesson 3 (unit review)', completed: false, completedAt: null, completedBy: null, status: 'Not completed' }, canMark: false, term: { name: 'Q1 · Fall 2026', start: 'Aug 24, 2026', end: 'Oct 23, 2026' }, items: [{ id: 47, classNumber: 1, date: '2026-08-24', dateLabel: 'Mon, Aug 24', title: 'Unit 1: Functions and Graphs', topic: 'Functions and Graphs — lesson 1', completed: true, completedAt: 'Aug 24, 2026 at 4:00 PM', completedBy: 'janderson', status: 'Completed' }, { id: 61, classNumber: 15, date: '2026-09-25', dateLabel: 'Fri, Sep 25', title: 'Unit 5: Logarithmic Functions', topic: 'Logarithmic Functions — lesson 3 (unit review)', completed: false, completedAt: null, completedBy: null, status: 'Not completed' }] } },
    ] },
  ]

  const firstName = (name) => name.split(' ')[0]

  const notImplGroups = $derived(
    SERVICES.map((s) => ({ ...s, items: s.endpoints.filter((e) => !e.implemented) })).filter((g) => g.items.length > 0),
  )
  const implGroups = $derived(
    SERVICES.map((s) => ({ ...s, items: s.endpoints.filter((e) => e.implemented) })).filter((g) => g.items.length > 0),
  )
  const notImplTotal = $derived(notImplGroups.reduce((n, g) => n + g.items.length, 0))
  const implTotal = $derived(implGroups.reduce((n, g) => n + g.items.length, 0))

  let open = $state(false)
  let activeTab = $state('implemented')   // 'not-implemented' | 'implemented'
  let expanded = $state(Object.fromEntries(SERVICES.map((s) => [s.service, false])))
  let expandedEp = $state({})
  const visibleGroups = $derived(activeTab === 'not-implemented' ? notImplGroups : implGroups)
  const allExpanded = $derived(visibleGroups.length > 0 && visibleGroups.every((g) => expanded[g.service]))

  function toggleAll() {
    const next = !allExpanded
    for (const g of visibleGroups) expanded[g.service] = next
  }

  // GET endpoints with no path parameters can be fetched for real, as the viewer's own token —
  // showing exactly what their current session would get back right now, not a frozen example
  // that drifts out of sync with the actual seed data (e.g. after a term/seed migration).
  // Endpoints with path params ({id}, {courseId}, …) instead get editable inputs + a Send button,
  // like Postman: we can't safely guess a valid id, and a write method shouldn't fire on its own.
  function isLiveCandidate(it) {
    return it.method === 'GET' && !it.path.includes('{')
  }

  function paramNames(path) {
    return [...path.matchAll(/\{([^}]+)\}/g)].map((m) => m[1])
  }

  // splits "/api/learning/plan/{courseId}" into [{text:'/api/learning/plan/'}, {param:'courseId'}]
  function pathSegments(path) {
    const segs = []
    let last = 0
    const re = /\{([^}]+)\}/g
    let m
    while ((m = re.exec(path))) {
      if (m.index > last) segs.push({ text: path.slice(last, m.index) })
      segs.push({ param: m[1] })
      last = re.lastIndex
    }
    if (last < path.length) segs.push({ text: path.slice(last) })
    return segs
  }

  function escapeRegex(s) {
    return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
  }

  // pre-fills the inputs by reverse-matching the documented pathExample against the path template
  function paramDefaults(it) {
    const defaults = {}
    const names = paramNames(it.path)
    if (names.length === 0) return defaults
    let pattern = ''
    let last = 0
    const re = /\{([^}]+)\}/g
    let m
    while ((m = re.exec(it.path))) {
      pattern += escapeRegex(it.path.slice(last, m.index)) + '([^/?]+)'
      last = re.lastIndex
    }
    pattern += escapeRegex(it.path.slice(last))
    const examplePath = (it.pathExample || '').split('?')[0]
    const match = new RegExp('^' + pattern + '$').exec(examplePath)
    names.forEach((name, i) => { defaults[name] = match ? decodeURIComponent(match[i + 1]) : '' })
    return defaults
  }

  function buildPath(it, key) {
    const vals = paramValues[key] || {}
    return it.path.replace(/\{([^}]+)\}/g, (_, name) => encodeURIComponent(vals[name] ?? ''))
  }

  let liveState = $state({})    // key -> { state: 'loading'|'done'|'error', status, body }
  let paramValues = $state({})  // key -> { paramName: currentInputValue }

  async function runRequest(key, it, path) {
    liveState[key] = { state: 'loading' }
    try {
      const headers = auth.token ? { Authorization: `Bearer ${auth.token}` } : {}
      const hasJsonBody = it.reqBody != null && typeof it.reqBody !== 'string'
      if (hasJsonBody) headers['Content-Type'] = 'application/json'
      const res = await fetch(path, {
        method: it.method,
        headers,
        body: hasJsonBody ? JSON.stringify(it.reqBody) : undefined,
      })
      let body = null
      try { body = await res.json() } catch { body = null }
      liveState[key] = { state: 'done', status: res.status, body }
    } catch (e) {
      liveState[key] = { state: 'error' }
    }
  }

  function sendClicked(key, it) {
    const path = buildPath(it, key)
    if (it.method !== 'GET' && !confirm(`Send a real ${it.method} ${path} request? This may change real data.`)) return
    runRequest(key, it, path)
  }

  function setParam(key, name, value) {
    paramValues[key] = { ...(paramValues[key] || {}), [name]: value }
  }

  function toggleEp(key, it) {
    const opening = !expandedEp[key]
    expandedEp[key] = opening
    if (!opening) return
    if (isLiveCandidate(it)) {
      if (!liveState[key]) runRequest(key, it, it.path)
    } else if (it.path.includes('{') && !paramValues[key]) {
      paramValues[key] = paramDefaults(it)
    }
  }
</script>

<button class="notch" class:open class:done={notImplTotal === 0} onclick={() => (open = !open)} aria-expanded={open} aria-label="API implementation status">
  <span class="chevron">{open ? '›' : '‹'}</span>
  <span class="divider"></span>
  <span class="count" class:zero={notImplTotal === 0}>{notImplTotal > 0 ? notImplTotal : implTotal}</span>
  <span class="nub"></span>
</button>

{#if open}
  <div class="scrim" onclick={() => (open = false)}></div>
  <aside class="panel" transition:fly={{ x: 360, duration: 180 }} role="dialog" aria-label="API implementation status">
    <div class="panel-head">
      <div class="tabs">
        <button class="tab" class:active={activeTab === 'not-implemented'} onclick={() => (activeTab = 'not-implemented')}>
          <Icon name="x" size={14} />
          Not Implemented <span class="tab-count">{notImplTotal}</span>
        </button>
        <button class="tab" class:active={activeTab === 'implemented'} onclick={() => (activeTab = 'implemented')}>
          <Icon name="check" size={14} />
          Implemented <span class="tab-count">{implTotal}</span>
        </button>
      </div>
      <button class="close" onclick={() => (open = false)} aria-label="close"><Icon name="x" size={16} /></button>
    </div>

    <div class="toolbar">
      <span class="sub">of 64 designed endpoints, by owner · click a row for request/response</span>
      <div class="toolbar-actions">
        <button class="link-btn" onclick={toggleAll}>
          <Icon name={allExpanded ? 'chevron-up' : 'chevron-down'} size={13} />
          {allExpanded ? 'Collapse All' : 'Expand All'}
        </button>
      </div>
    </div>

    <div class="panel-body">
      {#if visibleGroups.length === 0}
        <p class="empty">{activeTab === 'not-implemented' ? 'Nothing pending — every endpoint is implemented.' : 'No endpoints implemented yet.'}</p>
      {/if}
      {#each visibleGroups as g (g.service)}
        <div class="group">
          <button class="group-head" onclick={() => (expanded[g.service] = !expanded[g.service])} aria-expanded={!!expanded[g.service]}>
            <span class="chev"><Icon name={expanded[g.service] ? 'chevron-down' : 'chevron-right'} size={13} /></span>
            <span class="box-ico"><Icon name="box" size={14} /></span>
            <span class="svc">{g.service}</span>
            <span class="owner">{firstName(g.owner)}</span>
            <span class="group-count">{g.items.length}</span>
          </button>
          {#if expanded[g.service]}
            <ul transition:slide={{ duration: 150 }}>
              {#each g.items as it (it.method + it.path)}
                {@const key = g.service + ' ' + it.method + ' ' + it.path}
                {@const live = isLiveCandidate(it)}
                {@const hasParams = it.path.includes('{')}
                {@const ls = liveState[key]}
                <li class="ep">
                  <button class="ep-head" onclick={() => toggleEp(key, it)} aria-expanded={!!expandedEp[key]}>
                    <span class="ep-chev"><Icon name={expandedEp[key] ? 'chevron-down' : 'chevron-right'} size={12} /></span>
                    <span class="method m-{it.method.toLowerCase()}">{it.method}</span>
                    <span class="path">{it.path}</span>
                    {#if it.note}<span class="note">{it.note}</span>{/if}
                  </button>
                  {#if expandedEp[key]}
                    <div class="ep-body" transition:slide={{ duration: 120 }}>
                      <div class="ep-section">
                        <div class="ep-section-head"><Icon name="arrow-up" size={11} /> Request</div>
                        {#if hasParams}
                          <div class="ep-reqline ep-reqline-wrap">
                            <span class="method m-{it.method.toLowerCase()}">{it.method}</span>
                            <span class="ep-url-tmpl">
                              {#each pathSegments(it.path) as seg}
                                {#if seg.text !== undefined}<code class="ep-url">{seg.text}</code>
                                {:else}<input
                                  class="ep-param-input"
                                  style="width: {Math.max(4, (paramValues[key]?.[seg.param] ?? '').length + 2)}ch"
                                  value={paramValues[key]?.[seg.param] ?? ''}
                                  placeholder={seg.param}
                                  oninput={(e) => setParam(key, seg.param, e.currentTarget.value)}
                                />{/if}
                              {/each}
                            </span>
                            <button class="ep-send-btn" class:ep-send-write={it.method !== 'GET'} onclick={() => sendClicked(key, it)}>
                              <Icon name="play" size={11} /> Send
                            </button>
                          </div>
                        {:else}
                          <div class="ep-reqline">
                            <span class="method m-{it.method.toLowerCase()}">{it.method}</span>
                            <code class="ep-url">{live ? it.path : (it.pathExample || it.path)}</code>
                          </div>
                        {/if}
                        <div class="ep-headers">
                          <div class="ep-hrow"><span class="ep-hk">Authorization</span><span class="ep-hv">Bearer &lt;token&gt;</span></div>
                          {#if it.reqBody}<div class="ep-hrow"><span class="ep-hk">Content-Type</span><span class="ep-hv">{typeof it.reqBody === 'string' ? 'multipart/form-data' : 'application/json'}</span></div>{/if}
                        </div>
                        {#if it.reqBody}
                          {#if typeof it.reqBody === 'string'}<pre class="ep-json ep-json-plain">{it.reqBody}</pre>
                          {:else}<div class="ep-json"><JsonView value={it.reqBody} /></div>{/if}
                        {/if}
                      </div>
                      <div class="ep-section">
                        <div class="ep-section-head">
                          <Icon name="download" size={11} /> Response
                          <span class="ep-live-tag" class:is-live={!!ls}>{ls ? 'live' : 'example'}</span>
                          {#if ls?.state === 'done'}
                            <span class="ep-status status-{String(ls.status)[0]}xx">{ls.status}</span>
                          {:else if !ls}
                            <span class="ep-status status-{String(it.status ?? 200)[0]}xx">{it.status ?? 200}</span>
                          {/if}
                        </div>
                        {#if ls?.state === 'loading'}
                          <div class="ep-loading">Fetching your live response…</div>
                        {:else if ls?.state === 'error'}
                          <div class="ep-loading">Could not reach the server — showing the documented example instead.</div>
                          {#if typeof it.resBody === 'string'}<pre class="ep-json ep-json-plain">{it.resBody}</pre>
                          {:else}<div class="ep-json"><JsonView value={it.resBody} /></div>{/if}
                        {:else if ls?.state === 'done'}
                          <div class="ep-json"><JsonView value={ls.body} /></div>
                        {:else if typeof it.resBody === 'string'}
                          <pre class="ep-json ep-json-plain">{it.resBody}</pre>
                        {:else}
                          <div class="ep-json"><JsonView value={it.resBody} /></div>
                        {/if}
                        {#if hasParams && !ls}
                          <p class="ep-hint">Edit the highlighted value(s) above and click Send to see your own result.</p>
                        {/if}
                      </div>
                    </div>
                  {/if}
                </li>
              {/each}
            </ul>
          {/if}
        </div>
      {/each}
    </div>
  </aside>
{/if}

<style>
  .notch {
    position: fixed; top: 76px; right: 20px; z-index: 45;
    display: flex; align-items: center; gap: 0.55rem;
    padding: 0.5rem 1.1rem 0.5rem 1rem;
    background: #fff; border: 2px solid #6366f1; border-radius: 999px;
    box-shadow: 0 4px 14px rgba(99, 102, 241, 0.28), 0 2px 6px rgba(15, 23, 42, 0.08);
    cursor: pointer; overflow: visible;
  }
  .notch:hover { background: #f5f5ff; }
  .notch.open { background: #eef2ff; }
  .notch.done { border-color: #16a34a; }
  .notch.done:hover { background: #f0fdf4; }
  .notch.done.open { background: #ecfdf5; }
  .chevron { font-size: 1.15rem; line-height: 1; color: #6366f1; font-weight: 700; }
  .notch.done .chevron { color: #16a34a; }
  .divider { width: 1px; align-self: stretch; background: #c7d2fe; }
  .notch.done .divider { background: #bbf7d0; }
  .count {
    background: #e0e7ff; color: #4338ca; border-radius: 999px; font-weight: 800;
    padding: 0.2rem 0.75rem; font-size: 0.85rem; line-height: 1.2;
  }
  .count.zero { background: #dcfce7; color: #166534; }
  .nub {
    position: absolute; right: -14px; top: 50%; transform: translateY(-50%);
    width: 7px; height: 55%; background: #6366f1; border-radius: 4px;
  }
  .notch.done .nub { background: #16a34a; }

  .scrim { position: fixed; inset: 0; background: rgba(15, 23, 42, 0.25); z-index: 46; }

  .panel {
    position: fixed; top: 0; right: 0; height: 100vh; width: min(420px, 92vw); z-index: 47;
    background: #fff; box-shadow: -8px 0 32px rgba(15, 30, 61, 0.18);
    display: flex; flex-direction: column; overflow: hidden;
  }
  .panel-head {
    display: flex; align-items: center; justify-content: space-between; gap: 0.5rem;
    padding: 0.85rem 1rem; border-bottom: 1px solid var(--border); background: #fff;
  }
  .tabs { display: flex; gap: 0.5rem; }
  .tab {
    display: flex; align-items: center; gap: 0.4rem;
    background: #f1f5f9; border: none; border-radius: 999px; padding: 0.5rem 0.9rem;
    font-weight: 700; font-size: 0.86rem; color: var(--text); cursor: pointer;
  }
  .tab.active { background: #4f46e5; color: #fff; }
  .tab-count {
    background: #e2e8f0; color: var(--text); border-radius: 999px; padding: 0.05rem 0.5rem;
    font-size: 0.78rem; font-weight: 800;
  }
  .tab.active .tab-count { background: rgba(255, 255, 255, 0.25); color: #fff; }
  .close { background: none; border: none; color: var(--text-2); cursor: pointer; line-height: 1; padding: 0.3rem; }

  .toolbar {
    display: flex; align-items: center; justify-content: space-between; gap: 0.5rem;
    padding: 0.7rem 1.1rem; border-bottom: 1px solid var(--border);
  }
  .sub { font-size: 0.76rem; color: var(--text-2); }
  .toolbar-actions { display: flex; gap: 1rem; }
  .link-btn {
    display: flex; align-items: center; gap: 0.25rem;
    background: none; border: none; color: #4f46e5; font-size: 0.78rem; font-weight: 700; cursor: pointer; padding: 0;
  }
  .link-btn:hover { text-decoration: underline; }

  .panel-body { flex: 1; overflow-y: auto; padding: 0.25rem 1.1rem 1.5rem; }
  .empty { padding: 1.4rem 0.2rem; text-align: center; color: var(--text-2); font-size: 0.82rem; }
  .group { border-bottom: 1px solid var(--border); }
  .group:last-child { border-bottom: none; }
  .group-head {
    width: 100%; display: flex; align-items: center; gap: 0.5rem; padding: 0.75rem 0;
    background: none; border: none; cursor: pointer; text-align: left; font: inherit;
  }
  .chev { color: var(--text-3); display: inline-flex; }
  .box-ico { color: var(--text-2); display: inline-flex; }
  .svc { font-weight: 700; font-size: 0.86rem; }
  .owner { color: #dc2626; font-size: 0.78rem; font-weight: 700; }
  .group-count {
    margin-left: auto; background: #eef2ff; color: #4338ca; border-radius: 999px;
    padding: 0.1rem 0.55rem; font-size: 0.75rem; font-weight: 800;
  }
  ul { list-style: none; margin: 0 0 0.75rem; padding: 0 0 0 1.95rem; display: flex; flex-direction: column; gap: 0.15rem; overflow: hidden; }
  .ep { display: flex; flex-direction: column; }
  .ep-head {
    width: 100%; display: flex; align-items: baseline; gap: 0.55rem; flex-wrap: wrap;
    background: none; border: none; cursor: pointer; text-align: left; font: inherit; font-size: 0.82rem;
    padding: 0.35rem 0;
  }
  .ep-head:hover .path { text-decoration: underline; }
  .ep-chev { color: var(--text-3); display: inline-flex; align-self: center; }
  .method {
    font-family: ui-monospace, Menlo, monospace; font-size: 0.68rem; font-weight: 700;
    padding: 0.15rem 0.55rem; border-radius: 999px; flex-shrink: 0;
  }
  .m-get { background: #dbeafe; color: #1e40af; }
  .m-post { background: #dcfce7; color: #166534; }
  .m-put { background: #fef3c7; color: #92400e; }
  .m-delete { background: #fee2e2; color: #991b1b; }
  .path { font-family: ui-monospace, Menlo, monospace; font-size: 0.76rem; color: var(--text); word-break: break-all; }
  .note { font-size: 0.68rem; color: var(--text-3); font-style: italic; }

  .ep-body { padding: 0.2rem 0 0.7rem 1.55rem; display: flex; flex-direction: column; gap: 0.55rem; }
  .ep-section { background: #f8fafc; border: 1px solid var(--border); border-radius: 8px; padding: 0.55rem 0.65rem; }
  .ep-section-head {
    display: flex; align-items: center; gap: 0.35rem; font-size: 0.68rem; font-weight: 800;
    text-transform: uppercase; letter-spacing: 0.03em; color: var(--text-2); margin-bottom: 0.4rem;
  }
  .ep-status {
    margin-left: auto; font-family: ui-monospace, Menlo, monospace; font-weight: 800; border-radius: 999px;
    padding: 0.05rem 0.5rem; font-size: 0.68rem; text-transform: none; letter-spacing: 0;
  }
  .ep-status.status-2xx { background: #dcfce7; color: #166534; }
  .ep-status.status-4xx { background: #fee2e2; color: #991b1b; }
  .ep-status.status-1xx, .ep-status.status-3xx { background: #e2e8f0; color: var(--text); }
  .ep-reqline { display: flex; align-items: center; gap: 0.45rem; margin-bottom: 0.4rem; flex-wrap: wrap; }
  .ep-reqline-wrap { align-items: center; }
  .ep-url { font-family: ui-monospace, Menlo, monospace; font-size: 0.74rem; word-break: break-all; }
  .ep-url-tmpl { display: inline-flex; align-items: center; flex-wrap: wrap; gap: 0.1rem; }
  .ep-param-input {
    font-family: ui-monospace, Menlo, monospace; font-size: 0.74rem; color: #92400e;
    background: #fef3c7; border: 1px solid #fde68a; border-radius: 4px; padding: 0.05rem 0.3rem;
    margin: 0 0.1rem;
  }
  .ep-param-input:focus { outline: none; border-color: #d97706; }
  .ep-send-btn {
    display: inline-flex; align-items: center; gap: 0.3rem; margin-left: auto;
    background: #4f46e5; color: #fff; border: none; border-radius: 7px; padding: 0.3rem 0.7rem;
    font-size: 0.74rem; font-weight: 700; cursor: pointer; flex-shrink: 0;
  }
  .ep-send-btn:hover { background: #4338ca; }
  .ep-send-btn.ep-send-write { background: #dc2626; }
  .ep-send-btn.ep-send-write:hover { background: #b91c1c; }
  .ep-hint { font-size: 0.7rem; color: var(--text-3); font-style: italic; margin: 0.4rem 0 0; }
  .ep-headers { display: flex; flex-direction: column; gap: 0.15rem; margin-bottom: 0.4rem; }
  .ep-hrow { display: flex; gap: 0.5rem; font-family: ui-monospace, Menlo, monospace; font-size: 0.7rem; flex-wrap: wrap; }
  .ep-hk { color: var(--text-3); min-width: 6.5rem; }
  .ep-hv { color: var(--text); word-break: break-all; }
  .ep-json {
    margin: 0; background: #0f172a; color: #e2e8f0; border-radius: 6px; padding: 0.55rem 0.65rem;
    font-size: 0.7rem; line-height: 1.45; overflow-x: auto; max-height: 220px; overflow-y: auto;
  }
  .ep-json-plain { font-family: ui-monospace, Menlo, monospace; white-space: pre; }
  .ep-live-tag {
    font-size: 0.6rem; font-weight: 800; letter-spacing: 0.04em; text-transform: uppercase;
    background: #e2e8f0; color: var(--text-2); border-radius: 999px; padding: 0.05rem 0.45rem;
  }
  .ep-live-tag.is-live { background: #dcfce7; color: #166534; }
  .ep-loading { font-size: 0.72rem; color: var(--text-2); font-style: italic; padding: 0.2rem 0; }
</style>
