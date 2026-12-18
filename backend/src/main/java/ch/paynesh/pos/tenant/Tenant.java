package ch.paynesh.pos.tenant;

import java.nio.file.Path;
import java.util.Objects;

/**
 * One business served by this backend (change shared-backend-for-hosted-businesses, design D3): its code, its image
 * directory, and the language it registered with. In single mode there is exactly one, built from
 * {@code pos.business-code}, {@code pos.image-dir}, and {@code pos.initial-language}.
 *
 * @param code the business code, e.g. {@code baeren}; empty for an on-site installation
 * @param imageDir directory of the menu images; logos are in its {@code logos} subdirectory
 * @param initialLanguage language code for a new installation, or empty for the default
 */
public record Tenant(String code, Path imageDir, String initialLanguage) {

	public Tenant {
		code = code == null ? "" : code.trim();
		Objects.requireNonNull(imageDir, "imageDir");
		initialLanguage = initialLanguage == null ? "" : initialLanguage.trim();
	}

}
