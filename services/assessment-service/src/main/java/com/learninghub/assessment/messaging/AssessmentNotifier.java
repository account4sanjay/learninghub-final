package com.learninghub.assessment.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jms.annotation.JmsListener;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

/**
 * Phase 3 (JMS) consumer. Takes each message off the two assessment queues and emails the student
 * (Mailpit in docker compose, UI at http://localhost:8025): a confirmation when a quiz is scored or an
 * assignment received, and the points and feedback when a teacher grades an assignment. It runs on the
 * listener thread, separately from the HTTP request, so a slow mail server never slows down /submit.
 */
@Slf4j
@Component
public class AssessmentNotifier {

    private final JavaMailSender mail;
    private final String from;

    public AssessmentNotifier(JavaMailSender mail,
                              @Value("${learninghub.mail.from:assessments@learninghub.local}") String from) {
        this.mail = mail;
        this.from = from;
    }

    @JmsListener(destination = AssessmentMessaging.ASSESSMENT_SUBMITTED)
    public void onSubmitted(AssessmentSubmittedEvent e) {
        log.info("JMS received from {}: attempt {} on '{}' by {}", AssessmentMessaging.ASSESSMENT_SUBMITTED,
                e.attemptId(), e.assessmentId(), e.username());
        String result = e.correct() != null
                ? "Score:        %d of %d correct (%d%%)%s".formatted(e.correct(), e.total(), e.percent(),
                        e.autoSubmitted() ? "\n              (submitted automatically when the time ran out)" : "")
                : "Status:       received, waiting for your teacher to grade it";
        send(e.username(), "LearningHub: " + e.title() + " " + (e.correct() != null ? "scored" : "submitted"), """
                Hi %s,

                We received your work on "%s" (%s).

                %s

                LearningHub Assessments
                """.formatted(e.username(), e.title(), e.type(), result));
    }

    @JmsListener(destination = AssessmentMessaging.ASSESSMENT_GRADED)
    public void onGraded(AssessmentGradedEvent e) {
        log.info("JMS received from {}: attempt {} on '{}' for {}", AssessmentMessaging.ASSESSMENT_GRADED,
                e.attemptId(), e.assessmentId(), e.username());
        send(e.username(), "LearningHub: " + e.title() + " graded", """
                Hi %s,

                %s graded your assignment "%s".

                Points:       %d of %d (%d%%)
                Feedback:     %s

                LearningHub Assessments
                """.formatted(e.username(), e.gradedBy(), e.title(), e.pointsAwarded(), e.points(), e.percent(),
                e.feedback() == null || e.feedback().isBlank() ? "-" : e.feedback()));
    }

    private void send(String username, String subject, String text) {
        String to = username + "@learninghub.local";
        SimpleMailMessage msg = new SimpleMailMessage();
        msg.setFrom(from);
        msg.setTo(to);
        msg.setSubject(subject);
        msg.setText(text);
        try {
            mail.send(msg);
            log.info("Notification '{}' emailed to {}", subject, to);
        } catch (MailException ex) {
            // the message is still consumed: a missing email must not block the queue
            log.warn("Notification '{}' could not be emailed to {}: {}", subject, to, ex.getMessage());
        }
    }
}
