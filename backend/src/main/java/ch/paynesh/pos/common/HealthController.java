package ch.paynesh.pos.common;

import java.util.Map;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.security.SecurityRequirements;

import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.TenantLifecycle;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Health of the installation. In a shared backend, health of the business of the request: UP only while it is loaded
 * and its database answers (spec hosted-installations, "Health per business"); without a business (the container
 * health check), health of the process.
 */
@RestController
public class HealthController {

	private static final Map<String, String> UP = Map.of("status", "UP");

	private final Tenants tenants;

	private final TenantLifecycle lifecycle;

	public HealthController(Tenants tenants, ObjectProvider<TenantLifecycle> lifecycle) {
		this.tenants = tenants;
		this.lifecycle = lifecycle.getIfAvailable();
	}

	@GetMapping("/health")
	@SecurityRequirements
	public ResponseEntity<Map<String, String>> health() {
		Tenant tenant = tenants.currentOrNull();
		if (lifecycle == null || tenant == null || lifecycle.healthy(tenant.code())) {
			return ResponseEntity.ok(UP);
		}
		return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of("status", "DOWN"));
	}

}
