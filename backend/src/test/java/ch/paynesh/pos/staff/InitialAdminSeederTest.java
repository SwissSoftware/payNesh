package ch.paynesh.pos.staff;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.file.Path;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.IntegrationTest;
import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.Tenants;

@ExtendWith(OutputCaptureExtension.class)
class InitialAdminSeederTest extends IntegrationTest {

	@Autowired
	InitialAdminSeeder seeder;

	@Autowired
	Tenants tenants;

	@Test
	void createsFirstAdminWithLoggedOneTimePin(CapturedOutput output) throws Exception {
		seeder.start(tenants.current());

		var admin = staffRepository.findByUsername("admin").orElseThrow();
		assertThat(admin.role()).isEqualTo(Role.ADMIN);
		// The pattern deploy/cloud/tenant.sh reads the PIN with.
		var matcher = Pattern.compile("One-time PIN: (\\d{6})").matcher(output.getOut());
		assertThat(matcher.find()).isTrue();
		login("admin", matcher.group(1));
	}

	/** The PIN line names the business, so tenant.sh finds it in the log of a shared backend (design D5). */
	@Test
	void namesTheBusinessInThePinLine(CapturedOutput output) throws Exception {
		seeder.start(new Tenant("baeren", Path.of("target/test-images"), ""));

		var matcher = Pattern.compile("Business: baeren  Username: admin  One-time PIN: (\\d{6})")
			.matcher(output.getOut());
		assertThat(matcher.find()).isTrue();
		login("admin", matcher.group(1));
	}

	/** Spec self-registration, "Language of the registration": French default terms for a French registration. */
	@Test
	void setsTheInitialLanguageWithItsTermsOnAnEmptyDatabase() {
		seeder.start(new Tenant("", Path.of("target/test-images"), "fr"));

		var settings = settingsService.get();
		assertThat(settings.language()).isEqualTo(Language.FR);
		assertThat(settings.terms()).isEqualTo(settings.template().terms(Language.FR));
	}

	@Test
	void keepsTheLanguageOfAnExistingInstallation() {
		createStaff("boss", Role.ADMIN, "1111");
		var before = settingsService.get();

		seeder.start(new Tenant("", Path.of("target/test-images"), "fr"));

		assertThat(settingsService.get()).isEqualTo(before);
		assertThat(staffRepository.findAll()).hasSize(1);
	}

	@Test
	void doesNothingWhenStaffExists() {
		createStaff("boss", Role.ADMIN, "1111");
		seeder.start(tenants.current());
		assertThat(staffRepository.findAll()).hasSize(1);
	}

}
