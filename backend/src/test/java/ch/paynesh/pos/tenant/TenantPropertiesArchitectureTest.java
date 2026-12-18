package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.regex.Pattern;
import java.util.stream.Stream;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

/**
 * Only the tenant setup reads the properties of the one business of single mode (design D3, task 3.3); everything else
 * asks {@link Tenants#current()}, so it works for every business of a shared backend.
 */
class TenantPropertiesArchitectureTest {

	static final Path MAIN = Path.of("src/main/java");

	static final Path TENANT_PACKAGE = MAIN.resolve("ch/paynesh/pos/tenant");

	private static final Pattern READ = Pattern.compile("pos\\.(business-code|image-dir|initial-language)\\b");

	/** Files outside the tenant package that mention one of the properties outside comments. */
	static List<String> offenders(Path root, Path allowed) throws IOException {
		try (Stream<Path> files = Files.walk(root)) {
			return files.filter(p -> p.toString().endsWith(".java"))
				.filter(p -> !p.startsWith(allowed))
				.filter(p -> READ.matcher(withoutComments(read(p))).find())
				.map(p -> root.relativize(p).toString())
				.sorted()
				.toList();
		}
	}

	private static String read(Path file) {
		try {
			return Files.readString(file);
		}
		catch (IOException ex) {
			throw new java.io.UncheckedIOException(ex);
		}
	}

	private static String withoutComments(String source) {
		return source.replaceAll("(?s)/\\*.*?\\*/", "").replaceAll("//[^\\n]*", "");
	}

	@Test
	void noProductionClassOutsideTheTenantSetupReadsTheBusinessProperties() throws IOException {
		assertThat(offenders(MAIN, TENANT_PACKAGE)).isEmpty();
	}

	@Test
	void aReadOfOneOfThePropertiesIsFound(@TempDir Path root) throws IOException {
		Path pkg = Files.createDirectories(root.resolve("ch/paynesh/pos/menu"));
		Files.writeString(pkg.resolve("Ok.java"), """
				/** Stores files in {@code ${pos.image-dir}}. */
				class Ok {
					// pos.business-code is read by the tenant setup
				}""");
		Files.writeString(pkg.resolve("Bad.java"), """
				class Bad {
					Bad(@org.springframework.beans.factory.annotation.Value("${pos.image-dir}") java.nio.file.Path dir) {
					}
				}""");
		Files.writeString(pkg.resolve("AlsoBad.java"), """
				class AlsoBad {
					String code(org.springframework.core.env.Environment env) {
						return env.getProperty("pos.business-code");
					}
				}""");

		assertThat(offenders(root, root.resolve("ch/paynesh/pos/tenant"))).containsExactly(
				"ch/paynesh/pos/menu/AlsoBad.java", "ch/paynesh/pos/menu/Bad.java");
	}

}
