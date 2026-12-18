package ch.paynesh.pos.settings;

import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Optional;
import java.util.function.Supplier;
import java.util.regex.Pattern;

import javax.imageio.ImageIO;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.ImageFiles;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Stores the company logo as lossless PNG (longer edge at most 1200 px, transparency kept) under a content-hash file
 * name in the {@code logos} subdirectory of the current business's image directory (change add-business-logo, design D1;
 * shared-backend-for-hosted-businesses, design D8). Files are never deleted
 * automatically, because issued invoices and stored print jobs reference them (design D4).
 */
@Component
public class LogoStore {

	static final int MAX_EDGE_PX = 1200;

	private static final Pattern REF = Pattern.compile("[0-9a-f]{32}\\.png");

	private final Supplier<Path> dir;

	@Autowired
	public LogoStore(Tenants tenants) {
		this.dir = () -> tenants.current().imageDir().resolve("logos");
	}

	/** A store below a fixed image directory, e.g. for tests. */
	public LogoStore(Path imageDir) {
		Path fixed = imageDir.toAbsolutePath().resolve("logos");
		this.dir = () -> fixed;
	}

	/** Validates, converts, and stores the logo. Returns its reference (file name). */
	public String store(byte[] upload) {
		BufferedImage image = ImageFiles.validateAndDecode(upload);
		byte[] png = encodePng(ImageFiles.resize(image, MAX_EDGE_PX));
		String ref = ImageFiles.contentName(png, "png");
		Path target = dir.get();
		try {
			Files.createDirectories(target);
		}
		catch (IOException ex) {
			throw new UncheckedIOException("Cannot create logo directory " + target, ex);
		}
		ImageFiles.writeOnce(target, ref, png);
		return ref;
	}

	public static boolean isValidRef(String ref) {
		return ref != null && REF.matcher(ref).matches();
	}

	public Optional<Path> find(String ref) {
		if (!isValidRef(ref)) {
			return Optional.empty();
		}
		Path path = dir.get().resolve(ref);
		return Files.isRegularFile(path) ? Optional.of(path) : Optional.empty();
	}

	/** The PNG bytes, or empty if the reference is invalid or the file is missing or unreadable. */
	public Optional<byte[]> read(String ref) {
		return find(ref).flatMap(path -> {
			try {
				return Optional.of(Files.readAllBytes(path));
			}
			catch (IOException ex) {
				return Optional.empty();
			}
		});
	}

	/** Deletes a logo file. Not used by the application flow (design D4); for manual or test cleanup. */
	public void delete(String ref) {
		find(ref).ifPresent(path -> {
			try {
				Files.deleteIfExists(path);
			}
			catch (IOException ex) {
				throw new UncheckedIOException(ex);
			}
		});
	}

	private static byte[] encodePng(BufferedImage image) {
		try (var out = new ByteArrayOutputStream()) {
			ImageIO.write(image, "png", out);
			return out.toByteArray();
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

}
