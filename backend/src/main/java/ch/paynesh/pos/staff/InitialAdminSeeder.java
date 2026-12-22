package ch.paynesh.pos.staff;

import java.security.SecureRandom;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.auth.PinService;
import ch.paynesh.pos.business.BusinessStartup;
import ch.paynesh.pos.business.CurrentBusiness;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.SettingsService;

/**
 * On an empty database, creates the first admin with a random PIN and prints it once to the log. The admin should
 * change it via "reset PIN" right after the first login. Also sets the language a hosted business registered with
 * (change add-registration-and-trial, design D7). On a shared hosted backend this runs for each business after its
 * migration, with the language from its registry file, and the PIN line names the business, so that tenant.sh create
 * finds it (change share-hosted-backend, design D5).
 */
@Component
public class InitialAdminSeeder implements ApplicationRunner, BusinessStartup {

	static final String USERNAME = "admin";

	private static final Logger log = LoggerFactory.getLogger(InitialAdminSeeder.class);

	private final StaffRepository staff;

	private final PinService pins;

	private final SettingsService settings;

	private final String initialLanguage;

	private final CurrentBusiness current;

	public InitialAdminSeeder(StaffRepository staff, PinService pins, SettingsService settings,
			String initialLanguage) {
		this(staff, pins, settings, initialLanguage, CurrentBusiness.single(""));
	}

	@Autowired
	public InitialAdminSeeder(StaffRepository staff, PinService pins, SettingsService settings,
			@Value("${pos.initial-language}") String initialLanguage, CurrentBusiness current) {
		this.staff = staff;
		this.pins = pins;
		this.settings = settings;
		this.initialLanguage = initialLanguage;
		this.current = current;
	}

	@Override
	public void run(ApplicationArguments args) {
		if (current.multiBusiness()) {
			return; // each business is seeded after its migration
		}
		String pin = seed(initialLanguage);
		if (pin != null) {
			log.warn("""

				==========================================================
				 First admin created. Username: {}  One-time PIN: {}
				 Log in and set a new PIN. This PIN is not shown again.
				==========================================================""", USERNAME, pin);
		}
	}

	@Override
	public void businessStarted(String code, String language) {
		String pin = seed(language);
		if (pin != null) {
			log.warn("Business {}: first admin created. Username: {}  One-time PIN: {}  Log in and set a new PIN. "
					+ "This PIN is not shown again.", code, USERNAME, pin);
		}
	}

	/** Creates the first admin on a database without staff and returns its one-time PIN; null if staff exists. */
	private String seed(String language) {
		if (!staff.findAll().isEmpty()) {
			return null;
		}
		if (language != null && !language.isBlank()) {
			settings.initializeLanguage(Language.fromCode(language));
		}
		String pin = String.format("%06d", new SecureRandom().nextInt(1_000_000));
		staff.insert(USERNAME, "Administrator", Role.ADMIN, pins.hash(pin));
		return pin;
	}

}
