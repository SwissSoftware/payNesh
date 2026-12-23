package ch.paynesh.pos.common;

import java.util.Map;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.business.CurrentBusiness;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;

/**
 * Health of the installation. On a shared hosted backend, with a business, it is the health of that business: its
 * database was migrated (checked before the request gets here) and accepts a query now; otherwise "not available"
 * (change share-hosted-backend, design D4, D5). Without a business it only tells that the process runs, for the
 * container's health check.
 */
@RestController
public class HealthController {

	private final CurrentBusiness current;

	private final JdbcClient jdbc;

	public HealthController(CurrentBusiness current, JdbcClient jdbc) {
		this.current = current;
		this.jdbc = jdbc;
	}

	@GetMapping("/health")
	@SecurityRequirements
	public Map<String, String> health() {
		if (current.multiBusiness() && current.hasBusiness()) {
			jdbc.sql("SELECT 1").query(Integer.class).single();
		}
		return Map.of("status", "UP");
	}

}
