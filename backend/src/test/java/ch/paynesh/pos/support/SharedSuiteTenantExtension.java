package ch.paynesh.pos.support;

import java.time.Duration;

import org.junit.jupiter.api.extension.AfterEachCallback;
import org.junit.jupiter.api.extension.BeforeEachCallback;
import org.junit.jupiter.api.extension.ExtensionContext;
import org.springframework.test.context.junit.jupiter.SpringExtension;

import ch.paynesh.pos.TestcontainersConfiguration;
import ch.paynesh.pos.tenant.TenantLifecycle;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Runs the existing suite in shared mode (change shared-backend-for-hosted-businesses, task 3.4): every test of a Spring
 * context in shared mode runs with its one business bound, as if all of its work came through a request of that
 * business. Registered by auto-detection, which only the Maven profile {@code shared-tenancy} switches on; tests of the
 * shared mode itself ({@link SharedTenancyTest}) bind their businesses themselves and are skipped.
 */
public class SharedSuiteTenantExtension implements BeforeEachCallback, AfterEachCallback {

	private static final ExtensionContext.Namespace NAMESPACE = ExtensionContext.Namespace
		.create(SharedSuiteTenantExtension.class);

	@Override
	public void beforeEach(ExtensionContext context) throws Exception {
		Class<?> testClass = context.getRequiredTestClass();
		if (SharedTenancyTest.class.isAssignableFrom(testClass)
				|| !testClass.isAnnotationPresent(org.springframework.boot.test.context.SpringBootTest.class)
						&& !IntegrationTest.class.isAssignableFrom(testClass)) {
			return;
		}
		var spring = SpringExtension.getApplicationContext(context);
		if (!spring.getBean(Tenants.class).isShared()) {
			return;
		}
		var lifecycle = spring.getBean(TenantLifecycle.class);
		lifecycle.awaitIdle(Duration.ofSeconds(60));
		var entry = lifecycle.find(TestcontainersConfiguration.SHARED_SUITE_BUSINESS).orElseThrow();
		if (entry.state() != TenantLifecycle.State.READY) {
			throw new IllegalStateException("shared suite business is " + entry.state() + ": " + entry.reason());
		}
		context.getStore(NAMESPACE).put(Tenants.Binding.class, Tenants.bind(entry.tenant()));
	}

	@Override
	public void afterEach(ExtensionContext context) {
		var binding = context.getStore(NAMESPACE).remove(Tenants.Binding.class, Tenants.Binding.class);
		if (binding != null) {
			binding.close();
		}
	}

}
