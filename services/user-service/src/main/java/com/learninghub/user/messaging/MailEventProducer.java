package com.learninghub.user.messaging;

import lombok.extern.slf4j.Slf4j;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.stereotype.Component;

/**
 * Phase 3 - Kafka producer. Publishes {@link MailEvent}s to {@link #TOPIC}, keyed by username
 * so all the mail for one account keeps its order on a partition.
 *
 * <p>Publishing is best effort by design. This is called from inside a transaction that creates
 * a Keycloak account and a profile row, and a broker that is down must not roll that back or
 * fail the request. A failed publish is logged and swallowed.
 */
@Slf4j
@Component
public class MailEventProducer {

    /** Topic every user-service mail event goes to. Auto-created by the broker in this build. */
    public static final String TOPIC = "learninghub.user.mail";

    private final KafkaTemplate<String, MailEvent> kafka;

    public MailEventProducer(KafkaTemplate<String, MailEvent> kafka) {
        this.kafka = kafka;
    }

    public void publish(MailEvent event) {
        try {
            kafka.send(TOPIC, event.username(), event);
            log.info("Kafka published to {}: {} for {}", TOPIC, event.type(), event.username());
        } catch (RuntimeException e) {
            log.warn("Kafka publish of {} for {} failed, continuing: {}",
                    event.type(), event.username(), e.getMessage());
        }
    }
}
