package ch.paynesh.pos.tenant;

import java.nio.file.Path;

/** Businesses for tests of per-business state. */
public final class TenantTesting {

	private TenantTesting() {
	}

	public static Tenant tenant(String code, Path imageRoot) {
		return new Tenant(code, imageRoot.resolve(code), "");
	}

	public static Tenant tenant(String code) {
		return tenant(code, Path.of("target/tenant-tests"));
	}

}
