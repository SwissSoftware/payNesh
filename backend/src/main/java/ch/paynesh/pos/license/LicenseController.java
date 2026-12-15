package ch.paynesh.pos.license;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * Plan and last day of a hosted business (change add-registration-and-trial, design D5). The row is written by
 * {@code deploy/cloud/tenant.sh} while this backend runs, so it is read on every request and never cached.
 */
@RestController
@Tag(name = "License")
public class LicenseController {

	private final JdbcClient jdbc;

	private final Clock clock;

	private final ZoneId zone;

	public LicenseController(JdbcClient jdbc, Clock clock, @Value("${pos.time-zone}") ZoneId zone) {
		this.jdbc = jdbc;
		this.clock = clock;
		this.zone = zone;
	}

	public record LicenseView(
			@Schema(description = "trial or licensed; null on installations without a plan (on-site)",
					allowableValues = { "trial", "licensed" }, nullable = true) String plan,
			@Schema(description = "Last usable day; null without a limit", nullable = true) LocalDate validUntil,
			@Schema(description = "Days from today to the last day, 0 on and after it; null without a limit",
					nullable = true) Long remainingDays,
			@Schema(description = "Page for requesting a licence, if there is one", nullable = true) String licenseUrl) {
	}

	private record Row(String plan, LocalDate validUntil, String licenseUrl) {
	}

	@GetMapping("/admin/license")
	@Operation(summary = "Plan, last day, and licence link of a hosted installation",
			description = "All fields are null on installations without a plan (on-site).")
	public LicenseView get() {
		return jdbc.sql("SELECT plan, valid_until, license_url FROM installation_license")
			.query(Row.class)
			.optional()
			.map(row -> new LicenseView(row.plan(), row.validUntil(), remainingDays(row.validUntil()),
					row.licenseUrl()))
			.orElse(new LicenseView(null, null, null, null));
	}

	private Long remainingDays(LocalDate validUntil) {
		if (validUntil == null) {
			return null;
		}
		return Math.max(0, ChronoUnit.DAYS.between(LocalDate.ofInstant(clock.instant(), zone), validUntil));
	}

}
