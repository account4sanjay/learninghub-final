package com.learninghub.assessment.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.jms.core.JmsTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * Phase 3 (JMS) producer. The controllers raise an event as a Spring application event; this sends it to the
 * broker only after the attempt is committed (immediately when there is no surrounding transaction), so a
 * rolled-back submission never produces a message. If the broker is down the submission or grade still
 * succeeds and the problem is logged.
 */
@Slf4j
@Component
public class AssessmentEventPublisher {

    private final JmsTemplate jms;

    public AssessmentEventPublisher(JmsTemplate jms) {
        this.jms = jms;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
    public void onSubmitted(AssessmentSubmittedEvent event) {
        try {
            jms.convertAndSend(AssessmentMessaging.ASSESSMENT_SUBMITTED, event);
            log.info("JMS sent to {}: attempt {} on '{}' by {} ({})", AssessmentMessaging.ASSESSMENT_SUBMITTED,
                    event.attemptId(), event.assessmentId(), event.username(), event.status());
        } catch (RuntimeException e) {
            log.warn("JMS send to {} failed for attempt {}: {}", AssessmentMessaging.ASSESSMENT_SUBMITTED,
                    event.attemptId(), e.getMessage());
        }
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
    public void onGraded(AssessmentGradedEvent event) {
        try {
            jms.convertAndSend(AssessmentMessaging.ASSESSMENT_GRADED, event);
            log.info("JMS sent to {}: attempt {} on '{}' graded {}/{} by {}", AssessmentMessaging.ASSESSMENT_GRADED,
                    event.attemptId(), event.assessmentId(), event.pointsAwarded(), event.points(), event.gradedBy());
        } catch (RuntimeException e) {
            log.warn("JMS send to {} failed for attempt {}: {}", AssessmentMessaging.ASSESSMENT_GRADED,
                    event.attemptId(), e.getMessage());
        }
    }
}
