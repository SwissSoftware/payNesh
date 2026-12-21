package ch.paynesh.pos.common;

import java.security.SecureRandom;
import java.util.Base64;

/** Random 128-bit tokens, base64url without padding (22 characters), e.g. for QR codes and guest orders. */
public final class RandomTokens {

	private static final SecureRandom RANDOM = new SecureRandom();

	private RandomTokens() {
	}

	public static String next() {
		byte[] bytes = new byte[16];
		RANDOM.nextBytes(bytes);
		return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
	}

}
