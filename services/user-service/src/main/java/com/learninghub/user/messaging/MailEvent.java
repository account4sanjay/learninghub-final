package com.learninghub.user.messaging;

/**
 * Phase 3 - Kafka: one "an email should go out" event, published by user-service whenever
 * something happens to an account that the person ought to be told about.
 *
 * <p>user-service does not send mail itself. It puts this on {@code learninghub.user.mail}
 * and returns; {@link MailAcknowledger} takes it off the topic and acknowledges delivery.
 * The HTTP request never waits on the mail path, so a slow or missing mail provider cannot
 * slow down or fail account creation.
 *
 * @param type     what happened ( see {@link Type})
 * @param username the account the mail concerns
 * @param email    where it would be sent
 * @param name     display name, for the greeting
 * @param subject  the subject line the sender would use
 */
public record MailEvent(String type, String username, String email, String name, String subject) {

    /** The kinds of mail user-service raises. Registration and reset arrive with those endpoints. */
    public static final class Type {
        public static final String ACCOUNT_CREATED = "ACCOUNT_CREATED";
        public static final String PASSWORD_RESET_REQUESTED = "PASSWORD_RESET_REQUESTED";
        private Type() {}
    }

    /** An admin (or self-registration) created an account: welcome mail. */
    public static MailEvent accountCreated(String username, String email, String name) {
        return new MailEvent(Type.ACCOUNT_CREATED, username, email, name,
                "Welcome to LearningHub, " + (name == null || name.isBlank() ? username : name));
    }
}
