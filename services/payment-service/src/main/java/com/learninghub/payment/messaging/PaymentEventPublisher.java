package com.learninghub.payment.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.jms.core.JmsTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * Phase 3 (JMS) producer. PaymentService raises a PaymentCompletedEvent inside its transaction;
 * this sends it to the broker only after the payment is committed, so a rolled-back payment never
 * produces a message. If the broker is down the payment still succeeds and the problem is logged.
 */
@Slf4j
@Component
public class PaymentEventPublisher {

    private final JmsTemplate jms;

    public PaymentEventPublisher(JmsTemplate jms) {
        this.jms = jms;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onPaymentCompleted(PaymentCompletedEvent event) {
        try {
            jms.convertAndSend(PaymentMessaging.PAYMENT_COMPLETED, event);
            log.info("JMS sent to {}: invoice {} ({}) paid by {}, {}", PaymentMessaging.PAYMENT_COMPLETED,
                    event.invoiceId(), event.receiptNumber(), event.username(), event.amount());
        } catch (RuntimeException e) {
            log.warn("JMS send to {} failed for invoice {}: {}", PaymentMessaging.PAYMENT_COMPLETED,
                    event.invoiceId(), e.getMessage());
        }
    }
}
