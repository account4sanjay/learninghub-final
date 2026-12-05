package com.learninghub.payment.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jms.annotation.JmsListener;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

/**
 * Phase 3 (JMS) consumer. Takes each "payment completed" message off the queue and emails the
 * student a receipt (Mailpit in docker compose, UI at http://localhost:8025). This runs on the
 * listener thread, separately from the HTTP request, so a slow mail server never slows down /pay.
 */
@Slf4j
@Component
public class ReceiptMailer {

    private final JavaMailSender mail;
    private final String from;

    public ReceiptMailer(JavaMailSender mail, @Value("${learninghub.mail.from:billing@learninghub.local}") String from) {
        this.mail = mail;
        this.from = from;
    }

    @JmsListener(destination = PaymentMessaging.PAYMENT_COMPLETED)
    public void onPaymentCompleted(PaymentCompletedEvent event) {
        log.info("JMS received from {}: invoice {} ({}) for {}", PaymentMessaging.PAYMENT_COMPLETED,
                event.invoiceId(), event.receiptNumber(), event.username());
        String to = event.email() != null && !event.email().isBlank()
                ? event.email() : event.username() + "@learninghub.local";
        String name = event.name() != null && !event.name().isBlank() ? event.name() : event.username();

        SimpleMailMessage msg = new SimpleMailMessage();
        msg.setFrom(from);
        msg.setTo(to);
        msg.setSubject("LearningHub receipt " + event.receiptNumber() + ": " + event.description());
        msg.setText("""
                Hi %s,

                We received your payment. Thank you!

                Receipt:      %s
                Description:  %s
                Amount:       %s
                Paid on:      %s
                Card:         %s

                LearningHub Billing
                """.formatted(name, event.receiptNumber(), event.description(), event.amount(),
                event.paidOn(), event.card() == null ? "-" : event.card()));
        try {
            mail.send(msg);
            log.info("Receipt {} emailed to {}", event.receiptNumber(), to);
        } catch (MailException e) {
            // the message is still consumed: a missing receipt email must not block the queue
            log.warn("Receipt {} could not be emailed to {}: {}", event.receiptNumber(), to, e.getMessage());
        }
    }
}
