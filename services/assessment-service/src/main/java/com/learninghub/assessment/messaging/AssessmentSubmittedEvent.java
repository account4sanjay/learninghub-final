package com.learninghub.assessment.messaging;

/**
 * Phase 3 (JMS): message put on the {@value AssessmentMessaging#ASSESSMENT_SUBMITTED} queue when a student
 * finishes a quiz/test (scored at once) or submits an assignment (waiting for the teacher). Plain values only,
 * so any service can read the JSON.
 */
public record AssessmentSubmittedEvent(
        Long attemptId,
        String assessmentId,
        String title,           // e.g. "Unit 2 Quiz"
        String type,            // Quiz | Test | Assignment | Practice
        String username,        // the student
        String status,          // Completed (auto-scored) | Submitted (assignment, not graded yet)
        Integer percent,        // null for an assignment that is not graded yet
        Integer correct,        // null for an assignment
        Integer total,          // number of questions, null for an assignment
        boolean autoSubmitted   // the time limit ran out
) {}
