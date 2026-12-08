package com.learninghub.assessment.messaging;

/**
 * Phase 3 (JMS): message put on the {@value AssessmentMessaging#ASSESSMENT_GRADED} queue each time a teacher
 * grades (or re-grades) an assignment submission.
 */
public record AssessmentGradedEvent(
        Long attemptId,
        String assessmentId,
        String title,
        String username,        // the student
        Integer pointsAwarded,
        Integer points,         // maximum points of the assessment
        Integer percent,
        String feedback,        // may be null
        String gradedBy         // teacher username
) {}
