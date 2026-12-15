package ch.paynesh.pos.staff;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.junit.jupiter.api.extension.ExtendWith;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.IntegrationTest;

@ExtendWith(OutputCaptureExtension.class)
class InitialAdminSeederTest extends IntegrationTest {

	@Autowired
	InitialAdminSeeder seeder;

	@Test
	void createsFirstAdminWithLoggedOneTimePin(CapturedOutput output) throws Exception {
		seeder.run(new DefaultApplicationArguments());

		var admin = staffRepository.findByUsername("admin").orElseThrow();
		assertThat(admin.role()).isEqualTo(Role.ADMIN);
		var matcher = java.util.regex.Pattern.compile("One-time PIN: (\\d{6})").matcher(output.getOut());
		assertThat(matcher.find()).isTrue();
		login("admin", matcher.group(1));
	}

	/** Spec self-registration, "Language of the registration": French default terms for a French registration. */
	@Test
	void setsTheInitialLanguageWithItsTermsOnAnEmptyDatabase() {
		new InitialAdminSeeder(staffRepository, pinService, settingsService, "fr").run(new DefaultApplicationArguments());

		var settings = settingsService.get();
		assertThat(settings.language()).isEqualTo(Language.FR);
		assertThat(settings.terms()).isEqualTo(settings.template().terms(Language.FR));
	}

	@Test
	void keepsTheLanguageOfAnExistingInstallation() {
		createStaff("boss", Role.ADMIN, "1111");
		var before = settingsService.get();

		new InitialAdminSeeder(staffRepository, pinService, settingsService, "fr").run(new DefaultApplicationArguments());

		assertThat(settingsService.get()).isEqualTo(before);
		assertThat(staffRepository.findAll()).hasSize(1);
	}

	@Test
	void doesNothingWhenStaffExists() {
		createStaff("boss", Role.ADMIN, "1111");
		seeder.run(new DefaultApplicationArguments());
		assertThat(staffRepository.findAll()).hasSize(1);
	}

}
