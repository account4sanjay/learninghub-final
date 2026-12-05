package com.learninghub.payment.messaging;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jms.support.converter.MappingJackson2MessageConverter;
import org.springframework.jms.support.converter.MessageConverter;
import org.springframework.jms.support.converter.MessageType;

/**
 * Phase 3 (JMS): messages are sent as JSON text so they are readable in the Artemis console.
 * Spring Boot uses this converter for both the JmsTemplate (sending) and the @JmsListener (receiving).
 */
@Configuration
public class PaymentMessaging {

    /** Queue a "payment completed" message goes to. */
    public static final String PAYMENT_COMPLETED = "learninghub.payment.completed";

    @Bean
    MessageConverter jacksonJmsMessageConverter() {
        MappingJackson2MessageConverter converter = new MappingJackson2MessageConverter();
        converter.setTargetType(MessageType.TEXT);
        converter.setTypeIdPropertyName("_type");
        return converter;
    }
}
