package com.learninghub.assessment.messaging;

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
public class AssessmentMessaging {

    /** Queue a "student finished a quiz/test or submitted an assignment" message goes to. */
    public static final String ASSESSMENT_SUBMITTED = "learninghub.assessment.submitted";

    /** Queue a "teacher graded an assignment" message goes to. */
    public static final String ASSESSMENT_GRADED = "learninghub.assessment.graded";

    @Bean
    MessageConverter jacksonJmsMessageConverter() {
        MappingJackson2MessageConverter converter = new MappingJackson2MessageConverter();
        converter.setTargetType(MessageType.TEXT);
        converter.setTypeIdPropertyName("_type");
        return converter;
    }
}
