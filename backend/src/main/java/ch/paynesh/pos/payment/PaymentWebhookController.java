package ch.paynesh.pos.payment;

import java.util.LinkedHashSet;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.guest.GuestOrderService;
import io.swagger.v3.oas.annotations.Hidden;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Payment notifications from Payrexx, without login (spec online-payment, "Verified payment notifications"; change
 * self-ordering, design D4). A notification is only a hint: it names a gateway or an order, and the payment's status
 * is then fetched from the provider with the installation's credentials. Anything that cannot be matched or confirmed
 * answers 200 and changes nothing, so the provider does not retry garbage forever.
 */
@RestController
@RequestMapping("/payments/webhook")
@Hidden
public class PaymentWebhookController {

	private static final Logger log = LoggerFactory.getLogger(PaymentWebhookController.class);

	private static final Pattern ID = Pattern.compile("\\d{1,18}");

	private final GuestOrderService orders;

	private final JsonMapper json;

	public PaymentWebhookController(GuestOrderService orders, JsonMapper json) {
		this.orders = orders;
		this.json = json;
	}

	/** Payrexx posts the transaction as JSON or as form fields such as {@code transaction[invoice][paymentRequestId]}. */
	@PostMapping("/payrexx")
	public ResponseEntity<Void> payrexx(@RequestBody(required = false) String body,
			@RequestParam Map<String, String> form) {
		Set<String> gateways = new LinkedHashSet<>();
		Set<String> references = new LinkedHashSet<>();
		form.forEach((key, value) -> {
			String k = key.replace("][", ".").replace("[", ".").replace("]", "");
			collect(k, value, gateways, references);
		});
		if (body != null && body.stripLeading().startsWith("{")) {
			try {
				JsonNode transaction = json.readTree(body).path("transaction");
				collect("transaction.invoice.paymentRequestId",
						transaction.path("invoice").path("paymentRequestId").asString(""), gateways, references);
				collect("transaction.invoice.referenceId",
						transaction.path("invoice").path("referenceId").asString(""), gateways, references);
				collect("transaction.referenceId", transaction.path("referenceId").asString(""), gateways,
						references);
			}
			catch (RuntimeException ex) {
				log.debug("Payrexx notification with unreadable body ignored");
			}
		}
		for (String gateway : gateways) {
			orders.notified(PayrexxProvider.KEY, gateway);
		}
		for (String reference : references) {
			orders.notifiedReference(PayrexxProvider.KEY, Long.parseLong(reference));
		}
		return ResponseEntity.ok().build();
	}

	private static void collect(String key, String value, Set<String> gateways, Set<String> references) {
		if (value == null || !ID.matcher(value.trim()).matches()) {
			return;
		}
		switch (key) {
			case "transaction.invoice.paymentRequestId" -> gateways.add(value.trim());
			case "transaction.invoice.referenceId", "transaction.referenceId" -> references.add(value.trim());
			default -> {
			}
		}
	}

}
