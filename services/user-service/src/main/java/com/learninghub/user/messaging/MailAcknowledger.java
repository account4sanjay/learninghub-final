package com.learninghub.user.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

/**
 * Phase 3 - Kafka consumer. Takes each {@link MailEvent} off {@link MailEventProducer#TOPIC}
 * and acknowledges that the message was delivered.
 *
 * <p>By agreement with the professor this build does not send real email: a production version
 * would hand the event to a mail provider here, and everything either side of that line is the same as it would be.
 * The point being demonstrated is the decoupling: whatever triggers an email and whatever sends it
 * are no longer the same request.
 *
 */
@Slf4j
@Component
public class MailAcknowledger {

    @KafkaListener(topics = MailEventProducer.TOPIC, groupId = "user-service-mail")
    public void onMailEvent(MailEvent event) {
        String to = event.email() == null || event.email().isBlank()
                ? event.username() + "@learninghub.local"
                : event.email();

        log.info("Kafka received from {}: {} for {}", MailEventProducer.TOPIC, event.type(), event.username());
        log.info("MAIL SENT -> to={} subject=\"{}\"", to, event.subject());
    }
}
