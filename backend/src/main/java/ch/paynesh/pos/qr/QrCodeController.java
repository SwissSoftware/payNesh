package ch.paynesh.pos.qr;

import java.util.List;

import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import ch.paynesh.pos.business.CurrentBusiness;
import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.common.PdfDownloads;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.guest.GuestRepository;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.Settings;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.table.TableRepository;
import ch.paynesh.pos.table.TableService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * QR code cards and table QR tokens (spec table-management, "Table QR codes PDF", "Regenerate a table's QR code";
 * spec self-ordering, "Business QR code"; change self-ordering, design D8). The QR URL uses the host the admin
 * downloads from, so it matches the tenant's address.
 */
@RestController
@Tag(name = "Admin: self-ordering QR codes")
public class QrCodeController {

	private final SettingsService settings;

	private final TableService tableService;

	private final TableRepository tables;

	private final GuestRepository guests;

	private final Texts texts;

	private final CurrentBusiness business;

	public QrCodeController(SettingsService settings, TableService tableService, TableRepository tables,
			GuestRepository guests, Texts texts, CurrentBusiness business) {
	public QrCodeController(SettingsService settings, TableService tableService, TableRepository tables,
			GuestRepository guests, Texts texts) {
		this.settings = settings;
		this.tableService = tableService;
		this.tables = tables;
		this.guests = guests;
		this.texts = texts;
		this.business = business;
	}

	@GetMapping("/admin/tables/qr-codes.pdf")
	@Operation(summary = "QR code cards of all active tables (PDF)",
			description = "A4, six cards per page, sorted like the waiter table list. Needs tables and self-ordering.")
	public ResponseEntity<byte[]> tableCards() {
		settings.require(Feature.TABLES);
		settings.require(Feature.SELF_ORDERING);
		Settings s = settings.get();
		Language language = s.language();
		var tokens = tables.qrTokens();
		List<QrCardPdf.Card> cards = tableService.active()
			.stream()
			.map(t -> new QrCardPdf.Card(orderUrl(tokens.get(t.id())), texts.get(language, "qr.table", t.number()),
					t.name(), settings.businessName(s), texts.get(language, "qr.tableInstruction")))
			.toList();
		return PdfDownloads.of(QrCardPdf.render(cards), texts.get(language, "qr.tablesFileName"));
	}

	@PostMapping("/admin/tables/{id}/qr-token")
	@Operation(summary = "Give a table a new QR code",
			description = "The old QR code stops allowing orders at once; orders waiting for payment keep their "
					+ "table. Needs tables and self-ordering.")
	public ResponseEntity<Void> regenerate(@PathVariable long id) {
		settings.require(Feature.TABLES);
		settings.require(Feature.SELF_ORDERING);
		if (!tables.regenerateQrToken(id)) {
			throw ApiException.notFound("table");
		}
		return ResponseEntity.noContent().build();
	}

	@GetMapping("/admin/self-ordering/qr-code.pdf")
	@Operation(summary = "The business QR code card for pickup at the counter (PDF)",
			description = "Only while tables are off; with tables, guests order through the table QR codes.")
	public ResponseEntity<byte[]> counterCard() {
		settings.require(Feature.SELF_ORDERING);
		if (settings.enabled(Feature.TABLES)) {
			throw ApiException.conflict("error.selfOrdering.tablesOn");
		}
		Settings s = settings.get();
		Language language = s.language();
		String name = settings.businessName(s);
		var card = new QrCardPdf.Card(orderUrl(guests.businessToken()), name, null, name,
				texts.get(language, "qr.counterInstruction"));
		return PdfDownloads.of(QrCardPdf.render(List.of(card)), texts.get(language, "qr.counterFileName"));
	}

	public record MonitorView(String url) {
	}

	@GetMapping("/admin/self-ordering/monitor")
	@Operation(summary = "Address of the ordering monitor",
			description = "The guest ordering page in monitor mode for a screen in the shop; only while tables are "
					+ "off (spec self-ordering, \"Ordering monitor\").")
	public MonitorView monitor() {
		settings.require(Feature.SELF_ORDERING);
		if (settings.enabled(Feature.TABLES)) {
			throw ApiException.conflict("error.selfOrdering.tablesOn");
		}
		return new MonitorView(ServletUriComponentsBuilder.fromCurrentContextPath()
			.replacePath("/order/")
			.queryParam("t", guests.businessToken())
			.queryParam("monitor", "1")
			.build()
			.toUriString());
	}

	private static String orderUrl(String token) {
		return ServletUriComponentsBuilder.fromCurrentContextPath()
			.replacePath("/order/")
			.queryParam("t", token)
			.build()
			.toUriString();
	}

	private String businessName(Settings s) {
		return s.businessName() != null && !s.businessName().isBlank() ? s.businessName() : business.code();
	}

	private static ResponseEntity<byte[]> pdf(byte[] content, String fileName) {
		return ResponseEntity.ok()
			.contentType(MediaType.APPLICATION_PDF)
			.cacheControl(CacheControl.noStore())
			.header(HttpHeaders.CONTENT_DISPOSITION,
					ContentDisposition.attachment().filename(fileName, java.nio.charset.StandardCharsets.UTF_8)
						.build()
						.toString())
			.body(content);
	}

}
