package ch.paynesh.pos.payment;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Map;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Payrexx REST API without SDK (change self-ordering, design D3): Gateway create and retrieve, and the signature check
 * for credentials. Every request carries {@code instance} in the query and {@code ApiSignature}, the Base64 HMAC-SHA256
 * of the form-encoded parameters (as PHP's {@code http_build_query} writes them) with the API secret.
 */
@Component
public class PayrexxProvider implements PaymentProvider {

	public static final String KEY = "payrexx";

	/** Card brands offered with card payment; TWINT is added only for CHF (spec online-payment, "Payment methods"). */
	static final List<String> CARD_BRANDS = List.of("visa", "mastercard");

	private static final Duration TIMEOUT = Duration.ofSeconds(10);

	private final HttpClient http;

	private final String baseUrl;

	private final JsonMapper json;

	public PayrexxProvider(@Value("${pos.payment.payrexx.base-url:https://api.payrexx.com/v1.0/}") String baseUrl,
			JsonMapper json) {
		this.http = HttpClient.newBuilder().connectTimeout(TIMEOUT).build();
		this.baseUrl = baseUrl.endsWith("/") ? baseUrl : baseUrl + "/";
		this.json = json;
	}

	@Override
	public String key() {
		return KEY;
	}

	@Override
	public ProviderSession create(Credentials credentials, PaymentRequest request) {
		List<Map.Entry<String, String>> params = new ArrayList<>();
		params.add(Map.entry("amount", Long.toString(request.amountRappen())));
		params.add(Map.entry("currency", request.currency()));
		params.add(Map.entry("referenceId", request.referenceId()));
		params.add(Map.entry("purpose", request.purpose()));
		params.add(Map.entry("successRedirectUrl", request.redirects().success()));
		params.add(Map.entry("failedRedirectUrl", request.redirects().failed()));
		params.add(Map.entry("cancelRedirectUrl", request.redirects().cancel()));
		params.add(Map.entry("validity", Long.toString(request.validity().toMinutes())));
		// Immediate capture (spec online-payment, "Immediate capture").
		params.add(Map.entry("preAuthorization", "0"));
		params.add(Map.entry("reservation", "0"));
		params.add(Map.entry("skipResultPage", "1"));
		int i = 0;
		if (request.methods().contains(PaymentMethod.TWINT)) {
			params.add(Map.entry("pm[" + i++ + "]", "twint"));
		}
		if (request.methods().contains(PaymentMethod.CARD)) {
			for (String brand : CARD_BRANDS) {
				params.add(Map.entry("pm[" + i++ + "]", brand));
			}
		}
		String body = signed(params, credentials.secret());
		JsonNode gateway = call(HttpRequest.newBuilder(URI.create(uri("Gateway/", credentials)))
			.header("Content-Type", "application/x-www-form-urlencoded")
			.POST(HttpRequest.BodyPublishers.ofString(body)), "create a gateway");
		String id = gateway.path("id").asString("");
		String link = gateway.path("link").asString("");
		if (id.isEmpty() || link.isEmpty()) {
			throw new PaymentProviderException("Payrexx answered without gateway id or link", false);
		}
		return new ProviderSession(id, link);
	}

	@Override
	public ProviderPayment fetch(Credentials credentials, String providerRef) {
		if (!providerRef.matches("[0-9]{1,18}")) {
			throw new PaymentProviderException("Not a Payrexx gateway id", false);
		}
		URI uri = URI.create(uri("Gateway/" + providerRef + "/", credentials) + "&" + signed(List.of(),
				credentials.secret()));
		JsonNode gateway = call(HttpRequest.newBuilder(uri).GET(), "retrieve a gateway");
		return new ProviderPayment(providerRef, status(gateway), capturedOrRequested(gateway),
				gateway.path("currency").asString(""));
	}

	@Override
	public void verifyCredentials(Credentials credentials) {
		URI uri = URI.create(uri("SignatureCheck/", credentials) + "&" + signed(List.of(), credentials.secret()));
		call(HttpRequest.newBuilder(uri).GET(), "check the signature");
	}

	// --- helpers

	/**
	 * Gateway status to payment status. {@code confirmed} is a captured payment; {@code authorized} and
	 * {@code reserved} do not occur with immediate capture and are treated as not captured.
	 */
	static PaymentStatus status(JsonNode gateway) {
		return switch (gateway.path("status").asString("")) {
			case "confirmed" -> PaymentStatus.CAPTURED;
			case "declined", "error" -> PaymentStatus.FAILED;
			case "cancelled" -> PaymentStatus.CANCELLED;
			case "expired" -> PaymentStatus.EXPIRED;
			default -> PaymentStatus.OPEN;
		};
	}

	/** The sum of the confirmed transactions if there are any, else the gateway amount. */
	static long capturedOrRequested(JsonNode gateway) {
		long captured = 0;
		boolean any = false;
		for (JsonNode invoice : gateway.path("invoices")) {
			for (JsonNode transaction : invoice.path("transactions")) {
				if ("confirmed".equals(transaction.path("status").asString(""))) {
					captured += transaction.path("amount").asLong(0);
					any = true;
				}
			}
		}
		return any ? captured : gateway.path("amount").asLong(0);
	}

	private String uri(String path, Credentials credentials) {
		return baseUrl + path + "?instance=" + encode(credentials.instance());
	}

	/** The first element of {@code data} of a successful answer. */
	private JsonNode call(HttpRequest.Builder request, String what) {
		HttpResponse<String> response;
		try {
			response = http.send(request.timeout(TIMEOUT).header("Accept", "application/json").build(),
					HttpResponse.BodyHandlers.ofString());
		}
		catch (IOException ex) {
			throw new PaymentProviderException("Payrexx could not be reached to " + what, false, ex);
		}
		catch (InterruptedException ex) {
			Thread.currentThread().interrupt();
			throw new PaymentProviderException("Interrupted while calling Payrexx", false, ex);
		}
		JsonNode answer;
		try {
			answer = json.readTree(response.body());
		}
		catch (RuntimeException ex) {
			throw new PaymentProviderException(
					"Payrexx answered " + response.statusCode() + " without JSON to " + what, false, ex);
		}
		boolean ok = response.statusCode() / 100 == 2 && "success".equals(answer.path("status").asString(""));
		if (!ok) {
			boolean rejected = response.statusCode() == 401 || response.statusCode() == 403
					|| answer.path("message").asString("").toLowerCase().matches(".*(signature|instance|api ?key).*");
			throw new PaymentProviderException("Payrexx refused to " + what + ": " + response.statusCode() + " "
					+ answer.path("message").asString(""), rejected);
		}
		JsonNode data = answer.path("data");
		return data.isArray() ? data.path(0) : data;
	}

	/** {@code params} form-encoded, followed by their {@code ApiSignature}. */
	static String signed(List<Map.Entry<String, String>> params, String secret) {
		String query = buildQuery(params);
		String signature = "ApiSignature=" + encode(hmac(query, secret));
		return query.isEmpty() ? signature : query + "&" + signature;
	}

	/** Like PHP's {@code http_build_query}: RFC 1738 encoding, so spaces become {@code +}. */
	static String buildQuery(List<Map.Entry<String, String>> params) {
		StringBuilder sb = new StringBuilder();
		for (Map.Entry<String, String> p : params) {
			if (p.getValue() == null) {
				continue;
			}
			if (!sb.isEmpty()) {
				sb.append('&');
			}
			sb.append(encode(p.getKey())).append('=').append(encode(p.getValue()));
		}
		return sb.toString();
	}

	static String hmac(String data, String secret) {
		try {
			Mac mac = Mac.getInstance("HmacSHA256");
			mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
			return Base64.getEncoder().encodeToString(mac.doFinal(data.getBytes(StandardCharsets.UTF_8)));
		}
		catch (GeneralSecurityException ex) {
			throw new IllegalStateException(ex);
		}
	}

	private static String encode(String value) {
		return URLEncoder.encode(value, StandardCharsets.UTF_8);
	}

}
