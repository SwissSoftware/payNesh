package ch.paynesh.pos.business;

import java.util.List;
import java.util.stream.Collectors;

import org.springframework.context.annotation.Conditional;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Hidden;

/**
 * Registry state for tenant.sh (change share-hosted-backend, design D3): only on the management port, which no network
 * exposes ({@link ManagementPortFilter}).
 */
@RestController
@Hidden
@Conditional(MultiBusinessCondition.class)
class InternalBusinessController {

	private final BusinessRegistry registry;

	private final BusinessLifecycle lifecycle;

	InternalBusinessController(BusinessRegistry registry, BusinessLifecycle lifecycle) {
		this.registry = registry;
		this.lifecycle = lifecycle;
	}

	/** State, migration result and pool in use per business. */
	@GetMapping("/internal/businesses")
	List<BusinessRegistry.BusinessView> list() {
		return registry.list();
	}

	/**
	 * The same as tab-separated lines for tenant.sh, which has no JSON parser on a minimal server: code, state,
	 * served (yes/no), migration, connections in use/open/max (or -), and the migration error (or -).
	 */
	@GetMapping(path = "/internal/businesses.txt", produces = MediaType.TEXT_PLAIN_VALUE)
	String text() {
		return registry.list().stream().map(b -> String.join("\t", b.code(), b.state(), b.served() ? "yes" : "no",
				b.migration(),
				b.pool() == null ? "-" : b.pool().active() + "/" + b.pool().total() + "/" + b.pool().max(),
				b.migrationError() == null ? "-" : b.migrationError().replaceAll("[\\t\\r\\n]+", " ")))
			.collect(Collectors.joining("\n", "", "\n"));
	}

	/** Reads tenants/*.env again; migrations it starts run in the background, see {@link #list()}. */
	@PostMapping("/internal/businesses/reload")
	List<BusinessRegistry.BusinessView> reload() {
		lifecycle.reload();
		return registry.list();
	}

}
