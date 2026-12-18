package ch.paynesh.pos.tenant;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.NoSuchFileException;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import java.util.regex.Pattern;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.SmartLifecycle;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The businesses of the shared backend (design D4), read from {@code pos.tenants-file}, which {@code tenant.sh generate}
 * writes. The file is read at start and checked every {@link #POLL_SECONDS} seconds; when its content changed, added
 * businesses are loaded, removed ones dropped, and changed ones (e.g. a new password) reloaded through
 * {@link TenantLifecycle}. A file that cannot be read or parsed is logged and ignored: the last good state stays.
 *
 * <pre>
 * {"businesses": [{"code": "baeren", "dbUrl": "jdbc:postgresql://db:5432/pos_baeren", "dbUser": "pos_baeren",
 *                  "dbPassword": "…", "initialLanguage": "de"}]}
 * </pre>
 */
public class TenantRegistry implements SmartLifecycle {

	static final long POLL_SECONDS = 5;

	private static final Pattern CODE = Pattern.compile("[a-z][a-z0-9-]{2,29}");

	private static final Logger log = LoggerFactory.getLogger(TenantRegistry.class);

	/** One business of the file. {@code initialLanguage} may be empty. */
	public record Entry(String code, String dbUrl, String dbUser, String dbPassword, String initialLanguage) {

		@Override
		public String toString() {
			return "Entry[" + code + ", " + dbUrl + ", " + dbUser + "]"; // never the password
		}

	}

	private final Path file;

	private final TenantLifecycle lifecycle;

	private final JsonMapper json = JsonMapper.builder().build();

	private Map<String, Entry> current = Map.of();

	private byte[] lastHash;

	private ScheduledExecutorService poller;

	public TenantRegistry(Path file, TenantLifecycle lifecycle) {
		this.file = file;
		this.lifecycle = lifecycle;
	}

	/** The businesses of the last good file content. */
	public synchronized Map<String, Entry> entries() {
		return current;
	}

	/**
	 * Reads the file and applies what changed since the last good content. Unchanged content does nothing; a missing or
	 * malformed file is logged and keeps the last good state.
	 */
	public synchronized void reload() {
		byte[] content;
		try {
			content = Files.readAllBytes(file);
		}
		catch (NoSuchFileException ex) {
			content = null;
		}
		catch (IOException ex) {
			log.error("Cannot read the business registry {}; keeping the {} loaded business(es)", file, current.size(),
					ex);
			return;
		}
		byte[] hash = content == null ? new byte[0] : sha256(content);
		if (Arrays.equals(hash, lastHash)) {
			return;
		}
		lastHash = hash;
		Map<String, Entry> next;
		if (content == null) {
			log.warn("Business registry {} does not exist; serving no business", file);
			next = Map.of();
		}
		else {
			try {
				next = parse(content);
			}
			catch (RuntimeException ex) {
				log.error("Business registry {} is invalid ({}); keeping the {} loaded business(es)", file,
						ex.getMessage(), current.size());
				return;
			}
		}
		apply(next);
	}

	private void apply(Map<String, Entry> next) {
		List<String> removed = new ArrayList<>();
		List<Entry> added = new ArrayList<>();
		for (var old : current.values()) {
			Entry now = next.get(old.code());
			if (now == null || !now.equals(old)) {
				removed.add(old.code());
			}
		}
		for (var now : next.values()) {
			if (!now.equals(current.get(now.code()))) {
				added.add(now);
			}
		}
		current = Map.copyOf(next);
		removed.forEach(lifecycle::remove);
		added.forEach(lifecycle::add);
		if (!removed.isEmpty() || !added.isEmpty()) {
			log.info("Business registry changed: {} business(es), {} removed or reloaded, {} added or reloaded",
					next.size(), removed.size(), added.size());
		}
	}

	Map<String, Entry> parse(byte[] content) {
		JsonNode root = json.readTree(content);
		JsonNode list = root.path("businesses");
		if (!list.isArray()) {
			throw new IllegalArgumentException("\"businesses\" must be an array");
		}
		Map<String, Entry> entries = new LinkedHashMap<>();
		for (JsonNode node : list) {
			String code = required(node, "code");
			if (!CODE.matcher(code).matches()) {
				throw new IllegalArgumentException("invalid business code '" + code + "'");
			}
			var entry = new Entry(code, required(node, "dbUrl"), required(node, "dbUser"), required(node, "dbPassword"),
					node.path("initialLanguage").asString(""));
			if (entries.put(code, entry) != null) {
				throw new IllegalArgumentException("business '" + code + "' is listed twice");
			}
		}
		return entries;
	}

	private static String required(JsonNode node, String field) {
		String value = node.path(field).asString("");
		if (value.isBlank()) {
			throw new IllegalArgumentException("a business has no \"" + field + "\"");
		}
		return value;
	}

	private static byte[] sha256(byte[] content) {
		try {
			return MessageDigest.getInstance("SHA-256").digest(content);
		}
		catch (NoSuchAlgorithmException ex) {
			throw new IllegalStateException(ex);
		}
	}

	/** Reads the file and starts polling it, after all beans exist, so the start-up work of a business can use them. */
	@Override
	public synchronized void start() {
		reload();
		poller = Executors.newSingleThreadScheduledExecutor(Thread.ofPlatform().daemon().name("tenant-registry").factory());
		poller.scheduleWithFixedDelay(this::reloadSafely, POLL_SECONDS, POLL_SECONDS, TimeUnit.SECONDS);
	}

	private void reloadSafely() {
		try {
			reload();
		}
		catch (RuntimeException ex) {
			log.error("Reloading the business registry failed", ex);
		}
	}

	@Override
	public synchronized void stop() {
		if (poller != null) {
			poller.shutdownNow();
			poller = null;
		}
	}

	@Override
	public synchronized boolean isRunning() {
		return poller != null;
	}

}
