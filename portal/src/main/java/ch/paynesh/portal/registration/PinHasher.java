package ch.paynesh.portal.registration;

import org.springframework.security.crypto.argon2.Argon2PasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * Hashes the admin PIN like {@code PinService} in backend/ (design D4), so the installation accepts it. Both projects
 * test the same {@code pin-hash-vector.properties}.
 */
@Component
class PinHasher {

	private final Argon2PasswordEncoder encoder = Argon2PasswordEncoder.defaultsForSpringSecurity_v5_8();

	static boolean validFormat(String pin) {
		return pin != null && pin.matches("[0-9]{6,8}");
	}

	String hash(String pin) {
		return encoder.encode(pin);
	}

	boolean matches(String pin, String hash) {
		return encoder.matches(pin, hash);
	}

}
