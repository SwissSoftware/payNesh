package ch.paynesh.pos.settings;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.business.CurrentBusiness;
import io.swagger.v3.oas.annotations.Operation;
import ch.paynesh.pos.business.CurrentBusiness;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import ch.paynesh.pos.business.CurrentBusiness;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * The business name and language without login, so the app can confirm a business code before connecting (spec
 * hosted-installations, "Business name for the app"; change cloud-hosting, design D6). Answers nothing else.
 */
@RestController
@Tag(name = "Installation")
public class InstallationController {

	private final SettingsService settings;

	private final CurrentBusiness business;

	public InstallationController(SettingsService settings, CurrentBusiness business) {
		this.settings = settings;
		this.business = business;
	}

	/** {@code language} lets the app show the login screen in the business language (design D8). */
	public record InstallationView(String businessName, Language language) {
	}

	@GetMapping("/installation")
	@SecurityRequirements
	@Operation(summary = "The business name and language of this installation, without login",
			description = "The business name from the settings; while none is set, the business code of a hosted "
					+ "installation, else an empty string. The language is the business language (en, de, fr, it, es).")
	public InstallationView installation() {
		Settings s = settings.get();
		String name = s.businessName();
		return new InstallationView(name != null && !name.isBlank() ? name : business.code(), s.language());
	}

}
