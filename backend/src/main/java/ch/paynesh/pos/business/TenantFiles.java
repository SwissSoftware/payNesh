package ch.paynesh.pos.business;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.regex.Pattern;
import java.util.stream.Stream;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Reads the business registry {@code tenants/<code>.env} that tenant.sh and signup.sh write (change
 * share-hosted-backend, design D3). Only {@code POS_TENANT_STATE}, {@code POS_DB_PASSWORD} and
 * {@code POS_INITIAL_LANGUAGE} are used; the role and database are {@code pos_<code>}, as {@code role_of} in lib.sh.
 */
final class TenantFiles {

	/** Same rule as {@code valid_code} in tenant.sh; the code becomes part of paths and database names. */
	static final Pattern CODE = Pattern.compile("[a-z][a-z0-9-]{2,29}");

	private static final Logger log = LoggerFactory.getLogger(TenantFiles.class);

	private TenantFiles() {
	}

	/** One business of the registry. */
	record Tenant(String code, BusinessState state, String dbPassword, String initialLanguage) {

		/** Database and role name, e.g. {@code pos_cafe_linde} for {@code cafe-linde}. */
		String role() {
			return roleOf(code);
		}

		@Override
		public String toString() {
			return "Tenant[" + code + ", " + state.value() + "]"; // never the password
		}

	}

	static String roleOf(String code) {
		return "pos_" + code.replace('-', '_');
	}

	/** All valid businesses in {@code dir}, by code. Invalid files are skipped with a warning. */
	static Map<String, Tenant> read(Path dir) {
		if (!Files.isDirectory(dir)) {
			throw new UncheckedIOException(new IOException("Business registry " + dir + " is not a directory"));
		}
		Map<String, Tenant> tenants = new TreeMap<>();
		List<Path> files;
		try (Stream<Path> list = Files.list(dir)) {
			files = list.filter(p -> p.getFileName().toString().endsWith(".env")).sorted().toList();
		}
		catch (IOException ex) {
			throw new UncheckedIOException("Cannot read the business registry " + dir, ex);
		}
		for (Path file : files) {
			String name = file.getFileName().toString();
			String code = name.substring(0, name.length() - ".env".length());
			if (!CODE.matcher(code).matches()) {
				log.warn("Ignoring {}: not a valid business code", name);
				continue;
			}
			try {
				parse(code, Files.readAllLines(file, StandardCharsets.UTF_8)).ifPresent(t -> tenants.put(code, t));
			}
			catch (IOException ex) {
				log.warn("Ignoring {}: cannot be read ({})", name, ex.getMessage());
			}
		}
		return tenants;
	}

	static java.util.Optional<Tenant> parse(String code, List<String> lines) {
		Map<String, String> values = values(lines);
		String password = values.getOrDefault("POS_DB_PASSWORD", "");
		if (password.isEmpty()) {
			log.warn("Ignoring business {}: POS_DB_PASSWORD is missing", code);
			return java.util.Optional.empty();
		}
		BusinessState state = BusinessState.of(values.getOrDefault("POS_TENANT_STATE", ""));
		if (state == BusinessState.UNKNOWN) {
			log.warn("Business {} has an unknown state '{}' and is not served", code, values.get("POS_TENANT_STATE"));
		}
		return java.util.Optional
			.of(new Tenant(code, state, password, values.getOrDefault("POS_INITIAL_LANGUAGE", "")));
	}

	/** KEY=value lines; the last one wins and surrounding double quotes go, like {@code envval} in lib.sh. */
	private static Map<String, String> values(List<String> lines) {
		Map<String, String> values = new HashMap<>();
		for (String line : lines) {
			int eq = line.indexOf('=');
			if (line.isBlank() || line.startsWith("#") || eq <= 0) {
				continue;
			}
			String value = line.substring(eq + 1);
			if (value.length() >= 2 && value.startsWith("\"") && value.endsWith("\"")) {
				value = value.substring(1, value.length() - 1);
			}
			values.put(line.substring(0, eq).trim(), value);
		}
		return values;
	}

}
