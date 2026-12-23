package ch.paynesh.pos.business;

import org.springframework.context.annotation.Condition;
import org.springframework.context.annotation.ConditionContext;
import org.springframework.core.type.AnnotatedTypeMetadata;

/**
 * Matches on a shared hosted backend: {@code pos.tenants-dir} ({@code POS_TENANTS_DIR}) is set (change
 * share-hosted-backend, design D2, D3). On site and in the existing tests it is empty.
 */
public class MultiBusinessCondition implements Condition {

	public static final String PROPERTY = "pos.tenants-dir";

	static boolean enabled(String tenantsDir) {
		return tenantsDir != null && !tenantsDir.isBlank();
	}

	@Override
	public boolean matches(ConditionContext context, AnnotatedTypeMetadata metadata) {
		return enabled(context.getEnvironment().getProperty(PROPERTY));
	}

}
