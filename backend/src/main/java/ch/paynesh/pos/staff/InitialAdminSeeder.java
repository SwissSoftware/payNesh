package ch.paynesh.pos.staff;

import java.security.SecureRandom;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.auth.PinService;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.TenantStartup;

/**
 * On an empty database, creates the first admin with a random PIN and prints it once to the log. The admin should
 * change it via "reset PIN" right after the first login. Also sets the language a hosted business registered with
 * (change add-registration-and-trial, design D7). Runs for each business when it is loaded (change
 * shared-backend-for-hosted-businesses, design D5); the log line names the business, so {@code tenant.sh} finds the PIN
 * of the right one in a shared backend's log.
 */
@Component
@Order(20)
public class InitialAdminSeeder implements TenantStartup {

	static final String USERNAME = "admin";

	private static final Logger log = LoggerFactory.getLogger(InitialAdminSeeder.class);

	private final StaffRepository staff;

	private final PinService pins;

	private final SettingsService settings;

	public InitialAdminSeeder(StaffRepository staff, PinService pins, SettingsService settings) {
		this.staff = staff;
		this.pins = pins;
		this.settings = settings;
	}

	@Override
	public void start(Tenant tenant) {
		if (!staff.findAll().isEmpty()) {
			return;
		}
		if (!tenant.initialLanguage().isBlank()) {
			settings.initializeLanguage(Language.fromCode(tenant.initialLanguage()));
		}
		String pin = String.format("%06d", new SecureRandom().nextInt(1_000_000));
		staff.insert(USERNAME, "Administrator", Role.ADMIN, pins.hash(pin));
		// One line with business and PIN: "Business: baeren  Username: admin  One-time PIN: 123456".
		String business = tenant.code().isEmpty() ? "" : "Business: " + tenant.code() + "  ";
		log.warn("""

				==========================================================
				 First admin created. {}Username: {}  One-time PIN: {}
				 Log in and set a new PIN. This PIN is not shown again.
				==========================================================""", business, USERNAME, pin);
	}

}
