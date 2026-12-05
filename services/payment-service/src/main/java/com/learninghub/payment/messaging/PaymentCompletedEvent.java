package com.learninghub.payment.messaging;

/**
 * Phase 3 (JMS): message put on the {@value PaymentMessaging#PAYMENT_COMPLETED} queue each time a
 * student pays an invoice. Plain strings only, so any service can read the JSON.
 */
public record PaymentCompletedEvent(
        Long invoiceId,
        String receiptNumber,   // LH-000123, same as the invoice details
        String username,
        String name,            // from the billing profile, may be null
        String email,           // from the billing profile, may be null
        String description,     // e.g. "Q2 · Winter 2026 Tuition"
        String termId,
        String amount,          // formatted, e.g. "$1,600.00"
        String paidOn,          // formatted, e.g. "Dec 5, 2026"
        String card             // e.g. "Visa •••• 4242", may be null
) {}
