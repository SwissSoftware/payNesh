package ch.paynesh.pos.support;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

import org.junit.jupiter.api.condition.DisabledIfSystemProperty;

/**
 * A test of printing straight from the backend to printers in the restaurant network, which the shared backend does
 * not offer (change shared-backend-for-hosted-businesses: hosted businesses print through the print bridge). Skipped
 * when the suite runs with {@code pos.printing.direct=false}, as the Maven profile {@code shared-tenancy} does.
 */
@Target({ ElementType.TYPE, ElementType.METHOD })
@Retention(RetentionPolicy.RUNTIME)
@DisabledIfSystemProperty(named = "pos.printing.direct", matches = "false",
		disabledReason = "direct printing is off, as in the shared backend")
public @interface DirectPrintingOnly {

}
